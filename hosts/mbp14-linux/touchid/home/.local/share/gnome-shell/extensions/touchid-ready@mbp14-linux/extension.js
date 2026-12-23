import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';
import {AuthServicesLegacy} from 'resource:///org/gnome/shell/gdm/authServicesLegacy.js';
import {getFingerprintManager} from 'resource:///org/gnome/shell/gdm/fingerprintManager.js';

// The lock screen starts the unlock over once it finds the reader, and again once it picks the
// password as its main way in. GDM can leave an attempt it dropped holding the reader, and the
// finger then unlocks nothing. So the reader is looked for at login, and Touch ID waits for the
// last start. The greeter drop-in of aurora-sep-greeter-fingerprint does the same at login.
export default class TouchIdReady extends Extension {
    enable() {
        getFingerprintManager();
        this._injections = new InjectionManager();
        this._injections.overrideMethod(AuthServicesLegacy.prototype, '_handleCanStartService', original => function (serviceName) {
            if (serviceName === 'gdm-fingerprint' && !this._selectedMechanism)
                return false;
            return original.call(this, serviceName);
        });
    }

    // Runs in the unlock dialog too: the lock screen is where the override is needed.
    disable() {
        this._injections.clear();
        this._injections = null;
    }
}
