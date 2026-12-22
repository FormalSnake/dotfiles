load("//lib/paths.star", "BREW_PREFIX", "LIBEXEC", "STORE", "brew_of")
load("//members.star", "FORMER", "MEMBERS")
load("//modules/apps.star", "apps")
load("//modules/home/claude.star", "ROLES")
load("//modules/home/claude_settings.star", "SETTINGS")
load("//modules/linux/docker.star", "docker_env", "rootless_docker")
load("//modules/linux/secrets.star", "LINUX_IDENTITIES", "LINUX_SECRETS")
load("//modules/secrets.star", "canarycode_key")
load("//modules/t3code/t3code.star", "DEVICES", "STUDIO_DEVICES", "mac_server")

# What every coworker in members.star gets on the shared hosts. Only the team's part: the
# owner's instructions, memory, skills registry, secrets, ssh and git identity stay in the
# owner's own modules.

# Taken by servers outside MEMBERS: kdesutter's on the skaibox and kyandesutter's on the studio
# (3773), kyandesutter's on the skaibox (3775).
RESERVED = [3773, 3775]

HOSTS_OF_MEMBERS = ["skaibox", "studio"]

# What a new thread starts on: CanaryCode's own CLI, which is off unless enabled, then Claude.
PROVIDERS = {
    "providerInstances.canarycode": {"driver": "canarycode", "enabled": True},
    "defaultModelSelection": {"instanceId": "canarycode", "model": "default"},
    "fallbackModelSelection": {"instanceId": "claudeAgent", "model": "claude-opus-5-6"},
}

# Where a member's skaibox server answers from outside the office: a Cloudflare tunnel on the
# skaibox (hosts/skaibox) with no Access app in front, so CanaryCode's own pairing is the login
# and nobody signs in again every few days.
PUBLIC_HOST = "t3-%s.formalsnake.dev"

def public_servers():
    """Each skaibox member's public hostname and server port."""
    return [(PUBLIC_HOST % n, m["port"]) for n, m in MEMBERS.items() if "skaibox" in m["hosts"]]

# Names a member cannot take: the owners and the studio's Homebrew account.
TAKEN_NAMES = ["kdesutter", "kyandesutter", "brew", "root"]

# A member on both hosts reaches their studio server from the skaibox on this port plus theirs.
# CanaryCode links to plain http only on loopback or a tailnet, and members have no tailnet.
TUNNEL_OFFSET = 10000

# canarycode-cli's background service listens on 127.0.0.1:55641 for every account unless told
# otherwise, so on a shared host only the first account to start it gets one. Each account's is
# at its server port plus this.
CLI_OFFSET = 20000

# What every agent on these machines follows, whoever runs it.
RULES = """## Shared machines

The skaibox and the studio are shared: each person works in an account of their own, and
the machines were Kai's first. Nothing of his, or of anyone else's, may break.

- Install only through the spec (FormalSnake/dotfiles, `fspec`), into /opt/fspec. Never
  `apt`, `snap`, `sudo`, or a write to /usr/local/bin. On the studio never `brew install`:
  /opt/homebrew is Kai's, and the spec's Homebrew is /opt/fspec-brew. Ask a spec owner for a
  package.
- Leave /home/kdesutter and /Users/kdesutter, Kai's root Docker daemon, Caddy, sshd and the network alone.
- On the skaibox `docker` reaches your own rootless daemon (user unit `fspec-docker`), never
  Kai's: containers run as you, a published port must be above 1024 and is shared like any other.
- Ports are shared by everyone. Check `ss -tln` (skaibox) or `lsof -iTCP -sTCP:LISTEN` (studio)
  before binding one. Never take 80, 443, 3773, 3775 or another person's CanaryCode port.
- Build output goes in the repo's own git-ignored `target/` or in ~/build. Containers run with
  `--rm`.
- The skaibox runs agents, builds and tests. The studio is for macOS apps, Xcode, iOS
  simulators and Apple builds only.
- `meshtop hosts status` shows which hosts are up, `meshtop hosts pick <role>` where a job
  goes, `meshtop job start --id <id> -- <cmd>` runs one detached and `meshtop job wait <id>`
  waits for it. `meshtop who` shows each account's agents and load.
- On the studio, wrap what you open outside your shell so it is closed after your thread:
  `meshtop lease run --kind window -- open -a <App>`, `--kind sim -- xcrun simctl boot <udid>`.
"""

# meshtop's registry for members: the shared hosts, and skill targets for skills a person keeps
# in its skills/. It has no memory section, so meshtop writes no memory view for them.
REGISTRY = {
    "targets": [
        {"name": "claude", "dir": "~/.claude/skills", "mode": "link"},
        {"name": "codex", "dir": "~/.agents/skills", "mode": "link"},
    ],
    "external": [{"name": "claude plugins", "glob": "~/.claude/plugins/cache/*/*/*/skills", "targets": ["claude"]}],
    "services": [
        {"name": "t3code", "unit": "fspec-t3code", "host": "skaibox"},
        {"name": "t3code", "unit": "fspec.t3code", "logs": ["~/Library/Logs/t3code.log"], "host": "studio"},
    ],
}

HOSTS = {"hosts": {
    "skaibox": {
        "description": "Shared Ubuntu dev server (16 threads, 61 GB): agents, builds and all dev work that needs no Mac.",
        "hostname": "skaibox",
        "modes": [{"os": "linux", "ssh": "skaibox", "roles": ["dev-server", "agent-host", "builder", "linux-test"]}],
    },
    "studio": {
        "description": "Shared Mac Studio (14 cores, 36 GB): macOS desktop apps, iOS simulators and Apple builds only.",
        # The Mac keeps its owner's name.
        "hostname": "sKaiMac-Studio-9",
        "modes": [{"os": "macos", "ssh": "studio", "roles": ["apple-build", "simulators", "mac-apps"]}],
    },
}}

CONFIG = {"interval": 1, "history": 120, "hosts": [
    {"name": "skaibox", "role": "server", "command": STORE + "/meshtop"},
    {"name": "studio", "hostname": "sKaiMac-Studio-9", "role": "apple", "command": STORE + "/meshtop"},
]}

# Neither host resolves the other's name (no mDNS on the skaibox, no tailscale for members).
SSH_HOSTS = """Host skaibox
  HostName 192.168.86.5

Host studio
  HostName 192.168.86.6
  HostKeyAlias studio

Host skaibox studio
  UserKnownHostsFile ~/.ssh/known_hosts ~/.ssh/known_hosts_fspec
"""

# The same as `gh auth setup-git`: the empty helper drops any helper set before it, the macOS
# keychain's included, for GitHub alone, so its logins always come from gh.
def _git(gh):
    return """[init]
\tdefaultBranch = main

[credential "https://github.com"]
\thelper =
\thelper = !%s auth git-credential

[credential "https://gist.github.com"]
\thelper =
\thelper = !%s auth git-credential
""" % (gh, gh)

def _on(name):
    return [n for n, m in MEMBERS.items() if name in m["hosts"]]

def _fish(name):
    return MEMBERS[name].get("shell") == "fish"

NAME_FIRST = "abcdefghijklmnopqrstuvwxyz_"
NAME_REST = NAME_FIRST + "0123456789-"

# sshd reads DenyUsers entries as patterns: a `*`, `?` or `@` in a name would deny the owners.
def _name(n):
    if not n or n[0] not in NAME_FIRST or [c for c in n.elems() if c not in NAME_REST]:
        fail("members.star: %r is not an account name (^[a-z_][a-z0-9_-]*$)" % n)

def _hosts(n, hosts):
    for h in hosts:
        if h not in HOSTS_OF_MEMBERS:
            fail("members.star: %s's host %s is not one of %s" % (n, h, HOSTS_OF_MEMBERS))

# A server port and the tunnel port it gets on the skaibox are both taken, and must not land on
# any other.
def _check():
    taken = {p: "reserved" for p in RESERVED}
    for n, m in MEMBERS.items():
        _name(n)
        if n in TAKEN_NAMES or n in FORMER:
            fail("members.star: the name %s is taken" % n)
        _hosts(n, m["hosts"])
        for p in [m["port"], m["port"] + TUNNEL_OFFSET, m["port"] + CLI_OFFSET]:
            if p < 1025 or p > 65535 or p in taken:
                fail("members.star: %s's port %d (or its tunnel's, %d higher, or its CLI service's, %d higher) is taken or out of range" % (n, m["port"], TUNNEL_OFFSET, CLI_OFFSET))
            taken[p] = n
    for n, hosts in FORMER.items():
        _name(n)
        if n in TAKEN_NAMES:
            fail("members.star: %s is an owner's account, never a former member" % n)
        _hosts(n, hosts)

def _key(host, name):
    if host.platform.is_darwin:
        return canarycode_key("/var/run/fspec/secrets", name, "staff", ["~/.config/age/keys.txt"])
    return canarycode_key(LINUX_SECRETS, name, name, LINUX_IDENTITIES)

def member_users(name, platform):
    """The members' accounts on host `name`, for its `users`."""
    _check()
    fish = BREW_PREFIX.get(name, "/opt/homebrew") + "/bin/fish"
    if platform.endswith("darwin"):
        # Remote Login on a Mac admits admins only, and com.apple.access_ssh is how anyone else gets in.
        return [
            user(n, full_name = MEMBERS[n]["full_name"], admin = False, shell = fish if _fish(n) else None, groups = ["com.apple.access_ssh"], modules = [member])
            for n in _on(name)
        ]
    return [user(n, full_name = MEMBERS[n]["full_name"], shell = "fish" if _fish(n) else "bash", modules = [member]) for n in _on(name)]

SSHD_FORMER = "/etc/ssh/sshd_config.d/20-former-members.conf"

# sshd re-reads its config only on a reload; ssh.service's own ExecReload runs `sshd -t` first,
# so a broken file leaves the running daemon as it was. Installed whether or not anyone is
# denied, so the drop-in going away with the last former member reloads sshd too. A plain unit
# file rather than a service, so an apply never reloads sshd by itself. macOS starts sshd per
# connection.
SSHD_RELOAD = """[Unit]
Description=Reload sshd

[Service]
Type=oneshot
ExecStart=/usr/bin/systemctl reload ssh.service
"""

SSHD_RELOAD_PATH = """[Unit]
Description=Reload sshd when the former members' denial changes

[Path]
PathChanged=%s
Unit=fspec-sshd-reload.service

[Install]
WantedBy=paths.target
""" % SSHD_FORMER

def _sshd_reload(host):
    if not host.platform.is_linux:
        return []
    return [
        file("/etc/systemd/system/fspec-sshd-reload.service", content = SSHD_RELOAD),
        file("/etc/systemd/system/fspec-sshd-reload.path", content = SSHD_RELOAD_PATH),
        service("fspec-sshd-reload.path"),
    ]

# Root-owned and written only through crontab(1), so removing one never follows a path its former
# owner made. cron ignores sshd and lingering.
def _crontab(host, n):
    return ("/private/var/at/tabs/" if host.platform.is_darwin else "/var/spool/cron/crontabs/") + n

def _revoke(host, names):
    """sshd turns the former members away, whatever their homes hold: a root-owned rule, so the
    apply never reads or deletes through a home its owner can still write. Their crontabs go."""
    out = [file(SSHD_FORMER, content = "# fspec, members.star FORMER: these accounts no longer log in.\nDenyUsers %s\n" % " ".join(names))]
    for n in names:
        out.append(file(_crontab(host, n), mode = "absent"))
        if host.platform.is_linux:
            out.append(file("/var/lib/systemd/linger/" + n, mode = "absent"))
    return out

def members(host):
    """The system side of the members on this host: the CanaryLLM key each server reads and, on
    Linux, lingering, so their services run with nobody logged in. A former member is denied by
    sshd and loses lingering and crontab; the account and its home stay."""
    mac = host.platform.is_darwin
    out = [
        file("/etc/fspec-members", content = "".join([n + "\n" for n in _on(host.name)])),
        file("/etc/fspec-member-ports", content = "".join(["%s %d\n" % (n, MEMBERS[n]["port"]) for n in _on(host.name)])),
        file(LIBEXEC + "/member-add", src = "modules/enroll/member-add", perms = "0755"),
        secret(
            ("/var/run/fspec/secrets" if mac else LINUX_SECRETS) + "/member-password",
            src = "secrets/member-password.age",
            owner = "root:wheel" if mac else "root:root",
            perms = "0400",
            identities = ["~/.config/age/keys.txt"] if mac else LINUX_IDENTITIES,
        ),
    ]
    # Alejandro chose his password before member-add gave one out.
    out.append(file(("/var/db" if mac else "/var/lib") + "/fspec-member-password/alejandro", mode = "seed", content = ""))
    for n in _on(host.name):
        out.append(_key(host, n).secret)
        if host.platform.is_linux:
            out.append(file("/var/lib/systemd/linger/" + n, content = ""))
    former = sorted([n for n, hosts in FORMER.items() if host.name in hosts])
    if former:
        out += _revoke(host, former)
    return out + _sshd_reload(host)

def _profile(host, fish, key):
    mac = host.platform.is_darwin
    path = ["$HOME/.local/bin", STORE] + ([brew_of(host) + "/bin", brew_of(host) + "/sbin"] if mac else [])
    if fish:
        return file("~/.config/fish/conf.d/fspec-member.fish", content = "fish_add_path --global --path --move %s\n" % " ".join(path) + key.fish + docker_env(host, True))
    # bash reads ~/.bash_profile instead of ~/.profile once it exists.
    rc = "" if mac else "[ -f ~/.profile ] && . ~/.profile\n"
    return file("~/.zprofile" if mac else "~/.bash_profile", content = rc + 'export PATH="%s:$PATH"\n' % ":".join(path) + key.export + docker_env(host, False))

def _tunnel(host, port):
    if not host.platform.is_linux or "studio" not in MEMBERS[host.user.name]["hosts"]:
        return []
    forward = "127.0.0.1:%d:127.0.0.1:%d" % (port + TUNNEL_OFFSET, port)
    return [service(
        "studio-t3",
        exec = "/usr/bin/ssh -F %s/.ssh/fspec_hosts -NT -o BatchMode=yes -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -L %s studio" % (host.user.home, forward),
        user = True,
        restart = "always",
        after = ["network"],
        description = "Tunnel to this person's CanaryCode server on the studio",
        systemd = {"RestartSec": 30},
    )]

def cli_service_port(port):
    return file("~/.config/canarycode/service-canarycode.json", mode = "patch", owns = {"port": port + CLI_OFFSET})

def _server(host, port, shell):
    home = host.user.home
    if host.platform.is_darwin:
        return mac_server(host, home, port, shell, lan = True) + [
            file("~/.t3/userdata/settings.json", mode = "patch", on_conflict = "theirs", owns = DEVICES),
        ]
    return [
        file("~/Developer/.keep", mode = "seed", content = ""),
        file("~/.canarycode-app/userdata/settings.json", mode = "patch", on_conflict = "theirs", owns = DEVICES | STUDIO_DEVICES | PROVIDERS),
        cli_service_port(port),
        service(
            "t3code",
            exec = "%s/t3 serve --lan --port %d %s/Developer" % (STORE, port, home),
            user = True,
            restart = "always",
            after = ["network"],
            description = "T3 Code server",
            env = {"PATH": "%s/.local/bin:%s:/usr/local/bin:/usr/bin:/bin" % (home, STORE), "SHELL": shell},
            systemd = {"RestartSec": 5, "WorkingDirectory": home},
        ),
    ]

def _team(host):
    rules = "YOU ARE ON THIS HOST: %s, %s.\n\n%s" % (host.name, ROLES[host.name], RULES)
    marketplace = "canarycoders-skills"
    return [
        file("~/.claude/rules/team.md", content = rules),
        file("~/.codex/AGENTS.md", mode = "seed", content = rules),
        # The team's skills, as CanaryCoders' own Claude plugin. It installs with the person's
        # own GitHub access to the private repo.
        file("~/.claude/settings.json", mode = "patch", on_conflict = "theirs", owns = {
            "extraKnownMarketplaces." + marketplace: SETTINGS["extraKnownMarketplaces"][marketplace],
            "enabledPlugins.canarycoders@" + marketplace: True,
        }),
        file("~/.claude/skills/.keep", mode = "seed", content = ""),
        file("~/.agents/skills/.keep", mode = "seed", content = ""),
        # meshtop reads its registry from MESHTOP_REGISTRY. A wrapper sets it, so every shell and
        # the CanaryCode server's agents see it without a profile line.
        file("~/.local/bin/meshtop", perms = "0755", content = '#!/bin/sh\nexport MESHTOP_REGISTRY="${MESHTOP_REGISTRY:-$HOME/.config/meshtop/registry}"\nexec %s/meshtop "$@"\n' % STORE),
        file("~/.config/meshtop/registry/registry.toml", content = REGISTRY),
        file("~/.config/meshtop/registry/hosts.toml", content = HOSTS),
        file("~/.config/meshtop/registry/skills/.keep", mode = "seed", content = ""),
        file("~/.config/meshtop/config.toml", mode = "seed", content = CONFIG),
        file("~/.ssh/fspec_hosts", content = SSH_HOSTS),
        file("~/.ssh/known_hosts_fspec", src = "home/.ssh/known_hosts_fspec"),
        file("~/.ssh/config", mode = "seed", content = "Include ~/.ssh/fspec_hosts\n"),
        file("~/.config/git/config", mode = "seed", content = _git(brew_of(host) + "/bin/gh" if host.platform.is_darwin else STORE + "/gh")),
    ]

def member(host):
    """What every member gets in their own account."""
    mac = host.platform.is_darwin
    m = MEMBERS[host.user.name]
    fish = _fish(host.user.name)
    shell = (brew_of(host) + "/bin/fish" if mac else "/usr/bin/fish") if fish else ("/bin/zsh" if mac else "/usr/bin/bash")
    return [
        _profile(host, fish, _key(host, host.user.name)),
        file("~/.ssh/authorized_keys", content = "\n".join(m["keys"]) + "\n", perms = "0600"),
    ] + _server(host, m["port"], shell) + _tunnel(host, m["port"]) + rootless_docker(host) + apps(host) + _team(host)
