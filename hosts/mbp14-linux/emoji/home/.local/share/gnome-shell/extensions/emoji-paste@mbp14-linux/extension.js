import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const SMILE = 'it.mijorus.smile';
// CopiedEmoji is for Smile's own extension, CopiedEmojiBroadcast is what it sends without it.
const MEMBERS = ['CopiedEmoji', 'CopiedEmojiBroadcast'];
// Smile closes as it announces the copy, so the announcement may arrive this long after, in ms.
const CLOSED_TIME = 2000;
// The focus needs a moment to be back where it was. It is looked for this often and this many times, in ms.
const FOCUS_TIME = 125;
const FOCUS_TRIES = 10;
const MODIFIERS = Clutter.ModifierType.SHIFT_MASK | Clutter.ModifierType.CONTROL_MASK |
    Clutter.ModifierType.MOD1_MASK | Clutter.ModifierType.SUPER_MASK;
// These paste with Ctrl+Shift+V, Ctrl+V being a key for the program inside.
const TERMINALS = /ghostty|kitty|alacritty|foot|ptyxis|console|terminal/i;

// The id flatpak gives the window's client, which the client cannot choose.
const isSmile = window => window.get_sandboxed_app_id() === SMILE;

// A Wayland client cannot type into another window, so Smile only copies the emoji and says so
// on the bus. The paste has to come from the shell, and goes to the window the picker was opened over.
export default class EmojiPaste extends Extension {
    enable() {
        this._keyboard = global.stage.get_context().get_backend().get_default_seat()
            .create_virtual_device(Clutter.InputDeviceType.KEYBOARD_DEVICE);
        this._target = null;
        this._picker = null;
        this._closed = 0;
        global.display.connectObject('notify::focus-window', () => this._onFocus(), this);
        this._onFocus();
        this._signal = Gio.DBus.session.signal_subscribe(
            SMILE, SMILE, null, '/it/mijorus/smile/actions', null, Gio.DBusSignalFlags.NONE,
            (_connection, _sender, _path, _interface, member, parameters) => this._onCopied(member, parameters));
    }

    disable() {
        Gio.DBus.session.signal_unsubscribe(this._signal);
        global.display.disconnectObject(this);
        this._picker?.disconnectObject(this);
        this._stop();
        this._keyboard = null;
        this._target = null;
        this._picker = null;
    }

    _stop() {
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = 0;
    }

    _onFocus() {
        const window = global.display.focus_window;
        if (!window)
            return;
        if (!isSmile(window)) {
            this._target = window;
        } else if (window !== this._picker) {
            this._picker?.disconnectObject(this);
            this._picker = window;
            window.connectObject('unmanaged', () => {
                this._picker = null;
                this._closed = GLib.get_monotonic_time();
            }, this);
        }
    }

    _onCopied(member, parameters) {
        if (!MEMBERS.includes(member) || !parameters.is_of_type(new GLib.VariantType('(s)')))
            return;
        // A paste is not something for any program on the bus to ask for: the picker has to be
        // open, or to have just closed.
        const open = this._picker || GLib.get_monotonic_time() - this._closed < CLOSED_TIME * 1000;
        const target = this._target;
        if (!open || !target)
            return;
        const [text] = parameters.deepUnpack();
        this._stop();
        let tries = FOCUS_TRIES;
        this._timer = GLib.timeout_add(GLib.PRIORITY_DEFAULT, FOCUS_TIME, () => {
            // A held modifier would turn the paste into another shortcut.
            const held = global.get_pointer()[2] & MODIFIERS;
            if (global.display.focus_window !== target || held) {
                if (--tries > 0)
                    return GLib.SOURCE_CONTINUE;
            } else {
                this._paste(target, text);
            }
            this._timer = 0;
            return GLib.SOURCE_REMOVE;
        });
    }

    _paste(target, text) {
        St.Clipboard.get_default().get_text(St.ClipboardType.CLIPBOARD, (_clipboard, copied) => {
            // Something else may have been copied since, and the focus may have moved on.
            if (!this._keyboard || copied !== text || global.display.focus_window !== target)
                return;
            const keys = [Clutter.KEY_Control_L];
            if (TERMINALS.test(target.get_wm_class() ?? ''))
                keys.push(Clutter.KEY_Shift_L);
            keys.push(Clutter.KEY_v);
            for (const key of keys)
                this._keyboard.notify_keyval(Clutter.get_current_event_time(), key, Clutter.KeyState.PRESSED);
            for (const key of keys.reverse())
                this._keyboard.notify_keyval(Clutter.get_current_event_time(), key, Clutter.KeyState.RELEASED);
        });
    }
}
