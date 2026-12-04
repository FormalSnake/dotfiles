// @description Applies the wallpaper palette matugen renders into the themes folder
// @version 1.0.0
// @author FormalSnake
// @platform desktop

// matugen writes this file (templates.sunbird in ~/.config/matugen/config.toml),
// and Sunbird re-reads the applied theme whenever it changes on disk.
const FILE = "matugen.theme.css";

let running = true;
phoenix.onUnload(() => {
  running = false;
});

async function apply() {
  const themes = phoenix.themes;
  if (!themes?.supported()) {
    phoenix.log.warn("this Discord build can't be themed");
    return;
  }
  // Before matugen's first render the file isn't there yet.
  while (running && !themes.list().some((theme) => theme.id === FILE)) {
    await phoenix.sleep(30_000);
  }
  if (running) themes.apply(FILE);
}

apply();
