import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Meta from 'gi://Meta';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

// Chromium multiplies touchpad deltas by 12 and GTK by 2.5. Chromium's own switch for this,
// WaylandUnscaledTouchpadScrolling, leaves the fling velocity unscaled and loses the momentum.
const BASE = 1.0;
const FACTORS = [[/^(helium|com\.t3tools\.T3Code)/i, 0.21]];

export default class EvenScroll extends Extension {
    enable() {
        this._settings = new Gio.Settings({schema_id: 'org.gnome.desktop.peripherals.touchpad'});
        this._tracker = global.backend.get_cursor_tracker();
        this._tracker.connectObject('position-invalidated', () => this._queue(), this);
        global.display.connectObject(
            'restacked', () => this._queue(),
            'focus-window', () => this._queue(), this);
        this._queue();
    }

    disable() {
        this._tracker.disconnectObject(this);
        global.display.disconnectObject(this);
        if (this._timeout)
            GLib.source_remove(this._timeout);
        this._timeout = 0;
        this._settings.set_double('scroll-speed', BASE);
        this._settings = this._tracker = null;
    }

    _queue() {
        this._timeout ||= GLib.timeout_add(GLib.PRIORITY_DEFAULT, 30, () => {
            this._timeout = 0;
            this._update();
            return GLib.SOURCE_REMOVE;
        });
    }

    _update() {
        const [x, y] = global.get_pointer();
        let actor = global.stage.get_actor_at_pos(Clutter.PickMode.REACTIVE, x, y);
        while (actor && !(actor instanceof Meta.WindowActor))
            actor = actor.get_parent();
        const wmClass = actor?.meta_window?.get_wm_class() ?? '';
        const speed = BASE * (FACTORS.find(([re]) => re.test(wmClass))?.[1] ?? 1);
        if (this._settings.get_double('scroll-speed') !== speed)
            this._settings.set_double('scroll-speed', speed);
    }
}
