// @description Adds /gifroulette, which sends a random favorited GIF
// @version 1.1.0
// @author FormalSnake
// @platform desktop
// @permissions discord

// A command only sends what execute returns synchronously (a promise sends
// nothing), so the favorites are kept loaded here and a pick is a lookup.
//
// They come from the API rather than the client's favorite_gifs command: on a
// cold cache that command starts a fetch outside Discord's async runtime, and
// the panic aborts the whole client.
let urls = [];
let running = true;
phoenix.onUnload(() => {
  running = false;
});

const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

function base64(text) {
  const out = [];
  let bits = 0;
  let value = 0;
  for (const ch of text) {
    const n = B64.indexOf(ch);
    if (n < 0) continue;
    value = (value << 6) | n;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      out.push((value >> bits) & 0xff);
    }
  }
  return out;
}

function utf8(bytes) {
  return decodeURIComponent(bytes.map((b) => "%" + b.toString(16).padStart(2, "0")).join(""));
}

// Protobuf fields of `bytes[start, end)` as [number, wire type, value], where a
// length-delimited value is its [start, end) span.
function* fields(bytes, start = 0, end = bytes.length) {
  let at = start;
  const varint = () => {
    let value = 0;
    let scale = 1;
    let byte;
    do {
      byte = bytes[at++];
      value += (byte & 0x7f) * scale;
      scale *= 128;
    } while (byte & 0x80);
    return value;
  };
  while (at < end) {
    const key = varint();
    const wire = key & 7;
    if (wire === 0) yield [key >>> 3, wire, varint()];
    else if (wire === 2) {
      const len = varint();
      yield [key >>> 3, wire, [at, at + len]];
      at += len;
    } else if (wire === 1) at += 8;
    else if (wire === 5) at += 4;
    else return;
  }
}

// FrecencyUserSettings.favorite_gifs (2) is FavoriteGIFs, whose gifs (1) is a
// map keyed (1) by the URL Discord sends for the GIF.
function favorites(bytes) {
  const found = [];
  for (const [n, wire, span] of fields(bytes)) {
    if (n !== 2 || wire !== 2) continue;
    for (const [m, w, entry] of fields(bytes, ...span)) {
      if (m !== 1 || w !== 2) continue;
      for (const [k, kw, key] of fields(bytes, ...entry)) {
        if (k === 1 && kw === 2) found.push(utf8(bytes.slice(...key)));
      }
    }
  }
  return found;
}

async function refresh() {
  while (running) {
    try {
      const res = await phoenix.discord.get("/users/@me/settings-proto/2");
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const found = favorites(base64(res.json().settings));
      if (found.length !== urls.length) phoenix.log.info(`${found.length} favorited GIFs`);
      urls = found;
    } catch (err) {
      // The API refuses plugin requests until the client has made one of its own.
      phoenix.log.debug("favorites:", String(err));
    }
    await phoenix.sleep(urls.length ? 60_000 : 5_000);
  }
}

refresh();

phoenix.commands.register({
  name: "gifroulette",
  description: "Sends a random favorited GIF",
  execute() {
    if (urls.length === 0) {
      phoenix.log.warn("no favorited GIFs loaded yet");
      return;
    }
    return urls[Math.floor(Math.random() * urls.length)];
  },
});
