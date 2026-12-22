import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Mtk from 'gi://Mtk';
import St from 'gi://St';
import * as IBusManager from 'resource:///org/gnome/shell/misc/ibusManager.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const SMILE = 'it.mijorus.smile';
// CopiedEmoji is for Smile's own extension, CopiedEmojiBroadcast is what it sends without it.
const MEMBERS = ['CopiedEmoji', 'CopiedEmojiBroadcast'];
// Smile closes as it announces the copy, so the announcement may arrive this long after, in ms.
const CLOSED_TIME = 2000;
// The focus needs a moment to be back where it was. It is looked for this often and this many times, in ms.
const FOCUS_TIME = 125;
const FOCUS_TRIES = 10;
// Between the text cursor and the picker, in px.
const GAP = 8;
const MODIFIERS = Clutter.ModifierType.SHIFT_MASK | Clutter.ModifierType.CONTROL_MASK |
    Clutter.ModifierType.MOD1_MASK | Clutter.ModifierType.SUPER_MASK;
// These paste with Ctrl+Shift+V, Ctrl+V being a key for the program inside.
const TERMINALS = /ghostty|kitty|alacritty|foot|ptyxis|console|terminal/i;

// The id flatpak gives the window's client, which the client cannot choose.
const isSmile = window => window.get_sandboxed_app_id() === SMILE;

const clamp = (value, low, high) => Math.max(low, Math.min(value, high));

const contains = (rect, x, y) =>
    x >= rect.x && x < rect.x + rect.width && y >= rect.y && y < rect.y + rect.height;

// A Wayland client cannot type into another window, so Smile only copies the emoji and says so
// on the bus. The paste has to come from the shell, and goes to the window the picker was opened over.
// Nor can it place its own window, so the shell puts the picker at the text cursor.
export default class EmojiPaste extends Extension {
    enable() {
        this._keyboard = global.stage.get_context().get_backend().get_default_seat()
            .create_virtual_device(Clutter.InputDeviceType.KEYBOARD_DEVICE);
        this._target = null;
        this._picker = null;
        this._closed = 0;
        this._cursor = null;
        this._opening = null;
        // Wayland clients report their text cursor to the shell, X11 ones to IBus.
        Main.inputMethod.connectObject(
            'cursor-location-changed', (_method, {origin, size}) =>
                this._onCursor(origin.x, origin.y, size.width, size.height, true), this);
        this._ibus = IBusManager.getIBusManager();
        this._ibus.connectObject(
            'set-cursor-location', (_manager, {x, y, width, height}) => {
                if (!Main.inputMethod.currentFocus)
                    this._onCursor(x, y, width, height, false);
            },
            'focus-out', () => {
                if (!this._cursor?.wayland)
                    this._cursor = null;
            }, this);
        global.display.connectObject('window-created', (_display, window) => this._onCreated(window), this);
        global.display.connectObject('notify::focus-window', () => this._onFocus(), this);
        this._onFocus();
        this._signal = Gio.DBus.session.signal_subscribe(
            SMILE, SMILE, null, '/it/mijorus/smile/actions', null, Gio.DBusSignalFlags.NONE,
            (_connection, _sender, _path, _interface, member, parameters) => this._onCopied(member, parameters));
    }

    disable() {
        Gio.DBus.session.signal_unsubscribe(this._signal);
        global.display.disconnectObject(this);
        Main.inputMethod.disconnectObject(this);
        this._ibus.disconnectObject(this);
        this._ibus = null;
        this._cursor = null;
        this._forgetOpening();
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
            if (window !== this._target)
                this._cursor = null;
            this._target = window;
        } else if (window !== this._picker) {
            this._picker?.disconnectObject(this);
            this._picker = window;
            window.connectObject('unmanaged', () => {
                window.disconnectObject(this);
                this._picker = null;
                this._closed = GLib.get_monotonic_time();
            }, this);
        }
    }

    // Kept relative to its window, which may move before the picker opens.
    _onCursor(x, y, width, height, wayland) {
        const window = global.display.focus_window;
        if (!window || window !== this._target)
            return;
        // A text cursor that is scrolled out of view is reported outside the window.
        const frame = window.get_frame_rect();
        this._cursor = contains(frame, x, y)
            ? {x: x - frame.x, y: y - frame.y, width, height, wayland} : null;
    }

    // The text cursor, or the pointer when it is over the window and no text is being edited.
    _anchor() {
        const frame = global.display.focus_window === this._target && this._target?.get_frame_rect();
        if (!frame)
            return null;
        // IBus tells of a lost focus late, maybe after the next field has it, so a Wayland client's
        // is looked up in the shell.
        if (this._cursor && (!this._cursor.wayland || Main.inputMethod.currentFocus)) {
            const {x, y, width, height} = this._cursor;
            return new Mtk.Rectangle({
                x: Math.round(frame.x + x), y: Math.round(frame.y + y),
                width: Math.max(1, Math.round(width)), height: Math.max(1, Math.round(height)),
            });
        }
        const [x, y] = global.get_pointer();
        return contains(frame, x, y) ? new Mtk.Rectangle({x, y, width: 1, height: 1}) : null;
    }

    _onCreated(window) {
        if (!isSmile(window))
            return;
        // Taken now, as the text cursor is the picker's own once it has the focus.
        const anchor = this._anchor();
        if (!anchor)
            return;
        this._forgetOpening();
        this._opening = {window};
        window.connectObject(
            'shown', () => {
                this._forgetOpening();
                this._place(window, anchor);
            },
            'unmanaged', () => this._forgetOpening(), this._opening);
    }

    // The window may have the focus, and so be followed as the picker, before it is shown. These
    // handlers have an owner of their own to leave without that one's.
    _forgetOpening() {
        this._opening?.window.disconnectObject(this._opening);
        this._opening = null;
    }

    // Below the text, else above it, else beside it.
    _place(window, anchor) {
        const area = window.get_work_area_for_monitor(global.display.get_monitor_index_for_rect(anchor));
        const {width, height} = window.get_frame_rect();
        const right = area.x + area.width;
        const bottom = area.y + area.height;
        let x = anchor.x;
        let y = anchor.y + anchor.height + GAP;
        if (y + height > bottom)
            y = anchor.y - GAP - height;
        if (y < area.y) {
            y = anchor.y;
            x = anchor.x + anchor.width + GAP;
            if (x + width > right)
                x = anchor.x - GAP - width;
        }
        window.move_frame(true,
            clamp(x, area.x, Math.max(area.x, right - width)),
            clamp(y, area.y, Math.max(area.y, bottom - height)));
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
        // Smile's own copy is gone once it has closed, so the emoji is put on the clipboard here.
        St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, text);
        const keys = [Clutter.KEY_Control_L];
        if (TERMINALS.test(target.get_wm_class() ?? ''))
            keys.push(Clutter.KEY_Shift_L);
        keys.push(Clutter.KEY_v);
        for (const key of keys)
            this._keyboard.notify_keyval(Clutter.get_current_event_time(), key, Clutter.KeyState.PRESSED);
        for (const key of keys.reverse())
            this._keyboard.notify_keyval(Clutter.get_current_event_time(), key, Clutter.KeyState.RELEASED);
    }
}
