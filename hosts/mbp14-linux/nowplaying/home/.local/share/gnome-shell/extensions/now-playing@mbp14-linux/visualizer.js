import Cairo from 'cairo';
import Clutter from 'gi://Clutter';
import GLib from 'gi://GLib';
import St from 'gi://St';
import {BANDS} from './spectrum.js';

export class Visualizer {
    constructor(spectrum) {
        this._spectrum = spectrum;
        this.actor = new St.DrawingArea({style_class: 'np-wave', y_align: Clutter.ActorAlign.CENTER});
        this.actor.connect('repaint', () => this._paint());
    }

    sync(playing, animate) {
        this._playing = playing;
        if (!animate) {
            this.stop();
            this._spectrum.levels.fill(0);
            this.actor.queue_repaint();
        } else if (playing && !this._tick) {
            let last = GLib.get_monotonic_time();
            this._tick = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 33, () => {
                const now = GLib.get_monotonic_time();
                const moving = this._spectrum.step((now - last) / 1e6);
                last = now;
                if (moving)
                    this.actor.queue_repaint();
                if (moving || this._playing)
                    return GLib.SOURCE_CONTINUE;
                this._tick = 0;
                return GLib.SOURCE_REMOVE;
            });
        }
    }

    stop() {
        if (this._tick)
            GLib.source_remove(this._tick);
        this._tick = 0;
    }

    _paint() {
        const cr = this.actor.get_context();
        const [width, height] = this.actor.get_surface_size();
        const diameter = width / (2 * BANDS - 1);
        cr.setSourceColor(this.actor.get_theme_node().get_foreground_color());
        cr.setLineCap(Cairo.LineCap.ROUND);
        cr.setLineWidth(diameter);
        this._spectrum.levels.forEach((level, i) => {
            const x = (2 * i + 0.5) * diameter;
            const size = (height - diameter) * level;
            cr.moveTo(x, (height - size) / 2);
            cr.lineTo(x, (height + size) / 2);
        });
        cr.stroke();
        cr.$dispose();
    }
}
