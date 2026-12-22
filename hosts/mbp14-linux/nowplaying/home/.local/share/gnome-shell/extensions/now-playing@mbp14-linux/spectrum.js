import Gio from 'gi://Gio';
import GLib from 'gi://GLib';

Gio._promisify(Gio.InputStream.prototype, 'read_bytes_async');
Gio._promisify(Gio.Subprocess.prototype, 'communicate_utf8_async');

export const BANDS = 6;

const RATE = 24000;
const WINDOW = 1024;
const LOWEST = 50;
const HIGHEST = 10000;
const RETRY_SECONDS = 1;
// Kopuz says it plays before its stream is open; a player whose stream has another name never matches.
const MAX_MISSES = 2;

// The gain follows the loudest band: up in 0.12 s, down 20 dB over 4 s, so a quiet track still
// fills the bars. The curve on top is FormalShell's (crates/fs-media/src/visualizer/model.rs).
const ATTACK = 0.12;
const RELEASE = 4;
const GAIN_FLOOR = 0.01;
const TARGET = 0.8;
const KNEE = 0.6;
const POWER = 0.7;
const RISE = 0.03;
const FALL = 0.09;

const hann = Float64Array.from({length: WINDOW}, (_, i) => 0.5 - 0.5 * Math.cos(2 * Math.PI * i / (WINDOW - 1)));

function fft(re, im) {
    const n = re.length;
    for (let i = 1, j = 0; i < n; i++) {
        let bit = n >> 1;
        for (; j & bit; bit >>= 1)
            j ^= bit;
        j ^= bit;
        if (i < j)
            [re[i], re[j], im[i], im[j]] = [re[j], re[i], im[j], im[i]];
    }
    for (let size = 2; size <= n; size <<= 1) {
        const half = size >> 1;
        const angle = -2 * Math.PI / size;
        for (let k = 0; k < half; k++) {
            const c = Math.cos(angle * k);
            const s = Math.sin(angle * k);
            for (let i = k; i < n; i += size) {
                const j = i + half;
                const tr = re[j] * c - im[j] * s;
                const ti = re[j] * s + im[j] * c;
                re[j] = re[i] - tr;
                im[j] = im[i] - ti;
                re[i] += tr;
                im[i] += ti;
            }
        }
    }
}

/** The loudest bin of each band, 0..1, tilted 3 dB an octave because music falls off that much. */
export function bandsOf(samples) {
    const re = samples.map((value, i) => value * hann[i]);
    const im = new Float64Array(WINDOW);
    fft(re, im);
    const bands = new Float64Array(BANDS);
    for (let band = 0; band < BANDS; band++) {
        const from = LOWEST * (HIGHEST / LOWEST) ** (band / BANDS);
        const to = LOWEST * (HIGHEST / LOWEST) ** ((band + 1) / BANDS);
        const last = Math.max(Math.round(from * WINDOW / RATE) + 1, Math.round(to * WINDOW / RATE));
        for (let bin = Math.round(from * WINDOW / RATE); bin < last; bin++)
            bands[band] = Math.max(bands[band], Math.hypot(re[bin], im[bin]) * 4 / WINDOW);
        bands[band] *= Math.sqrt(from / LOWEST);
    }
    return bands;
}

function heightOf(level, gain) {
    const height = (level / gain) ** POWER * TARGET;
    return height <= KNEE ? height : KNEE + (1 - KNEE) * (1 - Math.exp(-(height - KNEE) / (1 - KNEE)));
}

/** The PipeWire stream a player's sound comes out of, or null when none carries its name or pid. */
async function streamOf(player, cancellable) {
    const dump = Gio.Subprocess.new(['pw-dump'], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
    const [json] = await dump.communicate_utf8_async(null, cancellable);
    const names = [player.busName.split('.')[3], player.identity].filter(Boolean).map(name => name.toLowerCase());
    const streams = JSON.parse(json)
        .filter(object => object.info?.props?.['media.class'] === 'Stream/Output/Audio')
        .map(object => ({props: object.info.props, running: object.info.state === 'running'}))
        .sort((a, b) => b.running - a.running);
    const match = streams.find(({props}) => props['application.process.id'] === player.pid) ??
        streams.find(({props}) => ['node.name', 'application.name', 'application.process.binary']
            .some(key => names.some(name => String(props[key] ?? '').toLowerCase().includes(name))));
    return match?.props['node.name'] ?? null;
}

/** Listens to one player and keeps `levels`, a 0..1 height for each band from bass to treble. */
export class Spectrum {
    constructor() {
        this.levels = new Float64Array(BANDS);
        this._target = new Float64Array(BANDS);
        this._player = null;
    }

    destroy() {
        this.listen(null);
    }

    /** null stops the capture and lets the bars fall. */
    listen(player) {
        if (player === this._player)
            return;
        this._player = player;
        this._cancellable?.cancel();
        this._process?.force_exit();
        this._process = null;
        if (this._retryId)
            GLib.source_remove(this._retryId);
        this._retryId = 0;
        this._target.fill(0);
        if (player)
            this._run(player);
    }

    /** Carries `levels` toward what is heard, `seconds` after the last call. True while they move. */
    step(seconds) {
        let moving = false;
        for (let i = 0; i < BANDS; i++) {
            const gap = this._target[i] - this.levels[i];
            this.levels[i] += gap * (1 - Math.exp(-seconds / (gap > 0 ? RISE : FALL)));
            moving ||= Math.abs(gap) > 0.002;
        }
        return moving;
    }

    async _run(player, misses = 0) {
        const cancellable = new Gio.Cancellable();
        this._cancellable = cancellable;
        let found = false;
        try {
            const stream = await streamOf(player, cancellable);
            found = !!stream;
            if (stream || misses >= MAX_MISSES)
                await this._capture(stream, cancellable);
        } catch (error) {
            if (!cancellable.is_cancelled())
                console.warn(`Now Playing: ${error.message}`);
        }
        if (cancellable.is_cancelled())
            return;
        // The stream went, as it does when a player reopens its output.
        this._target.fill(0);
        this._retryId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, RETRY_SECONDS, () => {
            this._retryId = 0;
            this._run(player, found ? 0 : misses + 1);
            return GLib.SOURCE_REMOVE;
        });
    }

    /** Reads a stream until it ends, the default sink when it is null. */
    async _capture(stream, cancellable) {
        // Without dont-fallback a lost stream would leave this on the microphone, and as an ordinary
        // input stream it would light the shell's microphone indicator.
        const props = {
            'node.name': 'now-playing-spectrum',
            'media.class': 'Stream/Input/Audio/Internal',
            'node.dont-fallback': true,
            'stream.capture.sink': !stream,
        };
        const process = Gio.Subprocess.new([
            'pw-record', ...stream ? ['--target', stream] : [], '-P', JSON.stringify(props), '--latency', '20ms',
            '--rate', `${RATE}`, '--channels', '1', '--format', 's16', '--raw', '-',
        ], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
        this._process = process;
        const stdout = process.get_stdout_pipe();
        const samples = new Float64Array(WINDOW);
        let gain = 0;
        let odd = null;
        for (;;) {
            const bytes = await stdout.read_bytes_async(4096, GLib.PRIORITY_DEFAULT, cancellable);
            if (bytes.get_size() === 0)
                return;
            let chunk = bytes.toArray();
            if (odd !== null)
                chunk = Uint8Array.of(odd, ...chunk);
            odd = chunk.length % 2 ? chunk[chunk.length - 1] : null;
            const count = Math.min(chunk.length >> 1, WINDOW);
            const view = new DataView(chunk.buffer, chunk.byteOffset + ((chunk.length >> 1) - count) * 2, count * 2);
            samples.copyWithin(0, count);
            for (let i = 0; i < count; i++)
                samples[WINDOW - count + i] = view.getInt16(i * 2, true) / 32768;
            const bands = bandsOf(samples);
            const peak = Math.max(...bands);
            const seconds = count / RATE;
            if (!gain)
                gain = peak;
            else if (peak > gain)
                gain += (peak - gain) * (1 - Math.exp(-seconds / ATTACK));
            else
                gain = Math.max(peak, gain * 10 ** (-seconds / RELEASE));
            gain = Math.max(gain, GAIN_FLOOR);
            bands.forEach((level, i) => {
                this._target[i] = heightOf(level, gain);
            });
        }
    }
}
