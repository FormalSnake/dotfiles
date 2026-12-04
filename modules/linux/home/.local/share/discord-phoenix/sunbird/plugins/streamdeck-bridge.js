// @description Drives voice controls and the soundboard from the streamdeck-keys service
// @version 1.0.0
// @author FormalSnake
// @platform linux
// @permissions discord http

// streamdeck-keys (~/.local/bin/streamdeck-keys) serves this. Plugins get no
// sockets, so this long-polls: every POST carries the current state, and the
// reply is the key presses queued since, held up to 10 s while there are none.
// Sunbird's fetch gives up on a reply that stays silent for 15 s.
const ENDPOINT = "http://127.0.0.1:47823/discord";

let running = true;
phoenix.onUnload(() => {
  running = false;
});

const command = (name, args = {}) => phoenix.discord.command(name, args);

let voice = null;
let me = null;
let streamers = [];

async function get(path) {
  const res = await phoenix.discord.get(path);
  if (!res.ok) throw new Error(`${path}: HTTP ${res.status}`);
  return res.json();
}

// The server's own sounds, then Discord's defaults, as the call's soundboard
// offers them without Nitro. Over the API rather than the client's
// usable_soundboard_sounds, which aborts the whole client when the channel
// isn't in its store yet, as right after a start rejoins a call.
async function soundboard(guild) {
  const own = guild ? (await get(`/guilds/${guild}/soundboard-sounds`)).items : [];
  const defaults = await get("/soundboard-default-sounds");
  return [...own, ...defaults].filter((sound) => sound.available !== false);
}
let sounds = { channel: null, list: [] };

async function snapshot() {
  voice = await command("voice_state");
  const channel = voice?.connected ? voice.channel_id : null;
  if (channel == null) {
    streamers = [];
    return JSON.stringify({ inCall: false, mute: !!voice?.self_mute, deaf: !!voice?.self_deaf, video: false, sharing: false, streams: 0, sounds: [] });
  }
  me ??= (await phoenix.discord.me())?.id ?? null;
  const people = await command("voice_participants", { channel_id: channel });
  streamers = people.filter((p) => p.streaming && p.user_id !== me).map((p) => p.user_id);
  if (sounds.channel !== channel) {
    sounds = { channel, list: await soundboard(voice.guild_id) };
  }
  return JSON.stringify({
    inCall: true,
    mute: !!voice.self_mute,
    deaf: !!voice.self_deaf,
    video: !!voice.self_video,
    sharing: !!voice.streaming,
    streams: streamers.length,
    sounds: sounds.list.map((sound) => ({
      id: sound.sound_id,
      guild: sound.guild_id ?? "0",
      name: sound.name,
      emoji: sound.emoji_name,
      emojiId: sound.emoji_id,
    })),
  });
}

async function run(msg) {
  const channel = voice?.connected ? voice.channel_id : null;
  switch (msg.cmd) {
    case "mute":
      return command("toggle_self_mute");
    case "deaf":
      return command("toggle_self_deaf");
    case "camera":
      if (channel != null) return command(voice.self_video ? "stop_camera" : "start_camera");
      return;
    case "share":
      if (channel == null) return;
      // The shojiwm portal picks the output for Sunbird itself (screencast.toml), so no dialog opens.
      if (!voice.streaming) return command("start_stream");
      return command("stop_stream", { stream_key: streamKey(me) });
    case "watch":
      for (const user of streamers) await command("watch_stream", { stream_key: streamKey(user) });
      return;
    case "sound":
      if (channel == null) return;
      // Discord's own endpoint for it; a default sound names no source guild.
      return phoenix.discord.post(`/channels/${channel}/send-soundboard-sound`, {
        sound_id: msg.id,
        ...(msg.guild && msg.guild !== "0" ? { source_guild_id: msg.guild } : {}),
      });
  }
}

function streamKey(user) {
  const channel = voice.channel_id;
  return voice.guild_id ? `guild:${voice.guild_id}:${channel}:${user}` : `call:${channel}:${user}`;
}

let sent = "";

async function exchange(state, wait) {
  sent = state;
  const res = await phoenix.fetch(wait ? `${ENDPOINT}?wait=1` : ENDPOINT, { method: "POST", body: state });
  for (const msg of res.ok ? res.json() : []) {
    try {
      await run(msg);
    } catch (err) {
      phoenix.log.error(msg.cmd, String(err));
    }
  }
}

async function poll() {
  while (running) {
    try {
      await exchange(await snapshot(), true);
    } catch {
      // streamdeck-keys isn't running.
      await phoenix.sleep(5_000);
    }
  }
}

// A held poll can't carry a change, so this pushes one as it happens.
async function watch() {
  while (running) {
    await phoenix.sleep(300);
    try {
      const state = await snapshot();
      if (state !== sent) await exchange(state, false);
    } catch {}
  }
}

poll();
watch();
