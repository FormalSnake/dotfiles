import Clutter from 'gi://Clutter';
import Pango from 'gi://Pango';
import St from 'gi://St';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';

import {Artwork} from './artwork.js';
import {Cover, Panel} from './panel.js';
import {Players} from './players.js';
import {Spectrum} from './spectrum.js';
import {Visualizer} from './visualizer.js';

export default class NowPlaying extends Extension {
    enable() {
        this.players = new Players();
        this.artwork = new Artwork();
        this.spectrum = new Spectrum();
        this.button = new PanelMenu.Button(0.5, 'Now Playing');
        this.button.hide();

        const row = new St.BoxLayout({style_class: 'np-bar'});
        this.cover = new Cover(this.artwork, true);
        this.title = new St.Label({style_class: 'np-track', y_align: Clutter.ActorAlign.CENTER});
        this.title.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        this.visualizer = new Visualizer(this.spectrum);
        row.add_child(this.cover.actor);
        row.add_child(this.title);
        row.add_child(this.visualizer.actor);
        this.button.add_child(row);
        this.panel = new Panel(this.button.menu, this.players, this.artwork);

        this.players.connect('changed', () => this._update());
        this.players.connect('position', () => this.panel.updateTime());
        this.artwork.connect('changed', () => this._updateCover());
        this.button.menu.connect('open-state-changed', () => {
            this._syncMotion();
            this.panel.sync();
        });
        this.button.connect('notify::mapped', () => this._syncMotion());
        this.button.connect('destroy', () => this._dispose());
        global.display.connectObject('in-fullscreen-changed', () => this._syncMotion(), this);
        Main.layoutManager.connectObject('monitors-changed', () => this._syncMotion(), this);
        St.Settings.get().connectObject(
            'notify::enable-animations', () => this._syncMotion(),
            'notify::reduced-motion', () => this._syncMotion(), this);
        Main.panel.addToStatusArea(this.uuid, this.button, 0, 'right');
        this._updateCover();
    }

    _update() {
        const player = this.players.current;
        if (player?.title) {
            this.artwork.setTrack(player);
            this.title.text = player.title;
            this.button.accessible_name = [player.title, player.artist].filter(Boolean).join(', ');
            this.button.show();
        } else {
            this.artwork.setTrack(null);
            this.button.hide();
        }
        this._syncMotion();
        this.panel.sync();
    }

    _updateCover() {
        this.cover.sync(this.artwork);
        this.visualizer.actor.style = `color: ${this.artwork.accent};`;
        this.panel.updateCover(this.artwork);
    }

    _syncMotion() {
        const player = this.players.current;
        const settings = St.Settings.get();
        const visible = this.button.mapped && !Main.layoutManager.primaryMonitor?.inFullscreen;
        const animate = visible && settings.enable_animations && !settings.reduced_motion;
        const play = !!(animate && player?.playing && player.title);
        this.artwork.setMode({play, large: this.button.menu.isOpen});
        this.spectrum.listen(play ? player : null);
        this.visualizer.sync(play, animate);
    }

    disable() {
        this.button?.destroy();
    }

    _dispose() {
        global.display.disconnectObject(this);
        Main.layoutManager.disconnectObject(this);
        St.Settings.get().disconnectObject(this);
        this.visualizer.stop();
        this.artwork.destroy();
        this.spectrum.destroy();
        this.players.destroy();
        this.button = this.title = this.cover = this.panel = this.visualizer = null;
        this.artwork = this.spectrum = this.players = null;
    }
}
