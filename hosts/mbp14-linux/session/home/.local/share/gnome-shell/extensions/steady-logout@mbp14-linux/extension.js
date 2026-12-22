import {EndSessionDialog} from 'resource:///org/gnome/shell/ui/endSessionDialog.js';
import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as GnomeSession from 'resource:///org/gnome/shell/misc/gnomeSession.js';
import * as ModalDialog from 'resource:///org/gnome/shell/ui/modalDialog.js';

// gnome-session asks for the dialog again every time any inhibitor comes or goes, an idle inhibitor
// included (gsm-manager.c, on_store_inhibitor_removed). The shell answers by building the dialog
// anew, so an app that takes and drops one twice a second has the buttons replaced under the
// pointer and a click on Log Out never lands. A repeat of the request that is on screen only
// brings its list of apps up to date here.
export default class SteadyLogout extends Extension {
    enable() {
        this._injections = new InjectionManager();
        // The type the dialog was asked for, which it may show as another (a restart with updates).
        let requested = null;
        // The inhibitors the dialog knows, by object path. Null when the next update has to start over.
        let listed = null;
        const rows = new WeakMap();
        // Set from the click on a confirm button until the answer is sent, which for a restart with
        // updates is some time after the dialog has faded.
        let confirming = false;
        let latest = null;

        const update = (dialog, paths) => {
            const list = dialog._applicationSection.list;
            if (!listed) {
                dialog._applications = [];
                list.destroy_all_children();
                listed = new Map();
            }
            for (const [path, inhibitor] of listed) {
                if (paths.includes(path))
                    continue;
                listed.delete(path);
                rows.get(inhibitor)?.destroy();
                const index = dialog._applications.indexOf(inhibitor);
                if (index >= 0)
                    dialog._applications.splice(index, 1);
            }
            for (const path of paths) {
                if (listed.has(path))
                    continue;
                const inhibitor = new GnomeSession.Inhibitor(path, proxy => {
                    if (listed?.get(path) !== proxy)
                        return;
                    // The dialog shows the section for its apps while it holds any, so one joins
                    // only now, when the dialog can tell at once whether it blocks the logout.
                    dialog._applications.push(proxy);
                    dialog._onInhibitorLoaded(proxy);
                });
                listed.set(path, inhibitor);
            }
            dialog._sync();
        };

        this._injections.overrideMethod(EndSessionDialog.prototype, 'OpenAsync', original => async function (parameters, invocation) {
            const [type, , , paths] = parameters;
            const showing = this.state === ModalDialog.State.OPENING || this.state === ModalDialog.State.OPENED;
            if (confirming && !showing) {
                invocation.return_value(null);
                return;
            }
            if (showing && type === requested) {
                update(this, paths);
                invocation.return_value(null);
                return;
            }
            requested = type;
            listed = null;
            const mine = latest = {};
            await original.call(this, parameters, invocation);
            // The dialog has one inhibitor for each path, in order, until the first of them loads.
            if (latest === mine && this._applications.length === paths.length)
                listed = new Map(paths.map((path, i) => [path, this._applications[i]]));
        });
        this._injections.overrideMethod(EndSessionDialog.prototype, '_onInhibitorLoaded', original => function (inhibitor) {
            const list = this._applicationSection.list;
            const count = list.get_n_children();
            original.call(this, inhibitor);
            if (list.get_n_children() > count)
                rows.set(inhibitor, list.get_last_child());
        });
        this._injections.overrideMethod(EndSessionDialog.prototype, 'close', original => function (skipSignal) {
            // Only a confirm button closes the dialog without telling gnome-session.
            confirming = !!skipSignal;
            original.call(this, skipSignal);
        });
        this._injections.overrideMethod(EndSessionDialog.prototype, '_confirm', original => async function (...args) {
            try {
                await original.apply(this, args);
            } finally {
                confirming = false;
            }
        });
        // An inhibitor that loads after this must not reach a dialog the shell has built since.
        this._forget = () => {
            listed = null;
        };
    }

    disable() {
        this._forget();
        this._forget = null;
        this._injections.clear();
        this._injections = null;
    }
}
