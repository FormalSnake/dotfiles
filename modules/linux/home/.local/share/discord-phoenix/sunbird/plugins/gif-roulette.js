// @description Adds /gifroulette, which sends a random favorited GIF
// @version 1.0.0
// @author FormalSnake
// @platform desktop
// @permissions discord

// A command only sends what execute returns synchronously (a promise sends
// nothing), so the favorites are kept loaded here and a pick is a lookup.
let urls = [];
let running = true;
phoenix.onUnload(() => {
  running = false;
});

async function refresh() {
  while (running) {
    try {
      const gifs = await phoenix.discord.command("favorite_gifs");
      urls = gifs.map((gif) => gif.url);
    } catch (err) {
      phoenix.log.warn("favorite_gifs:", String(err));
    }
    // Empty until the user settings have synced after a start.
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
