import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

// Smile closes after it has copied the emoji; the focus needs this long to be back, in ms.
const FOCUS_TIME = 250;
const SMILE = 'it.mijorus.smile';
// These paste with Ctrl+Shift+V, Ctrl+V being a key for the program inside.
const TERMINALS = /ghostty|kitty|alacritty|foot|ptyxis|console|terminal/i;

// A Wayland client cannot type into another window, so Smile only copies the emoji and says so
// on the bus. The paste has to come from the shell.
export default class EmojiPaste extends Extension {
    enable() {
        this._keyboard = global.stage.get_context().get_backend().get_default_seat()
            .create_virtual_device(Clutter.InputDeviceType.KEYBOARD_DEVICE);
        // The member is CopiedEmoji for Smile's own extension and CopiedEmojiBroadcast without it.
        this._signal = Gio.DBus.session.signal_subscribe(
            SMILE, SMILE, null, '/it/mijorus/smile/actions', null,
            Gio.DBusSignalFlags.NONE, () => this._queue());
    }

    disable() {
        Gio.DBus.session.signal_unsubscribe(this._signal);
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = 0;
        this._keyboard = null;
    }

    _queue() {
        // Only the owner of Smile's bus name is heard, and only while it has a window: a paste is
        // not something for any program on the bus to ask for.
        if (!global.get_window_actors().some(actor => actor.meta_window.get_gtk_application_id() === SMILE))
            return;
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = GLib.timeout_add(GLib.PRIORITY_DEFAULT, FOCUS_TIME, () => {
            this._timer = 0;
            this._paste();
            return GLib.SOURCE_REMOVE;
        });
    }

    _paste() {
        const focus = global.display.focus_window;
        if (!focus || focus.get_gtk_application_id() === SMILE)
            return;
        const keys = [Clutter.KEY_Control_L];
        if (TERMINALS.test(focus.get_wm_class() ?? ''))
            keys.push(Clutter.KEY_Shift_L);
        keys.push(Clutter.KEY_v);
        for (const key of keys)
            this._keyboard.notify_keyval(Clutter.get_current_event_time(), key, Clutter.KeyState.PRESSED);
        for (const key of keys.reverse())
            this._keyboard.notify_keyval(Clutter.get_current_event_time(), key, Clutter.KeyState.RELEASED);
    }
}
