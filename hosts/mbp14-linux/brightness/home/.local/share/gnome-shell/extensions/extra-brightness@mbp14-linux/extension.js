import Clutter from 'gi://Clutter';
import Cogl from 'gi://Cogl';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {QuickToggle, SystemIndicator} from 'resource:///org/gnome/shell/ui/quickSettings.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

Gio._promisify(Gio.DBusConnection.prototype, 'call');

const DISPLAY_CONFIG = ['org.gnome.Mutter.DisplayConfig', '/org/gnome/Mutter/DisplayConfig', 'org.gnome.Mutter.DisplayConfig'];
const TEMPORARY = 1;
const COLOR_MODE_DEFAULT = 0;
const COLOR_MODE_BT2100 = 1;

// The panel peaks at 1600 nits and the backlight's maximum is 600. In BT.2100 mode mutter blends
// in gamma 2.2, so that is the space the gain applies in.
const GAIN = (1600 / 600) ** (1 / 2.2);
const FADE_MS = 600;
// Locking disables and enables this extension again while it unloads the ones that stop there.
const HANDOVER_MS = 500;

let handover = null;

const callDisplayConfig = async (method, parameters = null) =>
    (await Gio.DBus.session.call(...DISPLAY_CONFIG, method, parameters, null, Gio.DBusCallFlags.NONE, -1, null))
        .recursiveUnpack();

const isHdr = monitor => monitor[2]['color-mode'] === COLOR_MODE_BT2100;

async function findBuiltin() {
    const [, monitors] = await callDisplayConfig('GetCurrentState');
    return monitors.find(([, , properties]) => properties['is-builtin']) ?? null;
}

async function setBuiltinColorMode(colorMode) {
    const [serial, monitors, logicalMonitors, properties] = await callDisplayConfig('GetCurrentState');
    const builtin = monitors.find(([, , monitor]) => monitor['is-builtin']);
    if (!builtin || builtin[2]['color-mode'] === colorMode)
        return;
    const byConnector = new Map(monitors.map(monitor => [monitor[0][0], monitor]));
    const configs = logicalMonitors.map(([x, y, scale, transform, primary, specs]) =>
        [x, y, scale, transform, primary, specs.map(([connector]) => {
            const [, modes, monitor] = byConnector.get(connector);
            const [mode] = modes.find(([, , , , , , flags]) => flags['is-current']);
            const options = {};
            if (monitor['supported-color-modes']) {
                options['color-mode'] = GLib.Variant.new_uint32(
                    monitor['is-builtin'] ? colorMode : monitor['color-mode']);
            }
            if (monitor['rgb-range'] !== undefined)
                options['rgb-range'] = GLib.Variant.new_uint32(monitor['rgb-range']);
            if (monitor['is-underscanning'] !== undefined)
                options['underscanning'] = GLib.Variant.new_boolean(monitor['is-underscanning']);
            return [connector, mode, options];
        })]);
    await callDisplayConfig('ApplyMonitorsConfig', new GLib.Variant('(uua(iiduba(ssa{sv}))a{sv})', [
        serial, TEMPORARY, configs,
        {'layout-mode': GLib.Variant.new_uint32(properties['layout-mode'])},
    ]));
}

// In BT.2100 mode mutter blends on a float framebuffer, so multiplying what is already drawn makes
// it brighter instead of clipping it. The opacity fades the effect in and out.
const LightLayer = GObject.registerClass(
class LightLayer extends Clutter.Actor {
    _init() {
        super._init({reactive: false, opacity: 0});
        this._pipeline = Cogl.Pipeline.new(global.stage.context.get_backend().get_cogl_context());
        this._pipeline.set_blend('RGB = ADD(SRC_COLOR*(DST_COLOR), DST_COLOR) A = ADD(SRC_COLOR*(0), DST_COLOR)');
    }

    vfunc_paint_node(root, paintContext) {
        // Screenshots are painted into a framebuffer of their own and keep their normal colours.
        const framebuffer = paintContext.get_framebuffer();
        if (!global.stage.peek_stage_views().some(view => view.get_framebuffer() === framebuffer))
            return;
        const level = (GAIN - 1) * this.get_paint_opacity() / 255;
        const color = new Cogl.Color();
        color.init_from_4f(level, level, level, 1);
        this._pipeline.set_color(color);
        const node = Clutter.PipelineNode.new(this._pipeline);
        node.add_rectangle(new Clutter.ActorBox({x2: this.width, y2: this.height}));
        root.add_child(node);
    }
});

function builtinScale() {
    const manager = Main.brightnessManager;
    return manager.scales.find(scale => manager._isBuiltinMonitor(scale.monitor)) ?? null;
}

function setBrightness(value) {
    const scale = builtinScale();
    if (scale && value !== null)
        scale.value = value;
}

export default class ExtraBrightness extends Extension {
    enable() {
        this._layer = new LightLayer();
        global.stage.add_child(this._layer);

        this._toggle = new QuickToggle({
            title: 'Extra Brightness',
            iconName: 'display-brightness-symbolic',
            toggleMode: true,
            visible: false,
        });
        this._on = false;
        this._busy = false;
        this._savedBrightness = null;
        if (handover) {
            GLib.source_remove(handover.timeout);
            this._savedBrightness = handover.brightness;
            handover = null;
            this._on = true;
            this._toggle.checked = true;
            this._layer.opacity = 255;
            global.compositor.disable_unredirect();
        }
        this._toggle.connect('notify::checked', () => this._sync());
        this._indicator = new SystemIndicator();
        this._indicator.quickSettingsItems.push(this._toggle);
        Main.panel.statusArea.quickSettings.addExternalIndicator(this._indicator);

        global.backend.get_monitor_manager().connectObject('monitors-changed', () => this._monitorsChanged(), this);
        this._monitorsChanged();
    }

    disable() {
        global.backend.get_monitor_manager().disconnectObject(this);
        if (this._on) {
            global.compositor.enable_unredirect();
            const brightness = this._savedBrightness;
            handover = {
                brightness,
                timeout: GLib.timeout_add_once(GLib.PRIORITY_DEFAULT, HANDOVER_MS, () => {
                    handover = null;
                    setBrightness(brightness);
                    setBuiltinColorMode(COLOR_MODE_DEFAULT).catch(logError);
                }),
            };
        }
        this._on = false;
        this._toggle.destroy();
        this._indicator.destroy();
        this._layer.destroy();
        this._toggle = this._indicator = this._layer = null;
    }

    async _sync() {
        const toggle = this._toggle;
        const on = toggle.checked;
        if (this._busy || on === !!this._on)
            return;
        this._busy = true;
        this._on = on;
        try {
            if (on) {
                this._savedBrightness = builtinScale()?.value ?? null;
                global.compositor.disable_unredirect();
                await setBuiltinColorMode(COLOR_MODE_BT2100);
                if (this._toggle !== toggle)
                    return;
                setBrightness(1);
                this._fade(255);
            } else {
                setBrightness(this._savedBrightness);
                global.compositor.enable_unredirect();
                await this._fade(0);
                await setBuiltinColorMode(COLOR_MODE_DEFAULT);
            }
        } catch (e) {
            logError(e);
            if (this._toggle === toggle)
                toggle.checked = false;
        }
        if (this._toggle !== toggle)
            return;
        this._busy = false;
        this._sync();
    }

    _fade(opacity) {
        return new Promise(resolve => this._layer.ease({
            opacity,
            duration: FADE_MS,
            mode: Clutter.AnimationMode.EASE_OUT_QUAD,
            onStopped: resolve,
        }));
    }

    async _monitorsChanged() {
        const builtin = await findBuiltin().catch(logError);
        if (!this._toggle)
            return;
        const monitor = Main.layoutManager.monitors[
            global.backend.get_monitor_manager().get_monitor_for_connector(builtin?.[0][0] ?? '')];
        this._toggle.visible = !!monitor && !!builtin[2]['supported-color-modes']?.includes(COLOR_MODE_BT2100);
        if (monitor) {
            this._layer.set_position(monitor.x, monitor.y);
            this._layer.set_size(monitor.width, monitor.height);
        }
        // Another display configuration took the panel out of HDR.
        if (this._on && !this._busy && !(monitor && isHdr(builtin))) {
            this._layer.remove_all_transitions();
            this._layer.opacity = 0;
            this._toggle.checked = false;
        }
    }
}
