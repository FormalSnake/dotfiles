# Shared dev servers

Two machines are shared. The skaibox (Ubuntu, `hosts/skaibox`) is the dev server: everyone
develops and runs their agents there, each in an account of their own. The studio
(`hosts/studio`) is for macOS desktop apps, iOS simulators and the owner's builds that do not
need Linux. The notes on macOS further down were written for the old macbook and hold for the
studio.

## The skaibox

It was Kai's server before it was shared, and his agents, containers and Caddy run on it. The
spec only adds to it:

- `system = ubuntu(packages = ["oras"])`: apt gets one package nobody else has. Everything else
  the spec installs is a store package in `/opt/fspec`. A name added to `packages` and dropped
  later is removed from apt, under whoever came to rely on it, so nothing else goes there.
- Owners (`kyandesutter`, `kdesutter`) are in the `sudo` group. Applies run through
  `/etc/sudoers.d/10-fspec`, which lets `kyandesutter` run fspec as root without a password and
  nothing else. `hosts/skaibox/bootstrap.sh` put it there once.
- The host's own home files belong to `kyandesutter`, the first user. Everyone else gets what
  their `modules` return, and only when they run `fspec apply --scope user` themselves.
- CanaryCode servers: 3773 is Kai's, 3775 Kyan's, and each member's is the `port` in
  `members.star`. Kyan's threads all run here. His studio server stays up on loopback as this
  server's device host, and `t3.formalsnake.dev` (Poke) reaches 3775 through the studio's tunnel.
- Docker: Kai's root daemon (`docker.service`, `/var/run/docker.sock`, group `docker`) is his.
  Every account the spec manages runs a rootless daemon of its own instead
  (`modules/linux/docker.star`): user unit `fspec-docker`, data in `~/.local/share/docker`, and
  `DOCKER_HOST` pointing at `$XDG_RUNTIME_DIR/docker.sock` in the login profile and the user
  manager, so the CanaryCode server's agents use it too. The spec adds the setuid
  `newuidmap`/`newgidmap` and `slirp4netns` to the store; `dockerd-rootless.sh` and rootlesskit
  are Kai's apt Docker's. A non-login `ssh skaibox <command>` reads no profile, so a command run
  that way that needs Docker sets `DOCKER_HOST` itself, which works from bash and fish alike:
  `ssh skaibox 'env DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock docker ps'`. An account
  whose login shell is bash can run it under `bash -lc` instead.
- The setuid `newuidmap`/`newgidmap` are pinned, and apt never updates them. When an Ubuntu
  security notice for shadow lands (`apt-cache policy uidmap` offers a newer candidate than the
  pin in `modules/linux/docker.star`), an owner moves the url to the new `uidmap_*.deb`, runs
  `fspec update uidmap`, commits and applies. Only the pair the live generation runs is setuid:
  `fspec-uidmap-setuid.path` watches `/opt/fspec`, and each time `current` moves (an apply, a
  `fspec rollback`) it takes the bit off every other uidmap copy the store keeps and gives it to
  the live pair. A rollback to an older pin restores that pin's bit the same way; nothing is
  stripped while a build runs, so a failed apply leaves the old pair as it was.
- Logins: Kyan's Claude and Codex logins are one login on the mbp14, the studio and the skaibox
  (`modules/claude-login`). Each host syncs the others the moment a login file changes, newer
  wins. Both rotate refresh tokens, so two hosts refreshing within the same few seconds can
  still spend one token twice, and Codex then answers "your refresh token was already used".
  The fix is one `codex login` (or `claude` and `/login`) on any one host; the sync carries it to
  the others. On a Mac, Codex must keep its login in `~/.codex/auth.json`: the spec pins
  `cli_auth_credentials_store = "file"`, and a login made before that sits in the keychain until
  one `codex login` there writes the file. The sync log says so when it finds one, before it
  syncs anything. Two different logins stamped within 30 s of each other cannot be ordered by
  the hosts' clocks: the sync leaves both, finishes the other files and peers, and ends the run
  failed. A Codex login of a mode it does not sync (agent identity, access token, Bedrock) is
  left alone and fails the run the same way. On the skaibox that shows in `systemctl --user
  status fspec-claude-login-sync` and `journalctl --user -u fspec-claude-login-sync`; on a Mac in
  `~/Library/Logs/claude-login-sync.log`. Once 30 s have passed, one `codex login` (or `/login`)
  on one host stamps a login newer than both, and the next run carries it everywhere. Both
  servers also poll, for a change a watch misses (a file replaced through a symlink, a write while
  the job was not loaded): every 60 s on the studio, every minute on the skaibox. The two servers
  share wrangler's logins the same way, one file per auth profile: `default` is the CanaryCoders
  account and `kangacoders` the KangaCoders one (`wrangler auth activate kangacoders <dir>` binds
  a KangaCoders repo). The mbp14 is left out of that part.
- Load: accounts share all 16 threads by weight. The busy ones split them evenly, and what one
  leaves idle goes to the rest. There is no CPU quota, because a spent quota stops every account
  at once. sshd, Caddy and Kai's containers run in `system.slice`, which weighs as much as all
  accounts together. cron's jobs run in `cron.service`, which the spec places in `user.slice`, so
  they count as one more account. Memory has soft thresholds: 75% of the 61 GB (about 46 GB) for
  all accounts and cron together, and 50% (about 31 GB) for each account, so one busy account
  slows itself before the whole slice. Reclaim for the slice's threshold leaves Kai's first 16 GB and cron's first
  512 MB alone. Past a threshold the kernel reclaims that memory first and slows the work; it
  kills nothing, so the 15 GB for the system is a target the kernel works toward, not a
  guarantee.

### Add a person

Everyone but the owners is a member: one entry in `members.star` gives them an account on each
host they are on, and `modules/member.star` is what every member gets there. Placeholder `ana`:

```starlark
    "ana": {
        "full_name": "Ana Ruiz",
        "hosts": ["skaibox", "studio"],
        "port": 3776,
        "keys": ["ssh-ed25519 AAAA... ana@laptop"],
    },
```

`port` is their CanaryCode server's on every host: the next free one, never 3773 or 3775, never
changed once given. On the skaibox `port + 10000` is taken too, for the tunnel to their studio
server. Evaluation fails when either lands on a port already given out. Add `"shell": "fish"` for fish instead of
bash on Linux and zsh on macOS.

A member gets, in their own account on each host: a login profile with the store, `~/.local/bin`
(and on the studio `/opt/fspec-brew`) on PATH and the CanaryLLM key CanaryCode reads; their
CanaryCode server on their port, lingering on the skaibox and with Device support on in the
studio; on the skaibox, a rootless Docker daemon of their own; `claude`, `canarycode-cli`,
`agent-desktop`, `serve-sim` and the rest from the store;
meshtop with a registry of the two shared hosts (`~/.config/meshtop/registry`, their own skills
go in its `skills/`); the team rules for agents (`~/.claude/rules/team.md`, a starting
`~/.codex/AGENTS.md`) and CanaryCoders' skills plugin; ssh aliases `skaibox` and `studio` with
their host keys; a git config that takes GitHub logins from `gh` and sets no identity; and
`~/Developer`. Files a person is expected to change are written once and then left to them.

A coworker who runs CanaryCode's invite installer on their laptop (`tokens.sh invite` in
CanaryCode-internal, `infra/releases`) is added with no owner at the keyboard: the installer sends
their account name and ssh key, and `enroll-members` (`modules/enroll`, kyandesutter's timer on
the skaibox) does the steps below within a minute or two, starting from the next free port. It
works in a clone of its own, `~/.local/state/enroll-members/spec`, so uncommitted or unpushed
work in `~/.config/formalspec` neither stalls an enrollment nor ships with one. Their skaibox server then answers at
`t3-<name>.formalsnake.dev` (the `skai-members` Cloudflare tunnel in `hosts/skaibox/host.star`,
no Access app in front: CanaryCode's pairing is the login) and the installer gets a one-hour
pairing link for it. It logs to the `fspec-enroll-members` unit's journal
and `~/.local/state/enroll-members/apply.log`.

An owner adds them by hand:

1. The entry above, committed and pushed.
2. `fspec apply --host skaibox`. It creates the account. Then, on the skaibox:
   `sudo /usr/local/libexec/member-add ana`. It runs their first user-scope apply (root does not
   apply other people's modules on Linux, and their ssh key is in them), gives the account the
   team's starting password (the `member-password` secret; they change it with `passwd`) and
   makes it an ssh key of its own, which it prints. Add that line to their `keys`, commit and
   push: it is how their skaibox account reaches the studio.
3. `fspec apply --host studio`. It creates the account and applies their modules. Then
   `ssh studio sudo /usr/local/libexec/member-add ana`: the same starting password, and a home
   only they read, since macOS makes it `drwxr-x---` for group `staff`, which every account is
   in, and fspec states no directory's mode. Screen Sharing access is the spec's:
   `fspec-ard-access` gives every person's account on a Mac Remote Management access
   (`modules/darwin/remote_management.star`).

Their skaibox server starts with the studio as its device host (simulators and the browser, over
ssh as themselves) and with CanaryCode's own CLI, then Claude, as what a new thread runs on.

They do, once:

1. `ssh ana@192.168.86.5` from their laptop on the office LAN. `claude` and sign in to their own
   Claude account, then `gh auth login` (CanaryCoders' skills plugin and https git use it), then
   set their own `git config --global user.name` and `user.email`.
2. On the skaibox: `t3 pair --label laptop`, and open the link it prints from the laptop. The
   server is `http://192.168.86.5:<port>`; on the phone, scan the QR code.
3. `ssh studio` works from the skaibox with the key `member-add` made, and so does
   `meshtop hosts status`. The aliases are in `~/.ssh/fspec_hosts`, which the spec writes
   into `~/.ssh/config` only when there is none: someone with a config of their own adds
   `Include ~/.ssh/fspec_hosts` as its first line.
4. Screen Sharing to `192.168.86.6`, signing in as themselves, and click through macOS's setup
   screens: launchd holds their CanaryCode server back until then. Open Xcode once, accept what
   it asks, and install a simulator runtime from Xcode, Settings, Components if the one needed
   is missing. Their studio server runs while that session is logged in; after a reboot of the
   studio they sign in once more.
5. Link their two servers, so agents on the skaibox can work on the studio: `t3 pair --label
   skaibox` on the studio prints a pairing code, then on the skaibox
   `t3 environment link http://127.0.0.1:<port + 10000> --pairing-code <code> --access full-access`
   (`13774` for port 3774). CanaryCode links over plain http only on loopback or a tailnet, so
   the spec runs an ssh tunnel to their studio server there (user unit `fspec-studio-t3`, which
   retries every 30 s until the key from step 3 is in). Before pairing, check the tunnel is up:
   `ss -tln | grep 13774` prints a line. Threads that need a simulator or a Mac app go there.

The git config is written only when they have none. A member whose account had one before keeps
it, and takes GitHub logins from the store's gh, other settings untouched, with this in bash:

```bash
for h in https://github.com https://gist.github.com; do
  git config --global --unset-all "credential.$h.helper"
  git config --global --add "credential.$h.helper" ''
  git config --global --add "credential.$h.helper" '!/opt/fspec/current/bin/gh auth git-credential'
done
```

Later changes to their setup land with the owners' applies on the studio. On the skaibox they
run `fspec apply --scope user --local --host skaibox` themselves from a clone of
`https://github.com/FormalSnake/dotfiles`.

### Remove a person

Move their entry from `MEMBERS` to `FORMER` in `members.star`, with the hosts they were on
(`"ana": ["skaibox", "studio"]`), then `fspec apply --host skaibox` and `fspec apply --host
studio`. sshd then turns them away on both (`DenyUsers` in
`/etc/ssh/sshd_config.d/20-former-members.conf`, which the skaibox reloads sshd for), their
crontab goes, their lingering on the skaibox goes, and their modules stop being applied.
Evaluation refuses an owner's or a member's name, anything but `^[a-z_][a-z0-9_-]*$` (sshd
would read `*` or `@` as a pattern), and an unknown host in `FORMER`. Their `~/.ssh/authorized_keys` stays: root never
deletes through a home its former owner can still write. To clear a file in it, do it as them,
`sudo -u ana rm /home/ana/.ssh/authorized_keys`, or delete the account below. fspec never deletes
an account, and cannot take a person out of a group, so an owner with a password then runs:

- On the skaibox, in this order: `sudo usermod -e 1 ana`, which expires the account so cron's and
  every other PAM account check refuses it and nothing new can start for them, then `sudo
  loginctl terminate-user ana` (their running services and sessions), then `sudo pkill -KILL -u
  ana` (what cron started for them runs in `cron.service`, outside their session), and `sudo
  passwd -l ana` if they had a password.
- On the studio: `sudo dseditgroup -o edit -d ana -t user com.apple.access_ssh` and `sudo passwd
  ana` to a password nobody knows. The apply has already taken their Remote Management access.
- Deleting the account and its home, if nothing in it is wanted: `sudo userdel -r ana` on the
  skaibox, `sudo sysadminctl -deleteUser ana` on the studio while they are logged out. Their
  `FORMER` entry can go then.

### Kai's account

`kdesutter` is declared as the account already is (uid, shell, groups) and has no modules, so a
plan shows nothing for it and an apply writes nothing to `/home/kdesutter`. What he set up by
hand keeps running as it is. It moves into the spec one piece at a time, each only after a plan
that shows no change to what is running:

1. A config file (`/etc/caddy/Caddyfile`, `/etc/sudoers.d/kdesutter`, a dotfile): declare it with
   `src` pointing at a copy taken from the machine, then `fspec plan --host skaibox`. The plan
   must list it as newly managed and nothing else; the apply then writes the bytes that are
   already there.
2. A service he starts by hand (his T3 server, a collector): declare it as `service(..., user =
   True)` in a `kai` module with the command line `ps` shows, stop the hand-started one, then he
   runs `fspec apply --scope user`. Rolling back is starting it by hand again.
3. A tool in `/usr/local/bin` or from apt stays where it is. A store package of the same name
   only shadows it on PATH for accounts that put `/opt/fspec/current/bin` first.

Nothing in this list has a deadline: an account with no modules is a supported end state.

#### Rootless Docker for Kai

The store has what a rootless daemon needs, so Kai can move to one whenever he wants, as
himself, without the spec:

1. `PATH=$PATH:/opt/fspec/current/bin dockerd-rootless-setuptool.sh install --force`. `--force`
   because his root daemon stays reachable; the store on PATH is how the tool and the unit it
   writes (`~/.config/systemd/user/docker.service`) find `newuidmap` and `slirp4netns`.
2. `docker context use rootless`, which the tool created. `docker context use default` goes back
   to the root daemon; both keep running side by side, and his account already lingers, so the
   rootless one runs with him logged out.

What changes for him: his containers and volumes are in the root daemon and stay there; a
rootless daemon starts empty, so he re-creates them (`docker compose up` in their project, or
`docker save`/`docker load` for an image). A container in it cannot publish a port under 1024
(Caddy on 80 and 443 keeps running from the root daemon or the host), and its processes run as
`kdesutter` and his `/etc/subuid` range (100000 on), so a bind mount of a root-owned path is not
writable. He stays in group `docker`, and `docker.service` and `/etc/docker` are untouched.

# The macbook as a shared dev server

Notes from 2026-12-01, before the macbook (M1 Pro, 10 cores, 32 GB) is reinstalled as a server
several people use: how macOS splits one machine between people, and what fspec and meshtop do
about it since engine 19 and meshtop 0a68439.

## How to split the machine

One macOS install with one account per person. Not one VM per person.

- Apple's hypervisor runs at most two macOS guests at a time, and each guest takes a fixed slice
  of the 32 GB. Accounts share memory and have no cap on their number.
- Every account that is logged in has its own desktop session: its own windows, Dock, clipboard,
  keychain, launchd agents (`gui/<uid>`), iOS Simulator device set and TCC permissions. That is
  the "own desktop for agents": `agent-desktop`, the Simulator and a browser run inside the
  owner's session and never see another person's screen.
- Xcode, the simulator runtimes, Homebrew and the fspec store are installed once and shared.
  Only the per-person state is multiplied.

Reaching a desktop:

- From a Mac: Screen Sharing, signing in as yourself. macOS opens or attaches to your own session
  in the background while someone else holds the screen, and Apple silicon on both ends gets the
  high performance mode.
- From Linux: the same sessions over VNC, which is slower. Sunshine only captures the session on
  the physical display, so it serves one person at most and stops being the default way in.
- Agents do not need anyone connected. A session stays alive after its viewer disconnects, as
  long as the user is not logged out.

What has to be handled per person:

| Thing | Today | Shared server |
| --- | --- | --- |
| Session after a reboot | auto-login for one user | auto-login covers one account; the others need a login. Keep reboots rare, and log each account in once after one (Screen Sharing does it) |
| T3 Code server | one, port 3773 | one per account, each on its own port and its own tailscale serve port |
| Dev server ports | `localhost:3000` | collide between people. portless names (`app.<user>.localhost`) or a port range per account |
| Memory | reaper kills the largest offender | reaper per account with a share of the 32 GB. macOS has no cgroups, so this is the only cap. Three people with agents and simulators is the realistic ceiling |
| Homebrew | owned by Kyan | owned by a `brew` service account; nobody runs `brew` as themselves |
| sudo | passwordless for Kyan | admins only. Everyone else changes the system through fspec |
| Secrets | one age identity | one identity per person; each secret lists who may read it (secrets.star already works this way) |
| Signing | Kyan's keychain | each account signs in to its own Apple ID and keychain; team API keys come through secrets |
| Disk | the external SSD | per-account quota is not available on APFS; storage-gc runs per account and reports per home |

## What the spec says

fspec's guide "Several people on one Mac" (`docs/content/guides/users-and-macos.md` in the engine)
is the reference. The shape for this server:

```starlark
macbook = host(
    name = "macbook",
    platform = "aarch64-darwin",
    brew_user = "brew",
    users = [
        user("kyandesutter", uid = 501, admin = True, shell = "/opt/homebrew/bin/fish", modules = [dev, kyan]),
        user("brew", admin = True, full_name = "Homebrew"),
        user("ana", full_name = "Ana Ruiz", shell = "/opt/homebrew/bin/fish", modules = [dev]),
    ],
    modules = [fspec, darwin, SYSTEM, SERVICES],
)
```

- A missing account is created on apply, with a password nobody knows. The person gets in by ssh
  key (`/etc/ssh/authorized_keys.d/<name>`) and an admin sets a password with `sudo passwd <name>`.
- A user's `modules` are applied as that user: `~` is their home, `user = True` services load in
  their launchd domain, secrets decrypt with their own identity. Each account keeps its own state,
  so nobody prunes anybody else.
- Once any user has modules, what the host's own modules put under `~` goes to the first user only.
  Today's `home()`, `tools` and the rest move into `kyan` and a shared `dev` module before a second
  person is added.
- `brew_user` installs every Homebrew package as the `brew` account in the system pass. It must be
  an admin, because `/Applications` is writable by the admin group only. A cask whose installer
  wants sudo fails with a message naming it. One-time setup: `sudo chown -R brew:admin /opt/homebrew`.
- A person who is not `admin = True` can add Homebrew packages and nothing else that runs as root.
  Whoever can push to this repo can change the host's own modules, so push access is admin access.

## For people who do not want a declarative system

- `fspec app install <name>` is the whole interface: it records the app under `<host>/<user>` in
  `apps.star`, commits, pushes and installs. `modules/apps.star` reads that key from a user's
  modules.
- `fspec capture` reads the Homebrew formulae and casks someone installed by hand and writes them
  into the same list (`--dry-run` to look first). Nothing on the machine changes.
- Anything else they install or change by hand is left alone: fspec only removes what it installed.

## meshtop

- `meshtop who`: per account, the desktop session, agents by kind, the T3 server and its port,
  jobs, worktrees, memory and CPU. Also `/api/who` and a Who tab in the web UI.
- Shared state: with `/Library/Application Support/meshtop` set up as the README says (root-owned,
  sticky `locks/`, `jobs/`, `holds/`), locks, holds and the job index are machine-wide, so a
  checkout lock taken by one account stops the other. Without it every account is on its own.
- `meshtop reap`: what finished agent sessions left behind. Dry run unless `--apply`.

| Class | Acts when | Does |
| --- | --- | --- |
| Orphaned processes (dev servers, MCP servers, headless browsers) | their `CLAUDE_PID` or T3 thread is over, past the grace period | TERM, then KILL |
| Worktrees | clean, integrated, idle, no live owner | `git worktree remove`; the branch stays |
| Leases | the owner is gone or the ttl passed | quit the app, close the tab, shut the simulator down |
| Apps and simulators nobody leased | never, unless `--include-unleased` | reports |

  What it cannot read (another account's environment, an unreadable T3 database) it treats as
  unknown, keeps and reports. `modules/reaper` runs it every 15 minutes for the account that
  applies; on the shared server it becomes the root LaunchDaemon from meshtop's README, which
  runs one pass per account.
- Leases are how windows, tabs and simulators get an owner, since process ancestry is lost
  through `open`. An agent wraps what it opens: `meshtop lease run --kind window -- open -a TextEdit`,
  or `meshtop lease add --kind tab --ref <url>`.

## Tested on the old macbook, 2026-12-01

- Two throwaway accounts declared on the `macbook` host with their own modules: one `fspec apply`
  created both and put each one's files in its own home; Kyan's home was untouched.
- With the shared dir in place: a lock held by one account blocked the other's job, each account
  listed the other's jobs, cancelling someone else's job was refused and worked as root.
- `sudo meshtop reap --apply` stopped orphans and expired leases in other accounts, and quit a
  leased app inside a second person's desktop session.
- `brew_user`: with `/opt/homebrew` handed to the `brew` account, the 86 packages already
  installed moved to it without a reinstall, and a package from a non-admin person's modules
  installed once for the machine. Reverting moved them back the same way.
- A second person logged in through Screen Sharing ("Log in as yourself") got their own desktop
  beside Kyan's, and their `user = True` services ran in it.
- Tab and window leases from the per-user reaper agent: the tab was closed, the app quit.

## What the tests turned up, to do when the server is set up

- Screen Sharing here is Remote Management, which lists who may connect: an account not on the
  list has its correct password refused. The spec keeps that list (`fspec-ard-access`) on every
  Mac where Remote Management is on; switching it on stays a choice made in System Settings.
- A person's first login shows Apple's setup screens (Accessibility, Apple Account, Siri). launchd
  holds their agents back until those are clicked through.
- The reaper belongs in each person's modules (`modules/reaper` reads `host.user`), not only in a
  root daemon: macOS refuses a root job's Apple events, so only a person's own agent can close
  their tabs. The Automation prompt appears once per person and per program that asks (`t3`,
  `meshtop`), nobody sees it while the screen is locked, and it comes back after a meshtop
  update.
- `lib/launchd.star` took Kyan's home for every log path and PATH. `agent()` and `poll()` now
  take `home = home_of(host)`; the other modules that use them still pass nothing and need it
  before they go into someone else's modules.
- Homebrew insists on owning `/opt/homebrew/var/log`. A service that runs as a person and keeps
  data under `/opt/homebrew/var` needs its own directory given back after the
  `chown -R brew`. The `brew` account also has to `brew trust` the taps in use.
- While a second person's session is open, `/dev/console` and the system's "console user" name
  that person, not whoever is on the display. Killing such a session by force leaves that record
  stale until the next reboot, so log people out normally.
- Tabs in T3 Code's own preview browser belong to T3 and are outside the reaper.
- Linux applies each user's modules only when that user runs fspec; root does not fan out there.
