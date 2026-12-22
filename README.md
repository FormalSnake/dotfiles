# dotfiles

The [FormalSpec](https://github.com/FormalStudio/formalspec) spec for my machines:

| Host | What it is | OS |
| --- | --- | --- |
| `g815` | Compiler, tester and GPU host, with a T3 Code server of its own | CachyOS |
| `mbp14` | The laptop I sit at (the macbook), my own Mac and Xcode host. Dual boot with `mbp14-linux` | macOS |
| `mbp14-linux` | The same laptop booted into Linux, with GNOME. meshtop shows both as the one host `mbp14`, in the OS it is booted in | Aurora Silicon on Arch Linux ARM |
| `skaibox` | The Ubuntu server in the office, the dev server agents run on. Shared: Kai's server first, with an account each for me and Alejandro (`docs/shared-server.md`) | Ubuntu |
| `studio` | The Mac Studio in the office, for macOS desktop apps and iOS simulators. Shared: Kai's machine, with an account each for me and Alejandro | macOS |
| `fstestvm0`..`3`, `fstestmac` | FormalShell's test rigs: VMs on the g815 and a lima guest on a Mac | openSUSE Tumbleweed |

```sh
fspec plan                    # what an apply would change on this machine
fspec apply --host g815       # converge a host, over ssh when it is not this one
fspec update formalshell      # re-resolve one package into fspec.lock
fspec eval --host mbp14       # the host as the spec declares it, as JSON
```

## Layout

```
spec.star              the host list
secrets.star           who each secret is encrypted to, and what fish exports
members.star           the coworkers on the shared hosts, one entry each
home/                  the home every host shares, at its path under ~
hosts/<host>/
  host.star            the host: system, users, modules
  *.star               its topics (g815: hardware, gaming, windows, rig)
  rootfs/              files for this host only, at their path under /
  home/                files for this host only, at their path under ~
modules/
  home/                home(): home/, the platform layer and the host's own; Claude, apps
  linux/               what every Linux host shares: packages, store, services
    home/              the Linux layer of the home: desktop, systemd units, scripts
    rootfs/            files every Linux host shares, at their path under /
  darwin/              what every Mac shares: sshd, sudo, fonts, secrets, defaults
    home/              the macOS layer of the home
    rootfs/            files every Mac shares, at their path under /
  t3code/              T3 Code servers and the desktop app, and t3-agents for every server
  boot/                the FormalOS boot theme and its assets
  fastfetch/           one config for every host and each host's logo
  storage-gc/          the build-output and worktree pruner every host runs
  tools.star           the tools every host has, each sourced per platform
  my_apps.star         the apps I make (Messages, FormalMusic, Kopuz, meshtop), one version for all
  tailscale.star       serve(): keeps a tailscale serve handler up
  member.star          what every coworker in members.star gets on the skaibox and the studio
  fspec.star           /etc/fspec/host, so a machine knows which host it is
  secrets.star         decrypts secrets.star and writes fish's exports
  sync.star            the wallpaper folder `fspec sync` keeps between the g815 and the mbp14
lib/                   helpers: paths, keys, tree(), systemd and launchd shorthands
patches/               patches for store packages
docs/                  what the nix config had that this one does not
```

Everything is written once and gated (see CLAUDE.md). A home file lands on every host from
`home/`, on one platform from `modules/linux/home/` or `modules/darwin/home/`, or on one host from `hosts/<host>/home/`;
a later layer wins. Where a tool's config differs per platform, the shared file includes a small
`platform` file each layer provides (ghostty, git, tmux, fish's `conf.d/platform.fish`).

The trees are literal mirrors: `modules/linux/rootfs/etc/pam.d/sudo` lands at `/etc/pam.d/sudo`.
To add a config file, put it at its path; nothing in the `.star` files needs to change. Executables
keep their git mode, so `chmod +x` before committing a script.

## Secrets

Secrets are age files in `secrets/`, encrypted to the keys in `secrets.star`, like agenix. Each
host decrypts them into `/run/fspec/secrets` (`/var/run` on a Mac) on apply and again at
boot. Fish exports the ones listed in `secrets.star`'s `ENV`; nothing secret is committed in
plaintext.

```sh
fspec secret list             # every secret and its recipients
fspec secret edit openai      # decrypt into $EDITOR, re-encrypt on save
fspec secret show openai      # print it
fspec secret rekey            # re-encrypt everything after a recipient change
```

The decrypting identity is `~/.config/age/keys.txt`. Its private key is backed up in 1Password
(item "Agenix (NIX KEY)", field `private key`). To restore it on a new host, run this on the mbp14:

```sh
op read "op://Personal/cvynwukplablhw7oc3ouzcma3u/private key" </dev/null \
  | ssh <host> 'umask 077; mkdir -p ~/.config/age; cat > ~/.config/age/keys.txt'
```

To add one: list it in `secrets.star` (under `ENV` to export it), run `fspec secret edit <name>`,
commit the `.age` file and apply.

## A new Mac

There are no fspec releases, so the binary comes from another arm64 Mac (`/usr/local/bin/fspec`)
or `cargo install --git https://github.com/FormalStudio/formalspec --locked fspec`.

1. In macOS setup, create the account `kyandesutter`. Install Homebrew, and sign in to 1Password
   with its SSH agent on.
2. Give the terminal Full Disk Access (`systemsetup` needs it to turn on Remote Login).
3. Restore the age identity to `~/.config/age/keys.txt` (see Secrets).
4. Clone this repo to `~/.config/formalspec`, put `fspec` in `/usr/local/bin`, and run
   `fspec apply --host mbp14` there.

After that the Mac takes applies over ssh: add it to `home/.ssh/config` under the host's name
once Tailscale is signed in.

The first apply can also come from a host that already runs fspec, which is how the mbp14 was set
up from the g815. On the Mac:

1. System Settings > General > Sharing: turn on Remote Login, then in its (i) sheet "Allow full
   disk access for remote users". Without it an ssh session cannot read an external drive or run
   `systemsetup`. File Sharing has a switch of the same name on the row above; that is not it.
2. Put the controller's public key in `~/.ssh/authorized_keys` and give the account passwordless
   sudo in `/etc/sudoers.d/10-fspec` (`Defaults env_keep+=SSH_AUTH_SOCK`, then
   `kyandesutter ALL=(ALL) NOPASSWD: ALL`).
3. Name it: `sudo scutil --set` for `ComputerName`, `LocalHostName` and `HostName`.
4. Install Homebrew, restore the age identity (step 3 above) and put `fspec` in `/usr/local/bin`.

Then `fspec apply --host <name>` from the controller, twice. The first installs Homebrew's
packages and leaves what needs them for the second: the npm packages, the cached builds (`oras`)
and the login shell. `fspec plan` comes back empty after the second.
