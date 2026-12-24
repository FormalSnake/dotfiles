# Gaming on g815

The setup lives in `modules/gaming/`. g815 loads it with `gaming()` in `hosts/g815/host.star`.

g815 runs CachyOS from its x86-64-v3 repos, and every boot is an Easy Anti-Cheat boot (see
[CachyOS and EAC](#cachyos-and-eac)).

The g815 login screen offers FormalWM, Hyprland and Steam Gaming Mode. Gaming Mode runs
`start-gamescope-session` from `gamescope-session-cachyos`; the desktop launcher uses
`session-switch gamescope-session-steam`. Plasma and the Waylandcraft session are removed.
The greeter uses Sway with `--unsupported-gpu` so it can start on NVIDIA.
KDE desktop apps and the Steamed theme are excluded on g815. EasyEffects keeps
the KDE Frameworks libraries it requires.

## Frame pacing

- FormalPacer (`/opt/fspec/current/bin/formalpacer`, the `formalpacer` package in
  `modules/gaming/gaming.star`) caps every game. Nothing else caps: a DXVK, VKD3D or MangoHud cap
  under it fights its plan.
- Anti-cheat games (Fortnite) keep FormalPacer's layer out, so FormalPacer caps them through
  MangoHud's limiter in `~/.config/MangoHud/wine-<exe>.conf`, measuring them from MangoHud's
  frame log. The Epic launcher starts its games with `MANGOHUD=1`; a Steam one needs
  `mangohud %command%`.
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
mangohud %command%
```

GameMode needs no launch option: `gamemode-games.path` holds it on while any game FormalPacer's
layer is in runs, Epic's included.

Add these only when a game needs them:

- `dlss-latest %command%`: swaps the game's DLSS for the driver's newest with the latest preset
  (`/usr/local/bin/dlss-latest`). Not together with Smooth Motion.
- `NVPRESENT_ENABLE_SMOOTH_MOTION=1`: the driver's frame generation for a Vulkan game without DLSS FG.
- `gamescope -W 2560 -H 1600 -r 138 -f --force-grab-cursor -- %command%`: for a forced
  resolution, FSR (`-F fsr`), or a cursor that escapes to the other monitor.
- `SDL_VIDEODRIVER=wayland`: for native SDL games that start in XWayland.
- `PROTON_LOG=1`: writes `~/steam-<appid>.log` when a game will not start.

Force a Proton version: Properties, Compatibility, then pick `GE-Proton11-7`, `proton-cachyos-slr`
(CachyOS's build, which uses NTSYNC) or Valve's Proton. Outside Steam, `umu-run` starts a game in
the same runtime.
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

The ntsync module is loaded (`modules/linux/rootfs-cachyos/etc/modules-load.d/ntsync.conf`) and
the logged-in user can open `/dev/ntsync`, which is what Proton needs to use it.
`kernel.split_lock_mitigate = 0` (in `91-g815.conf`) and `split_lock_detect=off` keep split locks
from stalling a game.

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

The GPU's 8 GB is shared by the game, the compositor, the browsers and Electron apps and any
editor. When it runs out, Chromium surfaces go black and flicker.
`/etc/nvidia/nvidia-application-profiles-rc.d/50-no-free-buffer-pool.json` stops the compositor
and Chromium GPU processes keeping freed video memory pooled (a new Chromium app goes in its
rules by process name). Games are not capped: they get the whole GPU.

## CachyOS and EAC

The boot chain has no shim. The firmware's db holds sbctl's own key, Microsoft's (for Windows)
and the CachyOS EAC CA. The CA signs `systemd-boot-cachyos-signed`, which `formalos-boot` copies
to `/boot/efi/EFI/cachyos-eac/` unchanged, and `linux-cachyos-eac`, the Linux entry to pick.
That kernel forces lockdown and signed modules, so NVIDIA comes from
`linux-cachyos-eac-nvidia-open` with the `nvidia-utils` it was built against; DKMS modules do not
load. The kernel arguments are `eac-setup`'s EAC set plus the g815's own.

The menu boots Windows after four seconds (`preferred auto-windows`). A reboot from Linux back
into Linux needs `systemctl reboot --boot-loader-entry=<id>`, with an id from `bootctl list`.

`linux-cachyos` with `linux-cachyos-nvidia-open` is the fallback in the boot menu should an EAC
kernel update not boot. `90-fspec-sign-kernels.hook` signs it with sbctl's db key in
`/usr/lib/modules` before the ESP sync copies it; it never touches an `-eac` kernel, which EAC
refuses with a second signature. Windows stays bootable from the menu and the firmware's boot
list, since the db keeps Microsoft's keys.

Enrolling the keys is a one-time step at the machine:

1. In the firmware, put Secure Boot into Setup Mode (clear the keys, leave Secure Boot off).
2. Boot CachyOS and run `formalos-enroll-keys`.
3. Turn Secure Boot back on. Windows asks for its BitLocker recovery key once.

`sudo eac-status`, from `cachyos-settings`, checks the chain from inside the EAC boot.

CachyOS's defaults apply, with these exceptions:

- `cachyos-settings` is installed (sysctls, zram over all of RAM, THP, audio and PCI latency
  rules, ntsync, NVIDIA options) with three of its files masked in `/etc`: the watchdog
  blacklist would stop the g815's `RuntimeWatchdogSec`, the writeback caps would slow the USB
  SSD the builds overflow to, and the NVIDIA runtime PM rule fights the MUX.
- `ufw`, `snap-pac`, `chwd`, `cachy-update`, `cachyos-hello`, `nvidia-open-dkms` and
  `linux-cachyos-lts` are removed if an install brought them. `cachyos-iw-set-regdomain.path`
  is masked: the `cfg80211` kernel argument does its job.
- Out of memory, `systemd-oomd` (with `cachyos-settings`' per-slice limits) kills the app whose
  memory pressure stays high, not earlyoom's single largest process.
- The CPU idle governor is `teo` (`/etc/tmpfiles.d/90-idle-governor.conf`). To undo it until the next boot:
  `echo menu | sudo tee /sys/devices/system/cpu/cpuidle/current_governor`; for good, remove the file.
- sched_ext runs through `scx_loader` with `scx_lavd` (`/etc/scx_loader/config.toml`);
  `scxctl get` shows it.
- ananicy-cpp and its rules come from CachyOS's packages. The Steam client keeps its default
  priority through `/etc/ananicy.d/zz-kyan/steam.rules`.
