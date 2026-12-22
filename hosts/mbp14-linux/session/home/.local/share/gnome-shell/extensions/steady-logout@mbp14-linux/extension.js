import {EndSessionDialog} from 'resource:///org/gnome/shell/ui/endSessionDialog.js';
import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as ModalDialog from 'resource:///org/gnome/shell/ui/modalDialog.js';

// How long after a confirmation a late request to open the dialog is still the same logout, in ms.
const CONFIRMED_TIME = 5000;

// gnome-session asks for the dialog again every time any inhibitor goes away, an idle inhibitor
// included (gsm-manager.c, on_store_inhibitor_removed). An app that takes and drops one twice a
// second has the dialog rebuilt under the pointer, so a click on Log Out never lands.
export default class SteadyLogout extends Extension {
    enable() {
        this._injections = new InjectionManager();
        let confirmed = 0;
        this._injections.overrideMethod(EndSessionDialog.prototype, 'OpenAsync', original => function (parameters, invocation) {
            const [type] = parameters;
            const showing = this.state !== ModalDialog.State.CLOSED && this._type === type;
            if (showing || Date.now() - confirmed < CONFIRMED_TIME) {
                invocation.return_value(null);
                return Promise.resolve();
            }
            return original.call(this, parameters, invocation);
        });
        this._injections.overrideMethod(EndSessionDialog.prototype, '_confirm', original => function (...args) {
            confirmed = Date.now();
            return original.apply(this, args);
        });
        this._injections.overrideMethod(EndSessionDialog.prototype, 'cancel', original => function (...args) {
            confirmed = 0;
            return original.apply(this, args);
        });
    }

    disable() {
        this._injections.clear();
        this._injections = null;
    }
}
