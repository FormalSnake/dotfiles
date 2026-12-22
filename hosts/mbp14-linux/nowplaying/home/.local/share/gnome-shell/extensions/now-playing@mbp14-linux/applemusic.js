// Apple Music's animated cover for an album, over the web player's undocumented API. The chain is
// FormalShell's (crates/fs-media/src/applemusic.rs), which ported it from DankMaterialShell PR #2918 (MIT).
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Soup from 'gi://Soup?version=3.0';

Gio._promisify(Soup.Session.prototype, 'send_and_read_async', 'send_and_read_finish');
Gio._promisify(Gio.File.prototype, 'replace_contents_bytes_async', 'replace_contents_finish');
Gio._promisify(Gio.File.prototype, 'enumerate_children_async');
Gio._promisify(Gio.FileEnumerator.prototype, 'next_files_async');

const MAX_AGE_SECONDS = 30 * 24 * 60 * 60;
const MAX_WIDTH = 768;
const SITE = 'https://music.apple.com';

export function cacheKey(artist, album) {
    return GLib.compute_checksum_for_string(GLib.ChecksumType.SHA1, `${artist}\n${album}`.toLowerCase(), -1);
}

/** Folds case and punctuation, and drops the "- Single" and "(Deluxe)" endings the stores disagree on. */
export function normalizeName(name) {
    let text = name.trim();
    for (let before = null; before !== text;) {
        before = text;
        text = text.replace(/\s*[([][^()[\]]*[)\]]\s*$/, '').replace(/\s*-\s*(?:single|ep)\s*$/i, '').trim();
    }
    return text.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ' ').trim() || name;
}

/** The highest-bandwidth H.264 rendition up to MAX_WIDTH. */
export function pickVariant(master) {
    const lines = master.split('\n').map(line => line.trim());
    let best = null;
    let bestBandwidth = -1;
    lines.forEach((line, i) => {
        if (!line.startsWith('#EXT-X-STREAM-INF:') || !line.includes('avc1'))
            return;
        const width = Number(line.match(/RESOLUTION=(\d+)x/)?.[1] ?? Infinity);
        const bandwidth = Number(line.match(/AVERAGE-BANDWIDTH=(\d+)/)?.[1] ?? 0);
        const uri = lines.slice(i + 1).find(next => next && !next.startsWith('#'));
        if (width <= MAX_WIDTH && bandwidth > bestBandwidth && uri) {
            best = uri;
            bestBandwidth = bandwidth;
        }
    });
    return best;
}

const resolve = (uri, base) => GLib.Uri.resolve_relative(base, uri, GLib.UriFlags.NONE);

export class AppleMusic {
    constructor() {
        this._session = new Soup.Session({timeout: 20, user_agent: 'Mozilla/5.0'});
        this._dir = Gio.File.new_build_filenamev([GLib.get_user_cache_dir(), 'now-playing', 'motion']);
        this._misses = new Set();
        this._token = null;
        this._prune().catch(logError);
    }

    destroy() {
        this._session.abort();
    }

    async fetch(url, cancellable, headers = {}) {
        const message = Soup.Message.new('GET', url);
        if (!message)
            throw new Error(`Not a URL: ${url}`);
        for (const [name, value] of Object.entries(headers))
            message.request_headers.append(name, value);
        const bytes = await this._session.send_and_read_async(message, GLib.PRIORITY_DEFAULT, cancellable);
        if (message.status_code !== Soup.Status.OK)
            throw Object.assign(new Error(`${message.status_code} from ${message.uri.get_host()}`), {status: message.status_code});
        return bytes;
    }

    async _text(url, cancellable, headers) {
        return new TextDecoder().decode((await this.fetch(url, cancellable, headers)).toArray());
    }

    async _json(url, cancellable, headers) {
        return JSON.parse(await this._text(url, cancellable, headers));
    }

    /** The path of the album's looping mp4, or null when Apple has none. Throws when a lookup fails. */
    async motionCover(artist, album, cancellable) {
        const key = cacheKey(artist, album);
        const file = this._dir.get_child(`${key}.mp4`);
        if (file.query_exists(null))
            return file.get_path();
        if (this._misses.has(key))
            return null;
        const url = await this._find(artist, album, cancellable);
        if (!url) {
            this._misses.add(key);
            return null;
        }
        const bytes = await this.fetch(url, cancellable);
        GLib.mkdir_with_parents(this._dir.get_path(), 0o755);
        await file.replace_contents_bytes_async(bytes, null, false, Gio.FileCreateFlags.NONE, cancellable);
        return file.get_path();
    }

    async _find(artist, album, cancellable) {
        const collection = await this._album(artist, album, cancellable);
        if (!collection)
            return null;
        const video = await this._editorialVideo(collection, cancellable);
        if (!video)
            return null;
        const variant = pickVariant(await this._text(video, cancellable));
        if (!variant)
            return null;
        // The rendition is byte ranges of one progressive mp4, which its map tag names.
        const playlist = resolve(variant, video);
        const map = (await this._text(playlist, cancellable)).match(/#EXT-X-MAP:URI="([^"]+)"/)?.[1];
        return map ? resolve(map, playlist) : null;
    }

    async _album(artist, album, cancellable) {
        const artistName = normalizeName(artist);
        const albumName = normalizeName(album);
        const search = 'https://itunes.apple.com/search?media=music&entity=musicArtist&limit=5&term=';
        const artists = (await this._json(search + encodeURIComponent(artist), cancellable)).results ?? [];
        const id = artists.find(result => normalizeName(result.artistName ?? '') === artistName)?.artistId;
        if (!id)
            return null;
        const lookup = `https://itunes.apple.com/lookup?id=${id}&entity=album&limit=200`;
        const albums = ((await this._json(lookup, cancellable)).results ?? [])
            .filter(result => result.wrapperType === 'collection');
        const match = albums.find(result => result.collectionName === album) ??
            albums.find(result => normalizeName(result.collectionName ?? '') === albumName);
        return match?.collectionId ?? null;
    }

    async _editorialVideo(collection, cancellable) {
        this._token ??= await this._webToken(collection, cancellable);
        const url = `https://amp-api.music.apple.com/v1/catalog/us/albums/${collection}?extend=editorialVideo`;
        try {
            const reply = await this._json(url, cancellable, {Authorization: `Bearer ${this._token}`, Origin: SITE});
            const video = reply.data?.[0]?.attributes?.editorialVideo;
            return video?.motionDetailSquare?.video ?? video?.motionSquareVideo1x1?.video ?? null;
        } catch (error) {
            if (error.status === 401)
                this._token = null;
            throw error;
        }
    }

    // The web player's anonymous token sits in the script every album page loads.
    async _webToken(collection, cancellable) {
        const page = await this._text(`${SITE}/us/album/${collection}`, cancellable);
        const script = page.match(/\/assets\/index~[A-Za-z0-9]+\.js/)?.[0];
        const token = script && (await this._text(SITE + script, cancellable)).match(/"(eyJ[A-Za-z0-9._-]+)"/)?.[1];
        if (!token)
            throw new Error('No Apple Music web token found');
        return token;
    }

    async _prune() {
        if (!this._dir.query_exists(null))
            return;
        const oldest = GLib.get_real_time() / 1e6 - MAX_AGE_SECONDS;
        const files = await this._dir.enumerate_children_async('standard::name,time::modified',
            Gio.FileQueryInfoFlags.NONE, GLib.PRIORITY_LOW, null);
        for (const info of await files.next_files_async(1000, GLib.PRIORITY_LOW, null)) {
            if (info.get_modification_date_time().to_unix() < oldest)
                files.get_child(info).delete_async(GLib.PRIORITY_LOW, null, null);
        }
        files.close_async(GLib.PRIORITY_LOW, null, null);
    }
}
