load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//lib/paths.star", "STORE")
load("//lib/tree.star", "tree")
load("//modules/agent_config.star", "agent_config")
load("//modules/apps.star", "apps")
load("//modules/fspec.star", "fspec")
load("//modules/home/home.star", "home")
load("//modules/linux/store.star", "sh")
load("//modules/linux/secrets.star", "LINUX_IDENTITIES", "LINUX_SECRETS", "linux_secrets")
load("//modules/secrets.star", "canarycode_key")
load("//modules/tools.star", "agent_clis")

# The shared Ubuntu server in the office, where everyone develops and runs their agents, each in
# an account of their own. It was kdesutter's before it was shared and still runs his agents,
# containers and Caddy, so the spec only adds to it: `ubuntu()` names one base package nobody
# else has, and the rest of what the spec installs sits in /opt/fspec. kdesutter is declared as the
# account already is and has no modules, so nothing lands in his home.

# Applies go through sudo without a password, and nothing else does.
SUDOERS = """# On Linux fspec hands the system scope to its own resolved path, which is in the store once
# /usr/local/bin/fspec is a link into it.
kyandesutter ALL=(root) NOPASSWD:SETENV: /usr/local/bin/fspec, /opt/fspec/store/*/bin/fspec
# What a controller runs to put a newer engine in place before an apply. Ubuntu's sudo is
# sudo-rs, which refuses a wildcard in a command's arguments, so install takes any.
kyandesutter ALL=(root) NOPASSWD: /usr/bin/mkdir -p /usr/local/bin, /usr/bin/install
"""

# Each account's T3 Code server. 3773 is kdesutter's own, started by hand; kyandesutter's is in
# modules/t3code.
T3_PORTS = {"alejandro": 3774}

MEMBER_KEYS = {
    "alejandro": "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA84rbI1A77I3JAM4MWpka6CE2TexHGo7XwLEfpXn+qR ale@MacBook-Air-de-Alejandro.local\n",
}

# Kyan's own tailscaled, in userspace mode: no tun, routes or DNS change for the other accounts or
# kdesutter's WireGuard link. Tailnet peers reach this account's services through it, which is how
# CanaryCode links refuse plain http but take a Tailscale address.
TAILSCALE = "/home/kyandesutter/.local/share/tailscale"
TAILSCALED = "%s/tailscaled --tun=userspace-networking --statedir=%s --socket=%s/tailscaled.sock --port=0 --socks5-server=127.0.0.1:1055" % (STORE, TAILSCALE, TAILSCALE)

# Accounts whose user services run with nobody logged in.
LINGER = ["kyandesutter", "alejandro"]

# bash and sh logins of every account. Last on PATH, so a tool someone installed themselves under
# the same name still wins. fish gets the store from each account's own config.
STORE_PATH = """case ":$PATH:" in
    *:%s:*) ;;
    *) PATH=$PATH:%s ;;
esac
""" % (STORE, STORE)

# The OOM killer took chrony on 2026-11-23 and nothing started it again, so the clock ran
# unsynced. The same guard the ssh and user@ drop-ins on this machine carry, plus a restart.
CHRONY = """[Service]
OOMScoreAdjust=-900
Restart=on-failure
RestartSec=10
"""

# 16 threads, shared. No account takes more than half of them, and all accounts together leave
# two for sshd, Caddy and the containers, which run outside user.slice. Equal weights already
# share a busy machine fairly; only a quota keeps it from being pinned.
USER_CPU = "[Slice]\nCPUQuota=800%\n"
ALL_USERS_CPU = "[Slice]\nCPUQuota=1400%\n"

SYSTEM = [
    file("/etc/systemd/system/chrony.service.d/oom.conf", content = CHRONY),
    file("/etc/systemd/system/user-.slice.d/50-cpu.conf", content = USER_CPU),
    file("/etc/systemd/system/user.slice.d/50-cpu.conf", content = ALL_USERS_CPU),
    service("chrony"),
    file("/etc/profile.d/fspec-store.sh", content = STORE_PATH),
    file("/etc/sudoers.d/10-fspec", content = SUDOERS, perms = "0440"),
    file("~/.ssh/authorized_keys", content = AUTHORIZED_KEYS, perms = "0600"),
] + [file("/var/lib/systemd/linger/" + u, content = "") for u in LINGER]

# What kdesutter set up by hand before the spec, taken over byte for byte: each file here was
# copied from the machine and planned as newly managed with nothing else changing. A change to
# one is a change to his server, so it is his to make or to agree to.
ADOPTED = tree(["hosts/skaibox/rootfs/"])

# From upstream releases into the store, never apt: a package the spec added to apt and later
# dropped would be removed under the other accounts. oras is the exception: the store pulls CI
# builds with it, so it has to be there before the store holds anything.
PACKAGES = [
    pkg("bun", version = "bun-v1.4.5", source = github("oven-sh/bun", asset = "bun-linux-x64.zip"), bins = ["bun"]),
    pkg("meshtop", source = git("https://github.com/FormalSnake/meshtop", rev = "771a69e622272c4cda5934d02c18379f278b4acf")),
    pkg("bat", source = aqua("sharkdp/bat")),
    pkg("lsd", source = aqua("lsd-rs/lsd")),
    pkg("direnv", source = aqua("direnv/direnv")),
    pkg("just", source = aqua("casey/just")),
    pkg("uv", version = "0.13.6", source = aqua("astral-sh/uv")),
    pkg(
        "tailscale",
        source = url("https://pkgs.tailscale.com/stable/tailscale_1.106.5_amd64.tgz"),
        build = sh('cp -a "$FSPEC_SRC"/*/tailscale "$FSPEC_SRC"/*/tailscaled "$FSPEC_OUT/"'),
        bins = ["tailscale", "tailscaled"],
    ),
    service("tailscaled", exec = TAILSCALED, user = True, restart = "always", after = ["network"], description = "Tailscale, userspace"),
    file("~/.local/bin/tailscale", content = '#!/bin/sh\nexec %s/tailscale --socket=%s/tailscaled.sock "$@"\n' % (STORE, TAILSCALE), perms = "0755"),
    # The release holds bun alone; bunx is the same binary under another name.
    file("~/.local/bin/bunx", mode = "link", target = STORE + "/bun"),
]

# The one secret the T3 Code servers here need: CanaryCode's CanaryLLM key, for kyandesutter's
# through the fish export and for each member's through its bash profile.
SECRETS = linux_secrets(only = ["canarycode-canaryllm"])
CANARYCODE_KEYS = {u: canarycode_key(LINUX_SECRETS, u, u, LINUX_IDENTITIES) for u in T3_PORTS}

def member(host):
    """What every account but the first gets: the tools on PATH, its keys, its own `fspec app`
    list and a T3 Code server on its own port."""
    home = host.user.home
    # bash reads this instead of ~/.profile once it exists.
    profile = '[ -f ~/.profile ] && . ~/.profile\nexport PATH="$HOME/.local/bin:%s:$PATH"\n' % STORE
    profile += CANARYCODE_KEYS[host.user.name].export
    return [
        file("~/.bash_profile", content = profile),
        file("~/.ssh/authorized_keys", content = MEMBER_KEYS[host.user.name], perms = "0600"),
        file("~/Developer/.keep", mode = "seed", content = ""),
        service(
            "t3code",
            exec = "%s/t3 serve --lan --port %d %s/Developer" % (STORE, T3_PORTS[host.user.name], home),
            user = True,
            restart = "always",
            after = ["network"],
            description = "T3 Code server",
            env = {"PATH": "%s/.local/bin:%s:/usr/local/bin:/usr/bin:/bin" % (home, STORE), "SHELL": "/usr/bin/bash"},
            systemd = {"RestartSec": 5, "WorkingDirectory": home},
        ),
    ] + apps(host)

skaibox = host(
    name = "skaibox",
    platform = "x86_64-linux",
    system = ubuntu(packages = ["oras"]),
    ssh = "skaibox",
    users = [
        # First, so the host's own home files are his.
        user("kyandesutter", uid = 1001, shell = "fish", groups = ["sudo"]),
        user("kdesutter", uid = 1000, shell = "fish", groups = ["sudo", "docker"]),
        user("alejandro", full_name = "Alejandro", shell = "bash", modules = [member]),
    ],
    modules = [fspec, SYSTEM, ADOPTED, PACKAGES, SECRETS, [k.secret for k in CANARYCODE_KEYS.values()], agent_config, agent_clis, apps, home(desktop = False)],
)
