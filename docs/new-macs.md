# Setting up the Mac Studio and the mbp14

Written 2026-12-04, the day the old macbook (M1 Pro, the dev server until now) is wiped. Its
server role moves to a Mac Studio that several people share. Kyan's own machine becomes `mbp14`,
a base M4 MacBook Pro. Until the Studio is set up, the g815 runs the only T3 Code server.

Read this first, then the three documents it points to:

| Document | Covers |
| --- | --- |
| `README.md`, "A new Mac" and "Secrets" | First apply on a fresh Mac, restoring the age identity |
| `docs/shared-server.md` | How one Mac is split between people, what fspec and meshtop do, what the tests found |
| `RESTORE.md` in the backup | What the backup holds and what it leaves out |

## The backup

`/Volumes/Kyan Drive/macbook-backup-2026-12-01/` on the external SSD. The folder is named for the
day it was first taken; `backup.log` has the date of the last run. `backup.sh` is incremental and
ends with `BACKUP OK`.

- `home/` mirrors `~` of the old macbook: every checkout and worktree with its `.git`, config,
  keys, agent sessions and memory (`.claude`, `.claude-pulse`, `.codex`), T3 Code threads.
- `services/` holds the CouchDB data directory.
- `inventory/` lists what was installed (Brewfile, apps, launchd jobs, `git-state.tsv`).
- `bootstrap/fspec` is the arm64 engine binary for the first apply.

The lima guests, Docker volumes, simulators and build output are not in it. Messages history
comes back through Messages in iCloud, turned on for the old macbook on 2026-12-04.

## State of the spec

- `mbp14` is applied (2026-12-05, from the g815 over ssh) and its plan is empty.
- `macbook` is gone from the spec (2026-12-05), and so is `e1504g`. The old server's last
  definition is the starting point for the Studio: `git show 4508626e:hosts/macbook/host.star`
  (and `services.star`, `packages.star`, `defaults.star` beside it, and `modules/reaper/`).
  meshtop's host list (`~/Developer/ecosystem/agent-config/hosts.toml`) already has neither.
- The Mac Studio is `studio` (`hosts/studio/`), applied on 2026-12-05 from the g815 with an empty
  plan. It was not a fresh Mac: it is Kai's, who keeps working in `kdesutter`, so it differs from
  the plan below. Homebrew is a second one in `/opt/fspec-brew` (`brew_prefix`), sudo is
  passwordless for the fspec binary only, sshd and the Mac's name are his, and it has no
  tailscale (`ssh studio` goes over the office LAN or through the g815). Accounts: `kyandesutter`,
  the hidden `brew`, and `alejandro`. `hosts/studio/bootstrap.sh` is the one root step that came
  before the first apply.
- Running there: T3 Code (3773, Alejandro's on 3774 once he logs in), the `t3.formalsnake.dev`
  and `mesh.formalsnake.dev` tunnel, meshtop web, `t3-pick-claude`, `poke-me`.
- Still to do there: steps 4 (the backup, which needs the SSD plugged in), the CouchDB and
  Obsidian part of 5, and 7. Alejandro needs a password (`sudo passwd alejandro`), his ssh key in
  `hosts/studio/host.star`, and Screen Sharing access for both new accounts
  (`docs/shared-server.md`, "What the tests turned up").
- The multi-user engine features (`users`, per-user `modules`, `brew_user`) were tested on the
  old macbook with throwaway accounts on 2026-12-01. No real second person has used them.

## mbp14, the client

1. Follow "A new Mac" in the README with `bootstrap/fspec` and `home/.config/age/keys.txt` from
   the backup. The account is `kyandesutter`, uid 501.
2. `fspec apply --host mbp14`, then sign in to Tailscale, 1Password, Xcode and Helium by hand.
   Keychains do not restore by copying.
3. Copy back only what a client needs: `home/.ssh`, `home/.config/gh`, `home/.claude.json`,
   `home/.claude/secrets`, and the checkouts Kyan works in on the road. The rest of
   `home/Developer` belongs on the g815 or the Studio.
4. Add the host to `home/.ssh/config` and to meshtop's host list so applies and status work over
   ssh.
5. Clone this repo to `~/.config/formalspec` on it. The `wallpaper-sync` agent reads the spec
   there to keep `~/Pictures/Wallpapers` level with the g815, and fails every round
   without it.
6. Rust is not in the spec for a Mac: `rustup` from sh.rustup.rs, for the checkouts in
   `~/Developer/ecosystem`.
7. Xcode comes from the App Store, which the spec does not drive: `mas get 497799835` in the
   desktop session (over ssh, behind `sudo launchctl asuser 501 sudo -u kyandesutter`), Touch ID
   at the Mac, then `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`,
   `sudo xcodebuild -license accept`, `sudo xcodebuild -runFirstLaunch` and
   `xcodebuild -downloadPlatform iOS`.
8. agent-desktop over ssh runs under `/usr/libexec/sshd-keygen-wrapper`: add it to Accessibility
   and to Screen & System Audio Recording in Privacy & Security. Screenshots need the same
   `launchctl asuser` wrapper as `mas`.
9. Discord is Sunbird (`modules/home/sunbird.star`). The apply installs Discord Phoenix and runs
   Sunbird's installer once; open Sunbird, not Discord Phoenix, and sign in.
8. Run `ssh -T git@github.com` once to accept GitHub's host key, then `meshtop skills update`.
   Until the key is known the registry in `~/Developer/ecosystem/agent-config` cannot pull over
   a non-interactive ssh, and `~/.claude/skills` and the memory view stay empty. Push any
   commits the restored checkout is ahead by: they exist nowhere else.

## The Mac Studio, the shared server

Order matters: the host in the spec first, then accounts, then data, then services.

1. Write the host from the old `hosts/macbook/` (see "State of the spec"), in the shape `docs/shared-server.md` gives under "What
   the spec says": `brew_user = "brew"`, one `user()` per person, Kyan `admin = True`. Move what
   the host's own modules put under `~` (`home()`, `tools`, the linked files) into a `kyan` module
   and a shared `dev` module before adding a second person.
2. Drop what was specific to the old hardware: the `DRIVE` links to the external SSD and the
   cargo `build-dir` on it, `lid-awake`, and the uid (the old macbook had 502). Check `DNS`
   against the network the Studio sits on.
3. Bootstrap as in "A new Mac", apply, then work through "What the tests turned up" in
   `docs/shared-server.md`. Every item there is a step that is still manual.
4. Restore Kyan's home from the backup: `home/Developer`, `home/.t3`, `home/.claude`,
   `home/.claude-pulse`, `home/.codex`, `home/.config`, `home/.cloudflared`, `home/Notes`,
   `home/Obsidian`. Reinstall dependencies per repo; `inventory/git-state.tsv` says which repos
   had dirty or unpushed work at backup time.
5. Services, from the old `hosts/macbook/services.star`:
   - CouchDB (Obsidian LiveSync): stop it, copy `services/couchdb` to `/opt/homebrew/var/couchdb`,
     give the directory back to the account that runs it after the `chown -R brew`.
   - Local dev Postgres databases are not in the backup: recreate them with each project's
     `docker compose up` and its migrations or seed.
   - `cloudflared-t3` reads `~/.cloudflared/t3.yml` and its credentials file, both in the backup.
     The `cloudflared-t3`, `livesync-passphrase` and `poke-api-key` secrets left `secrets/` with
     the host; restore them from `4508626e` and list them in `secrets.star` again.
   - `meshtop-web` and the tailscale serve ports carry the old machine's tailnet name
     (`macbook-pro-2`). Change them to the Studio's.
   - T3 Code: one server per account, each on its own port and tailscale serve port.
6. Give the Studio its role in the agents' instructions (`ROLES` in `modules/home/claude.star`,
   `home/.claude/CLAUDE.md`), in meshtop and in the `host-ops` skill once it has its name.
7. Rebuild what the backup left out: Xcode and simulator runtimes, the Android SDK, the
   `fstestmac` lima guest (declared in `hosts/fstestmac`). `atoll-arm64` was not declared and is
   gone.

## Done when

- `fspec plan` is empty on both Macs.
- `meshtop hosts status` shows both, and `meshtop who` on the Studio lists every account.
- A T3 Code thread started from the mbp14 runs on the Studio, and an old thread from the backup
  opens there.
- Obsidian LiveSync syncs a note.
