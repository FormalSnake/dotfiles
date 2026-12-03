# Gaming on g815

The setup lives in `modules/gaming/`. g815 loads it with `gaming()` in `hosts/g815/host.star`.

The g815 login screen offers FormalWM, Hyprland and Steam Gaming Mode. Gaming Mode runs
`gamescope-session-plus steam`; the desktop launcher uses
`session-switch gamescope-session-steam`. Plasma and the Waylandcraft session are removed.
The greeter uses Sway with `--unsupported-gpu` so it can start on NVIDIA.
KDE desktop apps and the Steamed theme are excluded on g815. EasyEffects keeps
the KDE Frameworks libraries it requires.

## Frame pacing

- FormalPacer (`/opt/fspec/current/bin/formalpacer`, the `formalpacer` package in
  `modules/gaming/gaming.star`) caps every game. Nothing else caps: a DXVK, VKD3D or MangoHud cap
  under it fights its plan.
- Anti-cheat games (Fortnite) keep FormalPacer's layer out, so FormalPacer caps them through
  MangoHud's limiter, in `~/.config/MangoHud/wine-<exe>.conf`, from the display alone. The Epic
  launcher starts its games with `MANGOHUD=1`; a Steam one needs `mangohud %command%`.
- `/etc/dxvk.conf` queues one frame instead of three, which cuts input latency.
- `VKD3D_CONFIG=descriptor_heap` puts DX12 games on VKD3D-Proton's descriptor heap path, which
  cuts the GPU-bound loss against Windows on NVIDIA. A game that crashes or goes black with it
  takes `VKD3D_CONFIG= %command%` as its launch option.
- `SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS=0` keeps native SDL games (GMod) fullscreen when another
  window takes focus; without it SDL drops fullscreen and the game stays tiled at the wrong size.
- `PROTON_ENABLE_NVAPI=1` turns on DLSS and Reflex. If a game offers Reflex, use it and turn
  off the in-game frame cap.

| Key | What it does |
| --- | --- |
| `Shift_R+F12` | Hide or show the MangoHud strip (on by default) |
| `Alt+Z` | GPU Screen Recorder overlay, replay buffer and clips |

## Steam launch options

Steam has no global launch options, so set them for each game (Properties, Launch options):

```
gamemoderun mangohud %command%
```

Add these only when a game needs them:

- `dlss-latest %command%`: swaps the game's DLSS for the driver's newest with the latest preset
  (`/usr/local/bin/dlss-latest`). Not together with Smooth Motion.
- `NVPRESENT_ENABLE_SMOOTH_MOTION=1`: the driver's frame generation for a Vulkan game without DLSS FG.
- `gamescope -W 2560 -H 1600 -r 138 -f --force-grab-cursor -- %command%`: for a forced
  resolution, FSR (`-F fsr`), or a cursor that escapes to the other monitor.
- `SDL_VIDEODRIVER=wayland`: for native SDL games that start in XWayland.
- `PROTON_LOG=1`: writes `~/steam-<appid>.log` when a game will not start.

Force a Proton version: Properties, Compatibility, then pick `GE-Proton11-7` or Valve's Proton.
Before buying, check the game's report and anti-cheat status on https://www.protondb.com.

## Commands

| Command | What it shows or does |
| --- | --- |
| `gamemoded -s` | Whether GameMode is active right now |
| `nvidia-smi` | GPU load, clocks, VRAM, and which processes run on the dGPU |
| `cat /sys/devices/platform/asus-nb-wmi/gpu_mux_mode` | `0` means the panel runs on the dGPU |
| `protontricks <appid> <verb>` | Winetricks inside a game's prefix (`protontricks -l` lists ids) |
| `protontricks -c 'wine winecfg' <appid>` | Wine settings for one game |
| `fspec update proton-ge` | After bumping `PROTON_GE` in `modules/gaming/gaming.star` |
| `sysctl vm.max_map_count fs.inotify.max_user_watches` | The kernel limits games depend on |

## Already tuned

These are set in `modules/linux/rootfs/etc/sysctl.d/90-kyan.conf`:

- `vm.max_map_count = 1048576`
- `inotify.max_user_watches = 524288`
- `inotify.max_user_instances = 524288`

`vm.swappiness = 100` is deliberate: swap is zram first, and zram wants a high value. The usual
advice to lower swappiness assumes swap on disk.

The ntsync module is loaded and the logged-in user can open `/dev/ntsync`, which is what Proton
needs to use it.

Proton prefixes for every library (including the Windows partition) share one directory,
`~/.local/share/Steam/steamapps/compatdata`, through `hosts/g815/rootfs/etc/tmpfiles.d`.

## What the session does for a game

FormalWM and FormalShell (FormalShell `docs/superpowers/specs/2026-12-02-gaming.md`):

- A fullscreen game is paced for latency, not throughput, and VRR follows it (`vrr` in `host.json`).
- Notifications that are not critical go to the centre without a toast while a game has the
  screen (`notifications.quietInGames`), and the screen stays awake, with a controller too.
- Steam, Heroic and Epic games are rows in the launcher and a `Games` mode.
- Steam's and Epic's toasts rest in the corner without the keyboard.
- A game that sets a smaller display mode is scaled up to the output.
- `Super+Escape` gives a window that asked for every key its chords back and forth.

Direct scanout is on in `host.json` (`directScanout`): a fullscreen game's frames go to the
screen without the compositor copying them, and it can tear. If a game flashes black, turn it
off for the session (the next apply turns it back on) and say which game:

```
sed -i 's/"directScanout": true/"directScanout": false/' ~/.config/formalwm/host.json && printf 'reload\n' | socat - UNIX-CONNECT:"$SHOJIWM_SOCKET"
```

The compositor's own VRAM stays low through
`/etc/nvidia/nvidia-application-profiles-rc.d/50-compositor-free-buffer-pool.json`.
