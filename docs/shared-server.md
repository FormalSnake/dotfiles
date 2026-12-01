# The macbook as a shared dev server

Notes from 2026-12-01, before the macbook (M1 Pro, 10 cores, 32 GB) is reinstalled as a server
several people use. Nothing here is built yet. It records what macOS allows, what fspec is
missing, and the order to add it in.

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

## What fspec has to learn

The engine assumes one person per host. `host(users = [...])` takes a list, but every `~` path,
`user = True` service, brew package and user secret goes to whoever runs `fspec apply`, and on
macOS an account that does not exist is an error.

1. **Accounts on macOS.** `user()` creates the account (`sysadminctl -addUser`), with `admin`,
   `keys` (written to `/etc/ssh/authorized_keys.d/<name>`) and `full_name`. Removal stays manual:
   deleting a home is not something a plan should do.
2. **A user has modules.** `user("ana", modules = [dev, ana])`. A module function gets `user`
   beside `host`, and the resources it returns are scoped to that account: `~` is her home,
   `user = True` is her launchd domain. Host modules keep meaning the system.
3. **Root applies for others.** The system apply runs once as root, then once per user through
   `launchctl asuser <uid> sudo -u <name> fspec apply --scope user`. That per-user apply already
   exists and keeps its state in the user's home, so two people never prune each other.
4. **One writer for the system.** System state is one file and prunes what the spec dropped. Only
   the host spec's `main` may apply it, behind one lock in `/var/lib/fspec` instead of the
   per-user queue.
5. **Shared Homebrew.** A `brew_user` on the host. System applies run brew as that account, so a
   person's cask request does not need them to own `/opt/homebrew`.

## For people who do not want a declarative system

They should be able to use the Mac as a Mac and never open a `.star` file.

- **Unmanaged is allowed.** fspec only removes what it installed. An app dragged into
  `~/Applications` or a setting changed by hand is left alone, and a plan lists it as untracked
  instead of as drift.
- **`fspec app install <name>` is the whole interface.** It exists today and writes `apps.star`
  keyed by host. Key it by user too (`users/<name>/apps.star`), let a non-admin run it, and have
  it queue the system part (a cask) for the root apply. To the person it is `brew install` that
  also survives a reinstall.
- **`fspec capture`.** New. Reads what the account has that the spec does not (brew leaves, casks,
  login items, a short list of defaults) and writes it into the user's file. Run once after
  someone has set their account up by hand, and their setup is reproducible without them
  learning the language.
- **A starting profile.** `user("ana", modules = [dev])` gives a new hire the shell, the tools,
  the agents config and the T3 server on day one. Their own file starts empty.
- **No git for them.** `fspec app` already commits and pushes. Per-user files in the same repo
  keep one history, and a CODEOWNERS line per `users/<name>/` keeps people out of each other's.

## Order

1. Per-user modules and the root-applies-for-others path (2, 3). This is the engine change the
   rest depends on, and it can be tested on the macbook with a second local account.
2. Account creation and the single system writer (1, 4).
3. The host spec: `modules/server/` with the per-account T3 server, ports, reaper share and
   Screen Sharing, then `brew_user` (5).
4. `fspec app` per user, then `fspec capture`.
