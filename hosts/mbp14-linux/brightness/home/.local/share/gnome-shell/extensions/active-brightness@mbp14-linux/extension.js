import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import Meta from 'gi://Meta';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';

Gio._promisify(Gio.Subprocess.prototype, 'communicate_utf8_async');

const DRM = '/sys/class/drm';
const LUMINANCE = '10';
const TRIES = 12;

const monitorKey = m => [m.get_connector(), m.get_vendor(), m.get_product(), m.get_serial()].join('/');

// Doubles up to 2 s: a display that is waking up answers nothing for several seconds.
const backOff = attempt => new Promise(resolve =>
    GLib.timeout_add_once(GLib.PRIORITY_DEFAULT, Math.min(2000, 50 * 2 ** attempt), resolve));

function findBus(connector) {
    const cards = Gio.File.new_for_path(DRM).enumerate_children('standard::name', Gio.FileQueryInfoFlags.NONE, null);
    for (const card of cards) {
        const ddc = `${DRM}/${card.get_name()}/ddc`;
        if (card.get_name().endsWith(`-${connector}`) && GLib.file_test(ddc, GLib.FileTest.IS_SYMLINK))
            return GLib.file_read_link(ddc).match(/i2c-(\d+)$/)?.[1] ?? null;
    }
    return null;
}

async function ddcutil(bus, ...args) {
    // ddcutil's adaptive sleeps get shorter until the display stops answering.
    const process = Gio.Subprocess.new(
        ['ddcutil', '--bus', bus, '--skip-ddc-checks', '--disable-dynamic-sleep', ...args],
        Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
    const [stdout] = await process.communicate_utf8_async(null, null);
    return stdout;
}

async function readLuminance(bus) {
    const match = (await ddcutil(bus, 'getvcp', LUMINANCE, '--brief')).match(/^VCP 10 C (\d+) (\d+)$/m);
    return match && {value: Number(match[1]), max: Number(match[2])};
}

// The part of Meta.Backlight that the shell's brightness manager uses.
const DdcBacklight = GObject.registerClass({
    Properties: {
        'brightness': GObject.ParamSpec.int('brightness', null, null, GObject.ParamFlags.READWRITE, 0, 65535, 0),
    },
}, class DdcBacklight extends GObject.Object {
    constructor(bus, {value, max}) {
        super();
        this._bus = bus;
        this._target = value;
        this._applied = value;
        this.brightnessMin = 0;
        this.brightnessMax = max;
    }

    get brightness() {
        return this._target;
    }

    set brightness(value) {
        this._target = Math.round(value);
        if (!this._writing)
            this._write().catch(e => console.error(e)).finally(() => (this._writing = false));
    }

    destroy() {
        this._destroyed = true;
    }

    // Displays drop writes without an error, so the last one is read back.
    async _write() {
        this._writing = true;
        // The manager can set several values in one pass; only the last one counts.
        await Promise.resolve();
        for (let attempt = 0; attempt < TRIES && !this._destroyed && this._applied !== this._target;) {
            const value = this._target;
            this._applied = null;
            await ddcutil(this._bus, '--noverify', 'setvcp', LUMINANCE, `${value}`);
            if (value !== this._target) {
                attempt = 0;
                continue;
            }
            this._applied = (await readLuminance(this._bus))?.value ?? null;
            if (this._applied !== value)
                await backOff(attempt++);
        }
    }
});

export default class ActiveBrightness extends Extension {
    enable() {
        const backlights = new Map();
        this._backlights = backlights;
        this._probing = new Set();
        this._manager = Main.brightnessManager;
        this._injections = new InjectionManager();

        this._injections.overrideMethod(Meta.Monitor.prototype, 'get_backlight', original => function () {
            return original.call(this) ?? backlights.get(monitorKey(this)) ?? null;
        });
        // The manager rebuilds the built-in display's scale from the backlight, which the light sensor
        // and dimming have already changed, and would apply them twice.
        const builtin = this._manager.scales.find(scale => this._manager._isBuiltinMonitor(scale.monitor));
        let builtinValue = builtin?.value ?? -1;
        this._injections.overrideMethod(this._manager, '_getSavedBrightnesses', original => function (monitors) {
            const saved = original.call(this, monitors);
            for (const monitor of monitors.filter(m => this._isBuiltinMonitor(m)))
                saved.set(monitor, builtinValue);
            return saved;
        });
        // The light sensor sits in the laptop, so it only drives the built-in display.
        this._injections.overrideMethod(this._manager, '_sync', original => function (...args) {
            original.apply(this, args);
            const limit = this._dimmingEnabled ? this._dimmingTarget : 1;
            for (const scale of this.scales) {
                if (this._isBuiltinMonitor(scale.monitor))
                    builtinValue = scale.value;
                else if (scale.monitor.get_monitors().some(m => m.get_backlight() instanceof DdcBacklight))
                    scale.setBacklight(Math.min(limit, scale.value));
            }
        });

        global.backend.get_monitor_manager().connectObject('monitors-changed', () => this._probe(), this);
        this._probe();
    }

    disable() {
        global.backend.get_monitor_manager().disconnectObject(this);
        this._backlights.forEach(backlight => backlight.destroy());
        this._backlights.clear();
        this._backlights = null;
        this._manager._monitorsChanged();
        this._injections.clear();
        this._manager = null;
    }

    _probe() {
        const monitors = new Map(global.backend.get_monitor_manager().get_logical_monitors()
            .flatMap(logical => logical.get_monitors())
            .filter(monitor => !monitor.is_builtin())
            .map(monitor => [monitorKey(monitor), monitor.get_connector()]));

        for (const [key, backlight] of this._backlights) {
            if (!monitors.has(key)) {
                backlight.destroy();
                this._backlights.delete(key);
            }
        }
        for (const [key, connector] of monitors) {
            if (!this._backlights.has(key) && !this._probing.has(key))
                this._add(key, connector).catch(e => console.error(e));
        }
    }

    async _add(key, connector) {
        const bus = findBus(connector);
        if (bus === null)
            return;
        const {_backlights: backlights, _probing: probing} = this;
        probing.add(key);
        let luminance = null;
        try {
            for (let attempt = 0; attempt < TRIES && !luminance && this._backlights === backlights; attempt++) {
                luminance = await readLuminance(bus);
                if (!luminance)
                    await backOff(attempt);
            }
        } finally {
            probing.delete(key);
        }
        if (!luminance?.max || this._backlights !== backlights)
            return;
        backlights.set(key, new DdcBacklight(bus, luminance));
        this._manager._monitorsChanged();
        // Drops it again if the display went away while it was being read.
        this._probe();
    }
}
