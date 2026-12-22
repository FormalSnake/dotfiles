import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Shell from 'gi://Shell';
import {EventEmitter} from 'resource:///org/gnome/shell/misc/signals.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const PREFIX = 'org.mpris.MediaPlayer2.';
const PATH = '/org/mpris/MediaPlayer2';

const DBusProxy = Gio.DBusProxy.makeProxyWrapper(`<node><interface name="org.freedesktop.DBus">
<method name="ListNames"><arg type="as" direction="out"/></method>
<method name="GetConnectionUnixProcessID"><arg type="s" direction="in"/><arg type="u" direction="out"/></method>
<signal name="NameOwnerChanged"><arg type="s"/><arg type="s"/><arg type="s"/></signal>
</interface></node>`);

const AppProxy = Gio.DBusProxy.makeProxyWrapper(`<node><interface name="org.mpris.MediaPlayer2">
<method name="Raise"/>
<property name="CanRaise" type="b" access="read"/>
<property name="Identity" type="s" access="read"/>
<property name="DesktopEntry" type="s" access="read"/>
</interface></node>`);

const PlayerProxy = Gio.DBusProxy.makeProxyWrapper(`<node><interface name="org.mpris.MediaPlayer2.Player">
<method name="PlayPause"/><method name="Next"/><method name="Previous"/>
<method name="SetPosition"><arg type="o" direction="in"/><arg type="x" direction="in"/></method>
<signal name="Seeked"><arg type="x"/></signal>
<property name="PlaybackStatus" type="s" access="read"/>
<property name="Metadata" type="a{sv}" access="read"/>
<property name="CanGoNext" type="b" access="read"/>
<property name="CanGoPrevious" type="b" access="read"/>
<property name="CanPlay" type="b" access="read"/>
<property name="CanPause" type="b" access="read"/>
<property name="CanSeek" type="b" access="read"/>
</interface></node>`);

const string = value => typeof value === 'string' ? value : '';

class Player extends EventEmitter {
    constructor(busName, pid) {
        super();
        this.busName = busName;
        this.pid = pid;
        this.playing = false;
        this.title = this.artist = this.album = this.artUrl = '';
        this.length = 0;
        this._position = 0;
        this._positionAt = 0;
        this._cancellable = new Gio.Cancellable();
        // Without a callback a proxy loads synchronously, and a player that hangs would hang the shell.
        this._app = new AppProxy(Gio.DBus.session, busName, PATH, () => this._ready(), this._cancellable);
        this._proxy = new PlayerProxy(Gio.DBus.session, busName, PATH, () => this._ready(), this._cancellable);
    }

    _ready() {
        this._loaded = (this._loaded ?? 0) + 1;
        if (this._loaded < 2 || this._cancellable.is_cancelled())
            return;
        this._changedId = this._proxy.connect('g-properties-changed', () => this._update());
        this._seekedId = this._proxy.connectSignal('Seeked', (_p, _s, [us]) => {
            this._setPosition(us);
            this.emit('changed');
        });
        this._update();
    }

    destroy() {
        this._cancellable.cancel();
        if (this._changedId) {
            this._proxy.disconnect(this._changedId);
            this._proxy.disconnectSignal(this._seekedId);
        }
        this.disconnectAll();
    }

    get identity() {
        return this.app?.get_name() ?? this._app.Identity ?? '';
    }

    get app() {
        const entry = this._app.DesktopEntry;
        const system = Shell.AppSystem.get_default();
        return (entry && system.lookup_app(`${entry}.desktop`)) ||
            Shell.WindowTracker.get_default().get_app_from_pid(this.pid);
    }

    get canNext() {
        return !!this._proxy.CanGoNext;
    }

    get canPrevious() {
        return !!this._proxy.CanGoPrevious;
    }

    get canToggle() {
        return !!(this.playing ? this._proxy.CanPause : this._proxy.CanPlay);
    }

    get canSeek() {
        return !!this._proxy.CanSeek && this.length > 0 && !!this._trackId;
    }

    /** Seconds into the track, carried forward from the last value the player gave. */
    get position() {
        const since = this.playing ? (GLib.get_monotonic_time() - this._positionAt) / 1e6 : 0;
        const position = Math.max(0, this._position + since);
        return this.length ? Math.min(position, this.length) : position;
    }

    toggle() {
        this._proxy.PlayPauseAsync().catch(logError);
    }

    next() {
        this._proxy.NextAsync().catch(logError);
    }

    previous() {
        this._proxy.PreviousAsync().catch(logError);
    }

    seek(seconds) {
        const us = Math.round(seconds * 1e6);
        this._setPosition(us);
        this._proxy.SetPositionAsync(this._trackId, us).catch(logError);
    }

    raise() {
        const window = this._window();
        if (window)
            Main.activateWindow(window);
        else if (this.app)
            this.app.activate();
        else if (this._app.CanRaise)
            this._app.RaiseAsync().catch(logError);
    }

    // A player without a desktop file, or whose sound comes from a daemon, still has a window of its name.
    _window() {
        const names = [this._app.DesktopEntry, this._app.Identity].filter(Boolean).map(name => name.toLowerCase());
        return global.display.list_all_windows().find(window => {
            const id = (window.get_wm_class() ?? '').toLowerCase();
            return names.includes(id) || names.includes(id.split('.').at(-1));
        });
    }

    /** Players do not announce their position, so it is asked for. */
    async refreshPosition() {
        try {
            const reply = await Gio.DBus.session.call(this.busName, PATH, 'org.freedesktop.DBus.Properties', 'Get',
                new GLib.Variant('(ss)', ['org.mpris.MediaPlayer2.Player', 'Position']),
                null, Gio.DBusCallFlags.NONE, -1, this._cancellable);
            this._setPosition(reply.recursiveUnpack()[0]);
            this.emit('position');
        } catch {
            // The player is gone, or has no position.
        }
    }

    _setPosition(us) {
        this._position = Number(us) / 1e6 || 0;
        this._positionAt = GLib.get_monotonic_time();
    }

    _update() {
        const metadata = {};
        for (const [key, value] of Object.entries(this._proxy.Metadata ?? {}))
            metadata[key] = value.recursiveUnpack();
        const artists = metadata['xesam:artist'];
        const title = string(metadata['xesam:title']);
        const playing = this._proxy.PlaybackStatus === 'Playing';
        if (playing && !this.playing)
            this.startedAt = GLib.get_monotonic_time();
        if (title !== this.title)
            this._setPosition(0);
        else
            this._setPosition(this.position * 1e6);
        this.playing = playing;
        this.title = title;
        this.artist = Array.isArray(artists) ? artists.filter(a => typeof a === 'string').join(', ') : string(artists);
        this.album = string(metadata['xesam:album']);
        this.artUrl = string(metadata['mpris:artUrl']);
        this.length = Number(metadata['mpris:length'] ?? 0) / 1e6 || 0;
        this._trackId = string(metadata['mpris:trackid']);
        this.emit('changed');
        this.refreshPosition();
    }
}

/**
 * Follows every MPRIS player. `current` is the one that started last among those playing; once
 * nothing plays it stays on the last one. Emits 'changed' for it, and 'position'.
 */
export class Players extends EventEmitter {
    constructor() {
        super();
        this.current = null;
        this._players = new Map();
        this._bus = new DBusProxy(Gio.DBus.session, 'org.freedesktop.DBus', '/org/freedesktop/DBus', () => {
            if (!this._players)
                return;
            this._ownerId = this._bus.connectSignal('NameOwnerChanged', (_p, _s, [name, , owner]) => {
                if (!name.startsWith(PREFIX))
                    return;
                this._remove(name);
                if (owner)
                    this._add(name).catch(logError);
            });
            this._list().catch(logError);
        });
    }

    destroy() {
        if (this._ownerId)
            this._bus.disconnectSignal(this._ownerId);
        for (const player of this._players.values())
            player.destroy();
        this._players = null;
        this.current = null;
        this.disconnectAll();
    }

    async _list() {
        const [names] = await this._bus.ListNamesAsync();
        await Promise.all(names.filter(name => name.startsWith(PREFIX)).map(name => this._add(name)));
    }

    async _add(name) {
        const [pid] = await this._bus.GetConnectionUnixProcessIDAsync(name).catch(() => [0]);
        if (!pid || !this._players || this._players.has(name))
            return;
        const player = new Player(name, pid);
        this._players.set(name, player);
        player.connect('changed', () => this._pick(player));
        player.connect('position', () => player === this.current && this.emit('position'));
    }

    _remove(name) {
        const player = this._players.get(name);
        if (!player)
            return;
        player.destroy();
        this._players.delete(name);
        this._pick(player);
    }

    _pick(changed) {
        const players = [...this._players.values()].filter(player => player.title);
        const playing = players.filter(player => player.playing).sort((a, b) => b.startedAt - a.startedAt);
        const next = playing[0] ?? (players.includes(this.current) ? this.current : players[0]) ?? null;
        if (next === this.current && changed !== next)
            return;
        this.current = next;
        this.emit('changed');
    }
}
