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
        // The inhibitors listed since the dialog opened, by object path. Null while the list is the shell's own.
        let listed = null;

        const update = (dialog, paths) => {
            if (!listed) {
                dialog._applications = [];
                dialog._applicationSection.list.destroy_all_children();
                listed = new Map();
            }
            for (const [path, entry] of listed) {
                if (paths.includes(path))
                    continue;
                listed.delete(path);
                entry.item?.destroy();
                const index = dialog._applications.indexOf(entry.inhibitor);
                if (index >= 0)
                    dialog._applications.splice(index, 1);
            }
            for (const path of paths) {
                if (listed.has(path))
                    continue;
                const entry = {item: null};
                const list = dialog._applicationSection.list;
                entry.inhibitor = new GnomeSession.Inhibitor(path, proxy => {
                    // The dialog adds a row only for an app that blocks the logout.
                    const rows = list.get_n_children();
                    dialog._onInhibitorLoaded(proxy);
                    if (list.get_n_children() > rows)
                        entry.item = list.get_last_child();
                });
                dialog._applications.push(entry.inhibitor);
                listed.set(path, entry);
            }
            dialog._sync();
        };

        this._injections.overrideMethod(EndSessionDialog.prototype, 'OpenAsync', original => function (parameters, invocation) {
            const [type, , , paths] = parameters;
            const showing = this.state === ModalDialog.State.OPENING || this.state === ModalDialog.State.OPENED;
            if (showing && type === requested) {
                update(this, paths);
                invocation.return_value(null);
                return Promise.resolve();
            }
            requested = type;
            listed = null;
            return original.call(this, parameters, invocation);
        });
    }

    disable() {
        this._injections.clear();
        this._injections = null;
    }
}
