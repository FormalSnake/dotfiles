import Gio from 'gi://Gio';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const DRM = '/sys/class/drm';

// The panel's width and the rows its notch takes, in pixels, as Aurora's kernel reports them.
function readNotch(connector) {
    const cards = Gio.File.new_for_path(DRM).enumerate_children('standard::name', Gio.FileQueryInfoFlags.NONE, null);
    for (const card of cards) {
        if (!card.get_name().endsWith(`-${connector}`))
            continue;
        const file = Gio.File.new_for_path(`${DRM}/${card.get_name()}/panel_geometry`);
        if (!file.query_exists(null))
            continue;
        const text = new TextDecoder().decode(file.load_contents(null)[1]);
        const width = Number(text.match(/^panel_width (\d+)$/m)?.[1]);
        const rows = Number(text.match(/^safe_area \d+ (\d+) /m)?.[1]);
        if (width && rows)
            return {width, rows};
    }
    return null;
}

export default class NotchStrip extends Extension {
    enable() {
        this._strips = [];
        Main.layoutManager.connectObject('monitors-changed', () => this._sync(), this);
        global.display.connectObject('in-fullscreen-changed', () => this._sync(), this);
        this._sync();
    }

    disable() {
        global.display.disconnectObject(this);
        Main.layoutManager.disconnectObject(this);
        this._clear();
        this._strips = null;
    }

    _clear() {
        for (const strip of this._strips.splice(0))
            strip.destroy();
    }

    _sync() {
        this._clear();
        const {monitors, primaryIndex} = Main.layoutManager;
        for (const logical of global.backend.get_monitor_manager().get_logical_monitors()) {
            // On the primary display the top bar covers the notch (Aurora Top Bar).
            const index = logical.get_number();
            const outputs = logical.get_monitors();
            if (index === primaryIndex || outputs.length !== 1 || !outputs[0].is_builtin())
                continue;
            const {x, y, width, height, inFullscreen} = monitors[index];
            // Turned on its side, the notch is not at the top.
            if (height > width)
                continue;
            const notch = readNotch(outputs[0].get_connector());
            if (!notch)
                continue;
            const strip = new St.Widget({
                style: 'background-color: #000;',
                x, y, width,
                height: Math.ceil(notch.rows * width / notch.width),
            });
            Main.layoutManager.addChrome(strip, {affectsStruts: true});
            // trackFullscreen misses a window that is fullscreen before the strip is allocated.
            strip.visible = !inFullscreen;
            this._strips.push(strip);
        }
    }
}
