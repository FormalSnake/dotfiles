# dotfiles

The parts of my machine config that are worth reading: Neovim, tmux, Ghostty, yazi, Hyprland,
the matugen templates that theme all of them from the wallpaper, and a few smaller ones.

| Path | What |
| --- | --- |
| `home/.config/` | What every machine shares: `nvim` (LazyVim), `tmux`, `ghostty`, `yazi`, `bat`, `btop`, `lsd`, `lazydocker`, `fetch` |
| `modules/linux/home/.config/` | The Linux desktop: `hypr`, `matugen`, GTK and Qt theming, `fontconfig`, `lazygit` |
| `modules/darwin/home/.config/` | What differs on a Mac: `ghostty`, `tmux` |
| `spec.star`, `fspec.lock`, `patches/` | The packages my machines build from source |

The machines are declared with [FormalSpec](https://github.com/FormalStudio/formalspec), in a
spec that is not public. This repo is written from it on every change, so the paths are the
spec's: a file under `home/` lands at the same path under `~`, on Linux with the files under
`modules/linux/home/` on top, on a Mac with those under `modules/darwin/home/`. Where a tool
differs per platform, the shared file includes a small `platform` file from that layer.

`spec.star` lists every package those machines build from a git source, on one host per
platform, with the commits pinned in `fspec.lock`. The workflow here builds each one and pushes
it to `ghcr.io/formalsnake/fspec-packages`, which is where the machines pull them from.

Changes made here are overwritten by the next export, so a pull request cannot be merged. Open
an issue instead.
