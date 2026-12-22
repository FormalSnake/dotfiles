import Atk from 'gi://Atk';
import Clutter from 'gi://Clutter';
import Cogl from 'gi://Cogl';
import GLib from 'gi://GLib';
import Pango from 'gi://Pango';
import St from 'gi://St';
import {Slider} from 'resource:///org/gnome/shell/ui/slider.js';

const CENTER = Clutter.ActorAlign.CENTER;
const VERTICAL = Clutter.Orientation.VERTICAL;

function clock(seconds) {
    const hours = Math.floor(seconds / 3600);
    const minutes = Math.floor(seconds / 60) % 60;
    const pad = n => String(n).padStart(2, '0');
    return `${hours ? hours + ':' + pad(minutes) : minutes}:${pad(Math.floor(seconds) % 60)}`;
}

export class Cover {
    constructor(artwork, small) {
        const size = small ? 20 : 112;
        const radius = small ? 4 : 12;
        this.actor = new St.Widget({
            layout_manager: new Clutter.BinLayout(),
            style: `width: ${size}px; height: ${size}px; border-radius: ${radius}px;`,
            style_class: small ? 'np-thumb' : 'np-cover',
            x_expand: false, y_expand: false,
            y_align: CENTER,
        });
        this._note = new St.Icon({icon_name: 'audio-x-generic-symbolic', x_align: CENTER, y_align: CENTER});
        this._image = new St.Widget({content: artwork.content, x_expand: true, y_expand: true});
        this._image.set_content_scaling_filters(Clutter.ScalingFilter.TRILINEAR, Clutter.ScalingFilter.LINEAR);

        // Clutter 51 pads its offscreen texture by two logical pixels before the actor and one after it.
        const mask = Cogl.Snippet.new(Cogl.SnippetHook.FRAGMENT, null, `
            float side = ${size}.0;
            float r = ${radius}.0;
            vec2 xy = cogl_tex_coord0_in.xy * (side + 3.0) - 2.0;
            vec2 p = abs(xy - side * 0.5) - (side * 0.5 - r);
            float d = length(max(p, vec2(0.0))) + min(max(p.x, p.y), 0.0) - r;
            float pixel = fwidth(xy.x);
            cogl_color_out.rgb = mix(cogl_color_out.rgb, vec3(cogl_color_out.a),
                0.09 * smoothstep(-1.5 * pixel, -0.5 * pixel, d));
            cogl_color_out *= 1.0 - smoothstep(-0.5 * pixel, 0.5 * pixel, d);
        `);
        this._image.add_effect(Clutter.ShaderEffect.new_with_snippet(mask));
        this.actor.add_child(this._image);
        this.actor.add_child(this._note);
        this.sync(artwork);
    }

    sync(artwork) {
        this._note.visible = !artwork.hasCover;
        this._image.visible = artwork.hasCover;
    }
}

function button(name, action) {
    const actor = new St.Button({
        can_focus: true,
        track_hover: true,
        style_class: 'icon-button np-control',
        accessible_name: name,
        y_align: CENTER,
        child: new St.Icon(),
    });
    actor.set_pivot_point(0.5, 0.5);
    actor.connect('notify::pressed', () => {
        const scale = actor.pressed && !St.Settings.get().reduced_motion ? 0.96 : 1;
        actor.ease({scale_x: scale, scale_y: scale, duration: 100, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
    });
    actor.connect('clicked', () => {
        if (actor.reactive)
            action();
    });
    return actor;
}

function sensitive(actor, enabled) {
    actor.reactive = actor.can_focus = enabled;
    actor.opacity = enabled ? 255 : 92;
}

export class Panel {
    constructor(menu, players, artwork) {
        this._menu = menu;
        this._players = players;
        const box = menu.box;
        box.add_style_class_name('np-panel');
        box.connect('destroy', () => this._stopTimer());
        const header = new St.BoxLayout({style_class: 'np-header'});
        box.add_child(header);
        this.cover = new Cover(artwork, false);
        this.open = new St.Button({can_focus: true, track_hover: true, style_class: 'np-open', child: this.cover.actor});
        this.open.connect('clicked', () => {
            menu.close();
            players.current?.raise();
        });
        header.add_child(this.open);

        this._labels = new St.BoxLayout({orientation: VERTICAL, y_align: CENTER, x_expand: true});
        header.add_child(this._labels);
        this.title = new St.Label({style_class: 'np-title'});
        this.title.clutter_text.line_wrap = true;
        this.title.clutter_text.line_wrap_mode = Pango.WrapMode.WORD_CHAR;
        this.title.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        this.artist = new St.Label({style_class: 'np-artist'});
        this.album = new St.Label({style_class: 'np-album'});
        this._labels.add_child(this.title);
        this._labels.add_child(this.artist);
        this._labels.add_child(this.album);

        this.slider = new Slider(0);
        this.slider.add_style_class_name('np-seek');
        this.slider.accessible_name = 'Playback position';
        this._seekRow = new St.Bin({child: this.slider, style_class: 'np-seek-row'});
        box.add_child(this._seekRow);
        this.slider.connect('key-focus-in', () => this._seekRow.add_style_pseudo_class('focus'));
        this.slider.connect('key-focus-out', () => this._seekRow.remove_style_pseudo_class('focus'));
        this.slider.connect('drag-begin', () => {
            this._dragging = true;
            this._dragTrack = this._track;
        });
        this.slider.connect('notify::value', () => {
            if (this._syncing)
                return;
            if (this._dragging)
                this.updateTime();
            else
                this._seek();
        });
        this.slider.connect('drag-end', () => {
            this._dragging = false;
            if (this._dragTrack === this._track)
                this._seek();
            this._dragTrack = null;
            this.updateTime();
        });

        this._times = new St.BoxLayout({style_class: 'np-times'});
        this._elapsed = new St.Label({x_expand: true});
        this._remaining = new St.Label();
        this._times.add_child(this._elapsed);
        this._times.add_child(this._remaining);
        box.add_child(this._times);

        const controls = new St.BoxLayout({style_class: 'np-controls', x_align: CENTER});
        this.previous = button('Previous track', () => players.current?.previous());
        this.previous.child.icon_name = 'media-skip-backward-symbolic';
        this.toggle = button('Play', () => players.current?.toggle());
        this.toggle.add_style_class_name('np-toggle');
        this.next = button('Next track', () => players.current?.next());
        this.next.child.icon_name = 'media-skip-forward-symbolic';
        controls.add_child(this.previous);
        controls.add_child(this.toggle);
        controls.add_child(this.next);
        box.add_child(controls);
    }

    updateCover(artwork) {
        this.cover.sync(artwork);
        this.slider.style = `-barlevel-active-background-color: ${artwork.accent};`;
    }

    _stopTimer() {
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = 0;
    }

    sync() {
        this._stopTimer();
        const player = this._players.current;
        if (!this._menu.isOpen || !player?.title) {
            this._track = null;
            return;
        }
        const {title, artist, album, length, playing, canSeek, identity} = player;
        if (this._track?.player !== player || this.title.text !== title || this.album.text !== album ||
            this.artist.text !== artist || this._track.length !== length) {
            if (this._track && !St.Settings.get().reduced_motion) {
                this._labels.opacity = 130;
                this._labels.ease({opacity: 255, duration: 150, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
            }
            this._track = {player, length};
            player.refreshPosition();
            this.title.text = title;
            this.artist.text = artist;
            this.artist.visible = !!artist;
            this.album.text = album;
            this.album.visible = !!album && album !== title && album !== artist;
        }
        this.open.accessible_name = identity ? `Open ${identity}` : 'Open player';
        this.toggle.child.icon_name = playing ? 'media-playback-pause-symbolic' : 'media-playback-start-symbolic';
        this.toggle.accessible_name = playing ? 'Pause' : 'Play';
        sensitive(this.previous, player.canPrevious);
        sensitive(this.toggle, player.canToggle);
        sensitive(this.next, player.canNext);
        this._seekRow.visible = this._times.visible = length > 0;
        this.slider.reactive = this.slider.can_focus = canSeek;
        this.slider.accessible_role = canSeek ? Atk.Role.SLIDER : Atk.Role.LEVEL_BAR;
        if (canSeek)
            this.slider.remove_style_class_name('np-readonly');
        else
            this.slider.add_style_class_name('np-readonly');
        this.updateTime();
        if (playing && length > 0) {
            this._timer = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 250, () => {
                this.updateTime();
                return GLib.SOURCE_CONTINUE;
            });
        }
    }

    _seek() {
        const player = this._players.current;
        if (this._menu.isOpen && player?.canSeek)
            player.seek(this.slider.value * player.length);
    }

    updateTime() {
        const player = this._players.current;
        if (!this._menu.isOpen || !player?.length)
            return;
        const position = this._dragging ? this.slider.value * player.length : player.position;
        if (!this._dragging) {
            this._syncing = true;
            this.slider.value = position / player.length;
            // The slider adds a scroll step to the value it last had from the user, not to this one.
            this.slider._unsnappedValue = this.slider.value;
            this._syncing = false;
        }
        this._elapsed.text = clock(position);
        this._remaining.text = `−${clock(Math.ceil(player.length - position))}`;
    }
}
