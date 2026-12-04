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
let sounds = { channel: null, list: [] };

async function snapshot() {
  voice = await command("voice_state");
  const channel = voice?.connected ? voice.channel_id : null;
  if (channel == null) {
    return JSON.stringify({ inCall: false, mute: !!voice?.self_mute, deaf: !!voice?.self_deaf, video: false, sharing: false, sounds: [] });
  }
  // The server's own sounds, then Discord's defaults, as the call's soundboard offers them.
  if (sounds.channel !== channel) {
    const list = await command("usable_soundboard_sounds", { channel_id: channel });
    sounds = { channel, list: list.filter((sound) => sound.available !== false) };
  }
  return JSON.stringify({
    inCall: true,
    mute: !!voice.self_mute,
    deaf: !!voice.self_deaf,
    video: !!voice.self_video,
    sharing: !!voice.streaming,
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
    case "share": {
      if (channel == null) return;
      if (!voice.streaming) return command("start_stream");
      const me = await phoenix.discord.me();
      const key = voice.guild_id ? `guild:${voice.guild_id}:${channel}:${me.id}` : `call:${channel}:${me.id}`;
      return command("stop_stream", { stream_key: key });
    }
    case "sound":
      if (channel == null) return;
      // Discord's own endpoint for it; a default sound names no source guild.
      return phoenix.discord.post(`/channels/${channel}/send-soundboard-sound`, {
        sound_id: msg.id,
        ...(msg.guild && msg.guild !== "0" ? { source_guild_id: msg.guild } : {}),
      });
  }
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
