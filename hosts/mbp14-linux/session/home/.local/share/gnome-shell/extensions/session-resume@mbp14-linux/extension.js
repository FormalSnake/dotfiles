import Gio from 'gi://Gio';
import GioUnix from 'gi://GioUnix';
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
const WORKSPACES = 9;
const KEY_MODES = Shell.ActionMode.NORMAL | Shell.ActionMode.OVERVIEW;

// The workspaces of the pinned output are not GNOME's: its windows show on every workspace, and
// the ones that belong to another of its workspaces are kept minimized. This outlives a lock,
// when the shell turns the extension off and on.
const pinned = {tags: new Map(), hidden: new Set(), last: new WeakMap(), current: null};

// A pattern has to match the whole string, as formalwm's do.
const pattern = text => text === undefined ? null : new RegExp(`^(?:${text})$`);
const isAppWindow = window => window.get_window_type() === Meta.WindowType.NORMAL && !window.get_transient_for();
const readJson = file => JSON.parse(new TextDecoder().decode(file.load_contents(null)[1]));

// What a desktop file runs, without the placeholders for files and URLs.
const command = info => info.get_commandline()?.replace(/%[a-zA-Z]/g, '').trim();

function autostartCommands() {
    const commands = new Set();
    // An entry in the user's directory replaces the system's of the same name, hidden or not.
    const seen = new Set();
    for (const base of [GLib.get_user_config_dir(), ...GLib.get_system_config_dirs()]) {
        const dir = Gio.File.new_for_path(GLib.build_filenamev([base, 'autostart']));
        let entries;
        try {
            entries = dir.enumerate_children('standard::name', Gio.FileQueryInfoFlags.NONE, null);
        } catch {
            continue;
        }
        for (const entry of entries) {
            if (!entry.get_name().endsWith('.desktop') || seen.has(entry.get_name()))
                continue;
            seen.add(entry.get_name());
            // A hidden entry does not load, and one for another desktop does not start here.
            const info = GioUnix.DesktopAppInfo.new_from_filename(dir.get_child(entry.get_name()).get_path());
            if (info && !info.get_is_hidden() && info.get_show_in(null) && command(info))
                commands.add(command(info));
        }
    }
    return commands;
}

export default class SessionResume extends Extension {
    enable() {
        this._statePath = GLib.build_filenamev([GLib.get_user_state_dir(), 'session-resume.json']);
        this._outputs = readJson(this.dir.get_child('outputs.json'));
        this._output = -1;
        this._set = [];
        this._rules = readJson(this.dir.get_child('rules.json'))
            .map(rule => ({appId: pattern(rule.appId), title: pattern(rule.title), workspace: rule.workspace - 1}));
        this._pending = new Map();
        this._placed = new WeakSet();
        this._restored = new Set();
        this._frozen = false;
        // The shell enables extensions again at every unlock; only its own start is a login.
        this._restoring = Main.layoutManager._startingUp;

        global.display.connectObject(
            'window-created', (_display, window) => this._onCreated(window),
            'window-entered-monitor', (_display, monitor, window) => this._onEntered(monitor, window),
            'window-left-monitor', (_display, monitor, window) => this._onLeft(monitor, window), this);
        global.backend.get_monitor_manager().connectObject('monitors-changed', () => this._syncOutputs(), this);
        global.workspace_manager.connectObject('active-workspace-changed', () => this._queueSave(), this);
        for (let n = 1; n <= WORKSPACES; n++) {
            Main.wm.setCustomKeybindingHandler(`switch-to-workspace-${n}`, KEY_MODES, (...args) => this._onSwitch(n, args));
            Main.wm.setCustomKeybindingHandler(`move-to-workspace-${n}`, Shell.ActionMode.NORMAL, (...args) => this._onMove(n, args));
        }
        const windows = new Set(global.get_window_actors().map(actor => actor.meta_window));
        for (const window of [...pinned.tags.keys()]) {
            if (!windows.has(window))
                this._untag(window);
        }
        Shell.AppSystem.get_default().connectObject('app-state-changed', () => this._queueSave(), this);
        for (const actor of global.get_window_actors())
            this._watch(actor.meta_window);
        this._syncOutputs();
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
        this._bus?.close(null, null);
        this._bus = null;
        global.display.disconnectObject(this);
        global.backend.get_monitor_manager().disconnectObject(this);
        global.workspace_manager.disconnectObject(this);
        for (let n = 1; n <= WORKSPACES; n++) {
            const handler = Main.wm._showWorkspaceSwitcher.bind(Main.wm);
            Main.wm.setCustomKeybindingHandler(`switch-to-workspace-${n}`, KEY_MODES, handler);
            Main.wm.setCustomKeybindingHandler(`move-to-workspace-${n}`, Shell.ActionMode.NORMAL, handler);
        }
        Shell.AppSystem.get_default().disconnectObject(this);
        for (const actor of global.get_window_actors())
            actor.meta_window.disconnectObject(this);
        // A lock turns the extension off for a moment; anything else gives the windows back.
        if (!Main.sessionMode.isLocked) {
            for (const window of [...pinned.tags.keys()])
                this._untag(window);
            pinned.last = new WeakMap();
        }
        this._rules = null;
        this._outputs = null;
        this._pending = null;
        this._placed = null;
        this._restored = null;
    }

    // Apps exit one by one at logout. The session manager asks first, so the list is taken then.
    // It drops a client only when its connection closes, so the client gets one of its own.
    _register() {
        let bus;
        try {
            bus = Gio.DBusConnection.new_for_address_sync(
                Gio.dbus_address_get_for_bus_sync(Gio.BusType.SESSION, null),
                Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION,
                null, null);
        } catch (e) {
            console.error(e);
            return;
        }
        this._bus = bus;
        bus.call(MANAGER, MANAGER_PATH, MANAGER, 'RegisterClient', new GLib.Variant('(ss)', [this.uuid, '']),
            new GLib.VariantType('(o)'), Gio.DBusCallFlags.NONE, -1, null, (_bus, result) => {
                let client;
                try {
                    [client] = bus.call_finish(result).deepUnpack();
                } catch (e) {
                    if (this._bus === bus)
                        console.error(e);
                    return;
                }
                const respond = () => bus.call(MANAGER, client, CLIENT, 'EndSessionResponse',
                    new GLib.Variant('(bs)', [true, '']), null, Gio.DBusCallFlags.NONE, -1, null, null);
                const on = (signal, handler) => bus.signal_subscribe(
                    MANAGER, CLIENT, signal, client, null, Gio.DBusSignalFlags.NONE, handler);
                on('QueryEndSession', () => {
                    this._freeze();
                    respond();
                });
                on('EndSession', () => {
                    this._freeze();
                    respond();
                });
                on('CancelEndSession', () => (this._frozen = false));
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
            const workspaces = app.get_windows().filter(isAppWindow)
                .map(window => pinned.tags.has(window) ? pinned.tags.get(window) - 1 : window.get_workspace().index());
            if (!app.is_window_backed() && workspaces.length)
                apps.push({id: app.get_id(), workspace: Math.min(...workspaces)});
        }
        const state = {active: global.workspace_manager.get_active_workspace_index(), pinned: pinned.current, apps};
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
        if (this._set.includes(state.pinned))
            pinned.current = state.pinned;
        const autostarted = autostartCommands();
        for (const {id, workspace} of state.apps ?? []) {
            const app = Shell.AppSystem.get_default().lookup_app(id);
            if (!app)
                continue;
            this._pending.set(id, workspace);
            this._restored.add(id);
            // The session starts an autostart entry itself; a second launch would be a second instance.
            if (app.state !== Shell.AppState.STOPPED || autostarted.has(command(app.get_app_info())))
                continue;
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
            this._restored.clear();
            this._queueSave();
            return GLib.SOURCE_REMOVE;
        });
    }

    _watch(window) {
        // The workspace a window had before the pinned output made it show on all of them.
        const remember = () => {
            if (!window.is_on_all_workspaces() && window.get_workspace())
                pinned.last.set(window, window.get_workspace().index());
        };
        remember();
        window.connectObject(
            'workspace-changed', () => {
                remember();
                this._queueSave();
            },
            'notify::minimized', () => this._onMinimized(window),
            'unmanaged', () => {
                window.disconnectObject(this);
                this._untag(window);
                this._queueSave();
            }, this);
    }

    _onCreated(window) {
        this._watch(window);
        // A Wayland window is created before its app id and title arrive.
        window.connectObject(
            'notify::wm-class', () => this._place(window),
            'shown', () => {
                this._place(window, true);
                // A window that is not mapped yet does not move, so one pinned before that goes now.
                if (pinned.tags.has(window) && window.get_monitor() !== this._output)
                    window.move_to_monitor(this._output);
            }, this);
        this._place(window);
    }

    _place(window, shown = false) {
        if (this._placed.has(window) || !isAppWindow(window))
            return;
        const wmClass = window.get_wm_class() ?? '';
        // The class of a Wayland window arrives after the window, and decides which rule matches.
        if (!wmClass && !shown) {
            this._adopt(window);
            return;
        }
        const title = window.get_title() ?? '';
        const app = Shell.WindowTracker.get_default().get_window_app(window)?.get_id();
        const matching = id => this._rules.find(r =>
            (r.appId || r.title) && (!r.appId || r.appId.test(id)) && (!r.title || r.title.test(title)));
        // The app id of a rule is the window's class, or else the name of its desktop file.
        const rule = matching(wmClass) ?? matching(app?.replace(/\.desktop$/, '') ?? '');
        const workspace = rule?.workspace ?? this._pending.get(app);
        if (workspace === undefined) {
            this._adopt(window);
            return;
        }
        this._pending.delete(app);
        this._placed.add(window);
        this._queueSave();
        // An app's window takes the view to its workspace, except those of an app the login brought back.
        const follow = rule && !this._restored.has(app);
        if (this._set.includes(workspace + 1)) {
            this._pin(window, workspace + 1, follow);
            if (follow)
                window.activate(global.get_current_time());
            return;
        }
        // Before its class arrived it may have been taken for a window of the pinned output.
        this._untag(window);
        if (window.get_monitor() === this._output)
            window.move_to_monitor(global.display.get_primary_monitor());
        window.change_workspace_by_index(workspace, true);
        if (follow)
            global.workspace_manager.get_workspace_by_index(workspace)?.activate_with_focus(window, global.get_current_time());
    }

    // Which monitor is the pinned output, if it is there and is not the one GNOME switches.
    _syncOutputs() {
        const primary = global.display.get_primary_monitor();
        let output = -1;
        let set = [];
        for (const logical of global.backend.get_monitor_manager().get_logical_monitors()) {
            const connectors = logical.get_monitors().map(monitor => monitor.get_connector());
            const match = this._outputs.find(o => connectors.includes(o.connector));
            if (match && logical.get_number() !== primary)
                [output, set] = [logical.get_number(), match.workspaces];
        }
        if (output < 0) {
            // With the output gone its workspaces are GNOME's again.
            for (const [window, n] of [...pinned.tags]) {
                this._untag(window);
                window.change_workspace_by_index(n - 1, true);
            }
        }
        this._output = output;
        this._set = set;
        if (output < 0)
            return;
        if (!set.includes(pinned.current))
            pinned.current = set[0];
        for (const actor of global.get_window_actors()) {
            const window = actor.meta_window;
            if (!isAppWindow(window) || pinned.tags.has(window))
                continue;
            const last = pinned.last.get(window);
            if (last === undefined) {
                this._adopt(window);
            } else if (set.includes(last + 1)) {
                this._pin(window, last + 1, false);
            } else if (window.get_monitor() === output) {
                // It sat on one of the primary's workspaces while this output was the only one.
                window.move_to_monitor(primary);
                window.change_workspace_by_index(last, true);
            }
        }
    }

    _adopt(window) {
        if (this._output >= 0 && isAppWindow(window) && window.get_monitor() === this._output && !pinned.tags.has(window))
            pinned.tags.set(window, pinned.current);
    }

    _untag(window) {
        pinned.tags.delete(window);
        if (pinned.hidden.delete(window) && window.minimized)
            this._setMinimized(window, false);
    }

    _setMinimized(window, minimized) {
        const actor = window.get_compositor_private();
        if (actor)
            Main.wm.skipNextEffect(actor);
        this._switching = true;
        if (minimized)
            window.minimize();
        else
            window.unminimize();
        this._switching = false;
    }

    _pin(window, n, follow) {
        if (window.get_monitor() !== this._output)
            window.move_to_monitor(this._output);
        pinned.tags.set(window, n);
        if (follow)
            this._show(n);
        else if (n !== pinned.current && !window.minimized) {
            pinned.hidden.add(window);
            this._setMinimized(window, true);
        }
    }

    _show(n) {
        pinned.current = n;
        for (const [window, tag] of pinned.tags) {
            if (tag === n) {
                if (pinned.hidden.delete(window))
                    this._setMinimized(window, false);
            } else if (!window.minimized) {
                pinned.hidden.add(window);
                this._setMinimized(window, true);
            }
        }
        this._queueSave();
    }

    // A window of the other workspace that is brought back by hand, from the dock or the switcher, brings its workspace.
    _onMinimized(window) {
        if (this._switching || window.minimized)
            return;
        pinned.hidden.delete(window);
        const tag = pinned.tags.get(window);
        if (tag !== undefined && tag !== pinned.current)
            this._show(tag);
    }

    _onEntered(monitor, window) {
        if (monitor === this._output)
            this._adopt(window);
    }

    // Unplugging a monitor renumbers the rest and reports every window as having left, before
    // monitors-changed. The tags have to last until _syncOutputs has read them, so this waits.
    _onLeft(monitor, window) {
        if (monitor !== this._output || !pinned.tags.has(window))
            return;
        GLib.idle_add(GLib.PRIORITY_DEFAULT, () => {
            if (this._rules && this._output >= 0 && window.get_monitor() !== this._output)
                this._untag(window);
            return GLib.SOURCE_REMOVE;
        });
    }

    // Focus goes to the monitor a workspace is on: to its top window, or the pointer when it is empty.
    _focusMonitor(monitor, workspace) {
        const window = global.display.get_tab_list(Meta.TabList.NORMAL, workspace)
            .find(w => w.get_monitor() === monitor && !w.minimized && (monitor !== this._output || pinned.tags.get(w) === pinned.current));
        if (window) {
            window.activate(global.get_current_time());
            return;
        }
        const area = global.display.get_monitor_geometry(monitor);
        const [x, y] = global.get_pointer();
        if (x < area.x || x >= area.x + area.width || y < area.y || y >= area.y + area.height)
            global.stage.get_context().get_backend().get_default_seat().warp_pointer(area.x + area.width / 2, area.y + area.height / 2);
    }

    _onSwitch(n, args) {
        if (this._set.includes(n)) {
            this._show(n);
            this._focusMonitor(this._output, null);
            return;
        }
        Main.wm._showWorkspaceSwitcher(...args);
        if (this._output >= 0)
            this._focusMonitor(global.display.get_primary_monitor(), global.workspace_manager.get_workspace_by_index(n - 1));
    }

    _onMove(n, args) {
        const window = global.display.get_focus_window();
        if (this._output < 0 || !window || !isAppWindow(window)) {
            Main.wm._showWorkspaceSwitcher(...args);
            return;
        }
        if (this._set.includes(n)) {
            this._pin(window, n, true);
        } else {
            window.move_to_monitor(global.display.get_primary_monitor());
            this._untag(window);
            window.change_workspace_by_index(n - 1, true);
            global.workspace_manager.get_workspace_by_index(n - 1)?.activate_with_focus(window, global.get_current_time());
        }
        window.activate(global.get_current_time());
        this._queueSave();
    }
}
