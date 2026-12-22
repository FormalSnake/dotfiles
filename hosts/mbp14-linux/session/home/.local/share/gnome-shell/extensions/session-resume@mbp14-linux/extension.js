import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Meta from 'gi://Meta';
import Shell from 'gi://Shell';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const MANAGER = 'org.gnome.SessionManager';
const MANAGER_PATH = '/org/gnome/SessionManager';
const CLIENT = 'org.gnome.SessionManager.ClientPrivate';
const SAVE_DELAY = 5;
// How long after login a new window still counts as one of the session's, in seconds.
const RESTORE_TIME = 30;

// A pattern has to match the whole string, as formalwm's do.
const pattern = text => text === undefined ? null : new RegExp(`^(?:${text})$`);
const isAppWindow = window => window.get_window_type() === Meta.WindowType.NORMAL && !window.get_transient_for();

export default class SessionResume extends Extension {
    enable() {
        this._statePath = GLib.build_filenamev([GLib.get_user_state_dir(), 'session-resume.json']);
        this._rules = JSON.parse(new TextDecoder().decode(this.dir.get_child('rules.json').load_contents(null)[1]))
            .map(rule => ({appId: pattern(rule.appId), title: pattern(rule.title), workspace: rule.workspace - 1}));
        this._pending = new Map();
        this._placed = new WeakSet();
        this._frozen = false;
        // The shell enables extensions again at every unlock; only its own start is a login.
        this._restoring = Main.layoutManager._startingUp;

        global.display.connectObject('window-created', (_display, window) => this._onCreated(window), this);
        Shell.AppSystem.get_default().connectObject('app-state-changed', () => this._queueSave(), this);
        for (const actor of global.get_window_actors())
            this._watch(actor.meta_window);
        this._register();
        if (this._restoring) {
            this._restoreTimer = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
                this._restore();
                return GLib.SOURCE_REMOVE;
            });
        }
    }

    disable() {
        if (this._saveTimer) {
            GLib.source_remove(this._saveTimer);
            this._saveTimer = 0;
            this._save();
        }
        if (this._restoreTimer)
            GLib.source_remove(this._restoreTimer);
        this._restoreTimer = 0;
        for (const id of this._signals ?? [])
            Gio.DBus.session.signal_unsubscribe(id);
        this._signals = null;
        if (this._client)
            Gio.DBus.session.call(MANAGER, MANAGER_PATH, MANAGER, 'UnregisterClient',
                new GLib.Variant('(o)', [this._client]), null, Gio.DBusCallFlags.NONE, -1, null, null);
        this._client = null;
        global.display.disconnectObject(this);
        Shell.AppSystem.get_default().disconnectObject(this);
        for (const actor of global.get_window_actors())
            actor.meta_window.disconnectObject(this);
        this._rules = null;
        this._pending = null;
        this._placed = null;
    }

    // Apps exit one by one at logout. The session manager asks first, so the list is taken then.
    _register() {
        const bus = Gio.DBus.session;
        bus.call(MANAGER, MANAGER_PATH, MANAGER, 'RegisterClient', new GLib.Variant('(ss)', [this.uuid, '']),
            new GLib.VariantType('(o)'), Gio.DBusCallFlags.NONE, -1, null, (_bus, result) => {
                let client;
                try {
                    [client] = bus.call_finish(result).deepUnpack();
                } catch (e) {
                    console.error(e);
                    return;
                }
                if (!this._rules) {
                    bus.call(MANAGER, MANAGER_PATH, MANAGER, 'UnregisterClient',
                        new GLib.Variant('(o)', [client]), null, Gio.DBusCallFlags.NONE, -1, null, null);
                    return;
                }
                this._client = client;
                const respond = () => bus.call(MANAGER, client, CLIENT, 'EndSessionResponse',
                    new GLib.Variant('(bs)', [true, '']), null, Gio.DBusCallFlags.NONE, -1, null, null);
                const on = (signal, handler) => bus.signal_subscribe(
                    MANAGER, CLIENT, signal, client, null, Gio.DBusSignalFlags.NONE, handler);
                this._signals = [
                    on('QueryEndSession', () => {
                        this._freeze();
                        respond();
                    }),
                    on('EndSession', () => {
                        this._freeze();
                        respond();
                    }),
                    on('CancelEndSession', () => (this._frozen = false)),
                ];
            });
    }

    _freeze() {
        if (this._frozen)
            return;
        if (this._saveTimer)
            GLib.source_remove(this._saveTimer);
        this._saveTimer = 0;
        this._save();
        this._frozen = true;
    }

    _queueSave() {
        if (this._saveTimer || this._frozen || this._restoring)
            return;
        this._saveTimer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, SAVE_DELAY, () => {
            this._saveTimer = 0;
            this._save();
            return GLib.SOURCE_REMOVE;
        });
    }

    _save() {
        if (this._frozen || this._restoring)
            return;
        const apps = [];
        for (const app of Shell.AppSystem.get_default().get_running()) {
            const workspaces = app.get_windows().filter(isAppWindow).map(window => window.get_workspace().index());
            if (!app.is_window_backed() && workspaces.length)
                apps.push({id: app.get_id(), workspace: Math.min(...workspaces)});
        }
        const state = {active: global.workspace_manager.get_active_workspace_index(), apps};
        try {
            GLib.file_set_contents(this._statePath, JSON.stringify(state));
        } catch (e) {
            console.error(e);
        }
    }

    _restore() {
        let state = {};
        try {
            state = JSON.parse(new TextDecoder().decode(GLib.file_get_contents(this._statePath)[1]));
        } catch (e) {
            if (!e.matches?.(GLib.FileError, GLib.FileError.NOENT))
                console.error(e);
        }
        for (const {id, workspace} of state.apps ?? []) {
            const app = Shell.AppSystem.get_default().lookup_app(id);
            if (app?.state !== Shell.AppState.STOPPED)
                continue;
            this._pending.set(id, workspace);
            try {
                app.launch(0, workspace, Shell.AppLaunchGpu.APP_PREF);
            } catch (e) {
                console.error(e);
            }
        }
        global.workspace_manager.get_workspace_by_index(state.active ?? 0)?.activate(global.get_current_time());
        this._restoreTimer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, RESTORE_TIME, () => {
            this._restoreTimer = 0;
            this._restoring = false;
            this._pending.clear();
            this._queueSave();
            return GLib.SOURCE_REMOVE;
        });
    }

    _watch(window) {
        window.connectObject(
            'workspace-changed', () => this._queueSave(),
            'unmanaged', () => this._queueSave(), this);
    }

    _onCreated(window) {
        this._watch(window);
        // A Wayland window is created before its app id and title arrive.
        window.connectObject(
            'notify::wm-class', () => this._place(window),
            'shown', () => this._place(window), this);
        this._place(window);
    }

    _place(window) {
        if (this._placed.has(window) || !isAppWindow(window))
            return;
        const appId = window.get_wm_class() ?? '';
        const title = window.get_title() ?? '';
        const rule = this._rules.find(r =>
            (r.appId || r.title) && (!r.appId || r.appId.test(appId)) && (!r.title || r.title.test(title)));
        const app = Shell.WindowTracker.get_default().get_window_app(window)?.get_id();
        const workspace = rule?.workspace ?? this._pending.get(app);
        if (workspace === undefined)
            return;
        this._placed.add(window);
        this._pending.delete(app);
        this._queueSave();
        window.change_workspace_by_index(workspace, true);
        // An app's window takes the view to its workspace, except while the session comes back.
        if (rule && !this._restoring)
            global.workspace_manager.get_workspace_by_index(workspace)?.activate_with_focus(window, global.get_current_time());
    }
}
