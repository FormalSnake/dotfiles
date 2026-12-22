import Cogl from 'gi://Cogl';
import GdkPixbuf from 'gi://GdkPixbuf';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import {EventEmitter} from 'resource:///org/gnome/shell/misc/signals.js';

import {AppleMusic} from './applemusic.js';

Gio._promisify(Gio.InputStream.prototype, 'read_bytes_async');
Gio._promisify(Gio.File.prototype, 'load_bytes_async');
Gio._promisify(Gio.Subprocess.prototype, 'communicate_utf8_async');
Gio._promisify(Gio.Subprocess.prototype, 'wait_check_async');
Gio._promisify(GdkPixbuf.Pixbuf, 'new_from_stream_async', 'new_from_stream_finish');

const STILL_SIZE = 640;
// The top bar's cover is a few dozen pixels wide, the panel's a few hundred.
const SMALL = {size: 96, maxFps: 15};
const LARGE = {size: 640, maxFps: 30};
// A track that is skipped straight past is not worth a lookup.
const LOOKUP_DELAY = 1500;
const DEFAULT_ACCENT = '#ffffff';

const squareOf = size => `scale=${size}:${size}:force_original_aspect_ratio=increase,crop=${size}:${size}`;
const isCancelled = error => error.matches?.(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED);

/** The cover's most colourful tone, light enough to read on the black bar. */
function accentOf(pixbuf) {
    const small = pixbuf.scale_simple(24, 24, GdkPixbuf.InterpType.BILINEAR);
    const pixels = small.read_pixel_bytes().toArray();
    const {rowstride, n_channels: channels} = small;
    const buckets = Array.from({length: 12}, () => ({weight: 0, r: 0, g: 0, b: 0}));
    for (let y = 0; y < 24; y++) {
        for (let x = 0; x < 24; x++) {
            const [r, g, b] = pixels.subarray(y * rowstride + x * channels);
            const max = Math.max(r, g, b);
            const chroma = max - Math.min(r, g, b);
            if (chroma < 28)
                continue;
            const hue = max === r ? ((g - b) / chroma + 6) % 6 : max === g ? (b - r) / chroma + 2 : (r - g) / chroma + 4;
            const bucket = buckets[Math.floor(hue * 2) % 12];
            const weight = chroma * chroma;
            bucket.weight += weight;
            bucket.r += r * weight;
            bucket.g += g * weight;
            bucket.b += b * weight;
        }
    }
    const best = buckets.reduce((a, b) => b.weight > a.weight ? b : a);
    if (best.weight < 60000)
        return DEFAULT_ACCENT;
    let rgb = [best.r, best.g, best.b].map(sum => sum / best.weight);
    const scale = 235 / Math.max(...rgb);
    rgb = rgb.map(value => value * scale);
    const luminance = (0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]) / 255;
    const lift = Math.max(0, (0.5 - luminance) / (1 - luminance));
    return `#${rgb.map(value => Math.round(value + (255 - value) * lift).toString(16).padStart(2, '0')).join('')}`;
}

/** Decodes a looping mp4 through ffmpeg, one frame for each time it is asked. */
class Decoder {
    constructor(path, {size, fps}, start) {
        this._cancellable = new Gio.Cancellable();
        this._frame = new Uint8Array(size * size * 4);
        this._process = Gio.Subprocess.new([
            'ffmpeg', '-nostdin', '-loglevel', 'error', '-threads', '1', '-stream_loop', '-1', '-ss', start.toFixed(3),
            '-i', path, '-an', '-vf', `fps=${fps},${squareOf(size)}`, '-f', 'rawvideo', '-pix_fmt', 'rgba', '-',
        ], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
        this._stdout = this._process.get_stdout_pipe();
    }

    /** The next frame, or null once ffmpeg has ended. Every frame comes in the same array. */
    async next() {
        const frame = this._frame;
        for (let filled = 0; filled < frame.length;) {
            const bytes = await this._stdout.read_bytes_async(frame.length - filled, GLib.PRIORITY_DEFAULT_IDLE,
                this._cancellable);
            if (bytes.get_size() === 0)
                return null;
            frame.set(bytes.toArray(), filled);
            filled += bytes.get_size();
        }
        return frame;
    }

    destroy() {
        this._cancellable.cancel();
        this._process.force_exit();
    }
}

/**
 * The current track's cover as one ClutterContent, which any number of actors can show. It starts as
 * the player's own picture; while `play` is on and Apple Music has a moving cover, its frames follow
 * in the same content. Emits 'changed' when the picture, `accent` or `animated` changes.
 */
export class Artwork extends EventEmitter {
    constructor() {
        super();
        this.content = St.ImageContent.new_with_preferred_size(STILL_SIZE, STILL_SIZE);
        this.accent = DEFAULT_ACCENT;
        this.hasCover = false;
        this.animated = false;
        this._apple = new AppleMusic();
        this._motion = null;
        this._playing = false;
        this._large = false;
        this._track = {artist: '', album: '', artUrl: ''};
    }

    destroy() {
        this._cancellable?.cancel();
        this._stop();
        this._clearDelay();
        this._apple.destroy();
        this.disconnectAll();
    }

    /** null when no player is left. */
    setTrack(player) {
        const {artist, album, artUrl} = player ?? {artist: '', album: '', artUrl: ''};
        const before = this._track;
        if (before.artist === artist && before.album === album && before.artUrl === artUrl)
            return;
        this._track = {artist, album, artUrl};
        const sameAlbum = before.artist === artist && before.album === album && album;
        if (sameAlbum && this._motion)
            return;
        this._cancellable?.cancel();
        this._cancellable = new Gio.Cancellable();
        this._stop();
        this._clearDelay();
        this._motion = null;
        this.animated = false;
        if (!player) {
            this.hasCover = false;
            this.accent = DEFAULT_ACCENT;
            this.emit('changed');
            return;
        }
        this._load(this._track, this._cancellable).catch(error => {
            if (!isCancelled(error))
                console.warn(`Now Playing: ${error.message}`);
        });
    }

    /** `play` moves the cover, `large` decodes it for the panel rather than for the bar. */
    setMode({play, large}) {
        if (this._playing === play && this._large === large)
            return;
        this._playing = play;
        this._large = large;
        this._restart();
    }

    async _load({artist, album, artUrl}, cancellable) {
        const still = this._loadStill(artUrl, cancellable).catch(error => {
            if (isCancelled(error))
                return;
            console.warn(`Now Playing: no cover: ${error.message}`);
            this.hasCover = this.animated;
            this.accent = DEFAULT_ACCENT;
            this.emit('changed');
        });
        if (!artist || !album) {
            await still;
            return;
        }
        await this._delay(LOOKUP_DELAY);
        const path = await this._apple.motionCover(artist, album, cancellable);
        await still;
        if (!path)
            return;
        const small = await this._shrink(path, cancellable);
        const probe = Gio.Subprocess.new(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries',
            'stream=duration,avg_frame_rate', '-of', 'json', path], Gio.SubprocessFlags.STDOUT_PIPE);
        const [json] = await probe.communicate_utf8_async(null, cancellable);
        const stream = JSON.parse(json).streams[0];
        const [frames, seconds] = stream.avg_frame_rate.split('/').map(Number);
        this._motion = {path, small, duration: Number(stream.duration), fps: frames / seconds, time: 0};
        this._restart();
    }

    /** A copy at the bar's size: decoding the full video for a bar-sized cover takes 18% of a core. */
    async _shrink(path, cancellable) {
        const small = path.replace(/\.mp4$/, `-${SMALL.size}.mp4`);
        if (GLib.file_test(small, GLib.FileTest.EXISTS))
            return small;
        const partial = `${small}.part`;
        const {size, maxFps} = SMALL;
        const process = Gio.Subprocess.new(['ffmpeg', '-nostdin', '-loglevel', 'error', '-y', '-threads', '2', '-i', path,
            '-an', '-vf', `fps=${maxFps},${squareOf(size)}`, '-c:v', 'libx264', '-crf', '14', '-pix_fmt', 'yuv420p',
            '-f', 'mp4', partial], Gio.SubprocessFlags.STDERR_SILENCE);
        const cancelId = cancellable.connect(() => process.force_exit());
        try {
            await process.wait_check_async(null);
        } finally {
            cancellable.disconnect(cancelId);
        }
        cancellable.set_error_if_cancelled();
        GLib.rename(partial, small);
        return small;
    }

    async _loadStill(url, cancellable) {
        if (!url)
            throw new Error('the player gives none');
        const bytes = url.startsWith('http')
            ? await this._apple.fetch(url, cancellable)
            : (await Gio.File.new_for_uri(url).load_bytes_async(cancellable))[0];
        let pixbuf = await GdkPixbuf.Pixbuf.new_from_stream_async(Gio.MemoryInputStream.new_from_bytes(bytes), cancellable);
        const side = Math.min(pixbuf.width, pixbuf.height);
        pixbuf = pixbuf.new_subpixbuf((pixbuf.width - side) >> 1, (pixbuf.height - side) >> 1, side, side);
        const size = Math.min(side, STILL_SIZE);
        pixbuf = pixbuf.scale_simple(size, size, GdkPixbuf.InterpType.BILINEAR);
        this._show(pixbuf.read_pixel_bytes().toArray(), size, pixbuf.rowstride,
            pixbuf.has_alpha ? Cogl.PixelFormat.RGBA_8888 : Cogl.PixelFormat.RGB_888);
        this._frameSize = size;
        this.hasCover = true;
        this.accent = accentOf(pixbuf);
        this.emit('changed');
    }

    _show(pixels, size, rowstride, format) {
        const context = global.stage.context.get_backend().get_cogl_context();
        this.content.set_data(context, pixels, format, size, size, rowstride);
    }

    _delay(ms) {
        return new Promise(resolve => {
            this._delayId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, ms, () => {
                this._delayId = 0;
                resolve();
                return GLib.SOURCE_REMOVE;
            });
        });
    }

    _clearDelay() {
        if (this._delayId)
            GLib.source_remove(this._delayId);
        this._delayId = 0;
    }

    _stop() {
        if (this._tickId)
            GLib.source_remove(this._tickId);
        this._tickId = 0;
        this._decoder?.destroy();
        this._decoder = null;
    }

    _restart() {
        this._stop();
        const motion = this._motion;
        // Paused, the panel still needs its own size of the frame the bar stopped on.
        const once = !this._playing && this._large && this._frameSize === SMALL.size;
        if (!motion || !(this._playing || once))
            return;
        const {size, maxFps} = this._large ? LARGE : SMALL;
        const fps = Math.min(maxFps, motion.fps || maxFps);
        const decoder = new Decoder(this._large ? motion.path : motion.small, {size, fps}, motion.time);
        this._decoder = decoder;
        let busy = false;
        const advance = async () => {
            busy = true;
            const frame = await decoder.next();
            if (decoder !== this._decoder)
                return;
            if (!frame)
                throw new Error('ffmpeg ended');
            this._show(frame, size, size * 4, Cogl.PixelFormat.RGBA_8888);
            this._frameSize = size;
            busy = false;
            if (once) {
                this._stop();
                return;
            }
            motion.time = (motion.time + 1 / fps) % motion.duration;
            if (!this.animated || !this.hasCover) {
                this.animated = this.hasCover = true;
                this.emit('changed');
            }
        };
        const fail = error => {
            if (decoder !== this._decoder)
                return;
            console.warn(`Now Playing: the moving cover stopped: ${error.message}`);
            this._motion = null;
            this._stop();
        };
        if (once) {
            advance().catch(fail);
            return;
        }
        // The timer paces ffmpeg through its full pipe, so nothing runs ahead across a suspend.
        this._tickId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, Math.round(1000 / fps), () => {
            if (!busy)
                advance().catch(fail);
            return GLib.SOURCE_CONTINUE;
        });
    }
}
