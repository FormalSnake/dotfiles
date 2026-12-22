load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//lib/paths.star", "STORE")
load("//lib/tree.star", "tree")
load("//modules/agent_config.star", "agent_config")
load("//modules/apps.star", "apps")
load("//modules/claude-login/claude-login.star", "claude_login_files")
load("//modules/fspec.star", "fspec")
load("//modules/home/home.star", "home")
load("//modules/linux/browser.star", "browser_sandbox")
load("//modules/linux/docker.star", "docker")
load("//modules/linux/store.star", "sh")
load("//modules/linux/secrets.star", "linux_secrets")
load("//modules/member.star", "cli_service_port", "member_users", "members", "public_servers")
load("//modules/my_apps.star", "meshtop", "messages_mcp")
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
# The root half of adding a member (modules/enroll).
kyandesutter ALL=(root) NOPASSWD: /usr/local/libexec/member-add
"""

# Kyan's own tailscaled, in userspace mode: no tun, routes or DNS change for the other accounts or
# kdesutter's WireGuard link. Tailnet peers reach this account's services through it, which is how
# CanaryCode links refuse plain http but take a Tailscale address.
TAILSCALE = "/home/kyandesutter/.local/share/tailscale"
TAILSCALED = "%s/tailscaled --tun=userspace-networking --statedir=%s --socket=%s/tailscaled.sock --port=0 --socks5-server=127.0.0.1:1055" % (STORE, TAILSCALE, TAILSCALE)

# bash, sh and fish logins of every account, kdesutter's included. Last on PATH, so a tool someone
# installed themselves under the same name still wins.
STORE_PATH = """case ":$PATH:" in
    *:%s:*) ;;
    *) PATH=$PATH:%s ;;
esac
""" % (STORE, STORE)
STORE_PATH_FISH = "status is-login; and fish_add_path --global --append --path %s\n" % STORE

# The OOM killer took chrony on 2026-11-23 and nothing started it again, so the clock ran
# unsynced. The same guard the ssh and user@ drop-ins on this machine carry, plus a restart.
CHRONY = """[Service]
OOMScoreAdjust=-900
Restart=on-failure
RestartSec=10
"""

# The machine's hardware threads, which the CPU rules below follow.
THREADS = 16

# All accounts together leave two threads for sshd, Caddy and the containers, which run outside
# user.slice. There is no cap per account: user slices carry equal weights, so the kernel splits
# the rest among the accounts that are busy, and one working alone gets them all.
ALL_USERS_CPU = "[Slice]\nCPUQuota=%d%%\n" % ((THREADS - 2) * 100)

# cron's PAM session has no pam_systemd, so its jobs run in cron.service, not in an account's
# slice. Placed in user.slice it shares the accounts' 14 threads and memory budget, weighted as one
# more account. `at` is not installed, `systemd-run --user` lands in the account's own slice, and
# a system `systemd-run` asks polkit for an admin. systemd moves a unit to another slice only when
# it starts again.
CRON_SLICE = "[Service]\nSlice=user.slice\nMemoryLow=512M\n"

# Soft thresholds, not limits: past one the kernel reclaims that slice's memory and slows its
# allocations, and kills nothing. 75% of the 61 GB, about 46 GB, for all accounts and cron
# together, so the last 15 GB stays for the system and Kai's containers. One account alone stops
# at 50%, about 31 GB, well before the whole slice, which would slow everyone in it.
ALL_USERS_MEMORY = "[Slice]\nMemoryHigh=75%\n"
PER_USER_MEMORY = "[Slice]\nMemoryHigh=50%\n"

# What reclaim for user.slice's threshold leaves alone: Kai's account (about 17 GB in use) and
# cron (MemoryLow above). The machine's own reclaim is not bound by it, since user.slice itself
# has no protection. Kai keeps the 75% he had before the per-account 50% (his peak is 61 GB):
# nothing of his gets slower for these limits.
KAI_MEMORY = "[Slice]\nMemoryHigh=75%\nMemoryLow=16G\n"

SYSTEM = [
    file("/etc/systemd/system/chrony.service.d/oom.conf", content = CHRONY),
    file("/etc/systemd/system/user.slice.d/50-cpu.conf", content = ALL_USERS_CPU),
    file("/etc/systemd/system/user.slice.d/50-memory.conf", content = ALL_USERS_MEMORY),
    file("/etc/systemd/system/cron.service.d/50-user-slice.conf", content = CRON_SLICE),
    file("/etc/systemd/system/user-.slice.d/50-memory.conf", content = PER_USER_MEMORY),
    file("/etc/systemd/system/user-1000.slice.d/60-memory-low.conf", content = KAI_MEMORY),
    service("chrony"),
    file("/etc/profile.d/fspec-store.sh", content = STORE_PATH),
    file("/etc/fish/conf.d/fspec-store.fish", content = STORE_PATH_FISH),
    file("/etc/sudoers.d/10-fspec", content = SUDOERS, perms = "0440"),
    file("~/.ssh/authorized_keys", content = AUTHORIZED_KEYS, perms = "0600"),
    # kyandesutter's user services run with nobody logged in; members' in modules/member.star.
    file("/var/lib/systemd/linger/kyandesutter", content = ""),
]

# What kdesutter set up by hand before the spec, taken over byte for byte: each file here was
# copied from the machine and planned as newly managed with nothing else changing. A change to
# one is a change to his server, so it is his to make or to agree to.
ADOPTED = tree(["hosts/skaibox/rootfs/"])

# The Node CanaryCode pins in engines, for kyandesutter's shells and git hooks only. Members put
# the store's bin before /usr/bin, so `node`, `npm` and the rest stay out of it: the tree moves
# below the package root and only `node26` is linked.
NODE_DIST = "node-v26.14.0-linux-x64"
NODE_BIN = "/opt/fspec/current/pkgs/node/%s/bin" % NODE_DIST

# The tunnel `skai-members` (CanaryCoders account). enroll-members adds each hostname's DNS route
# from the studio, where the cloudflared login for formalsnake.dev is.
MEMBERS_TUNNEL = "tunnel: c84f9680-9dd6-4236-bfac-4c069c3932db\ncredentials-file: /run/fspec/secrets/cloudflared-members\ningress:\n" + "".join([
    "  - hostname: %s\n    service: http://127.0.0.1:%d\n" % server
    for server in public_servers()
]) + "  - service: http_status:404\n"

# cloudflared reads its config once, so the file is named after its content: a new member is a
# new path in the unit, which restarts it.
MEMBERS_TUNNEL_CONFIG = "/home/kyandesutter/.cloudflared/members-%d.yml" % abs(hash(MEMBERS_TUNNEL))

# CanaryCode's invite installer enrolls a coworker; this makes them a member (modules/enroll).
ENROLL = [
    pkg("cloudflared", source = aqua("cloudflare/cloudflared")),
    file(MEMBERS_TUNNEL_CONFIG, content = MEMBERS_TUNNEL),
    service("cloudflared-members", exec = "%s/cloudflared tunnel --no-autoupdate --config %s run" % (STORE, MEMBERS_TUNNEL_CONFIG), user = True, restart = "always", after = ["network"], description = "Cloudflare tunnel to the members' CanaryCode servers"),
    file("~/.local/bin/enroll-members", src = "modules/enroll/enroll-members", perms = "0755"),
    file("~/.local/bin/members-edit", src = "modules/enroll/members-edit", perms = "0755"),
    timer("enroll-members", exec = "/home/kyandesutter/.local/bin/enroll-members", schedule = "* * * * *", user = True, env = {"PATH": "%s:/opt/fspec/current/bin:/usr/local/bin:/usr/bin:/bin" % NODE_BIN}),
]
NODE = pkg(
    "node",
    source = url("https://nodejs.org/dist/v26.14.0/%s.tar.xz" % NODE_DIST),
    build = sh('mkdir "$FSPEC_OUT/bin" && cp -a "$FSPEC_SRC/%s" "$FSPEC_OUT/" && ln -s ../%s/bin/node "$FSPEC_OUT/bin/node26"' % (NODE_DIST, NODE_DIST)),
    bins = ["node26"],
)

COREPACK_DIR = "/opt/fspec/current/pkgs/corepack"
COREPACK = pkg(
    "corepack",
    source = url("https://registry.npmjs.org/corepack/-/corepack-0.37.0.tgz"),
    build = sh('cp -a "$FSPEC_SRC"/package/. "$FSPEC_OUT/"'),
    # An empty bins links every executable, corepack's npm, npx and pnpm shims included.
    bins = ["corepack.js"],
)

# From upstream releases into the store, never apt: a package the spec added to apt and later
# dropped would be removed under the other accounts. oras is the exception: the store pulls CI
# builds with it, so it has to be there before the store holds anything.
PACKAGES = [
    pkg("bun", version = "bun-v1.4.5", source = github("oven-sh/bun", asset = "bun-linux-x64.zip"), bins = ["bun"]),
    meshtop(),
    pkg("bat", source = aqua("sharkdp/bat")),
    pkg("lsd", source = aqua("lsd-rs/lsd")),
    pkg("direnv", source = aqua("direnv/direnv")),
    pkg("just", source = aqua("casey/just")),
    pkg("uv", version = "0.13.6", source = aqua("astral-sh/uv")),
    # /usr/bin/gh is Kai's apt package; members' git takes GitHub logins from this one.
    pkg("gh", version = "v2.107.0", source = aqua("cli/cli"), bins = ["gh"]),
    pkg(
        "tailscale",
        source = url("https://pkgs.tailscale.com/stable/tailscale_1.106.5_amd64.tgz"),
        build = sh('cp -a "$FSPEC_SRC"/*/tailscale "$FSPEC_SRC"/*/tailscaled "$FSPEC_OUT/"'),
        bins = ["tailscale", "tailscaled"],
    ),
    service("tailscaled", exec = TAILSCALED, user = True, restart = "always", after = ["network"], description = "Tailscale, userspace"),
    file("~/.local/bin/tailscale", content = '#!/bin/sh\nexec %s/tailscale --socket=%s/tailscaled.sock "$@"\n' % (STORE, TAILSCALE), perms = "0755"),
    # The studio's server (3773) is linked here as http://127.0.0.1:13773: CanaryCode links to plain
    # http only on loopback or a tailnet, and the tailnet is behind the SOCKS5 proxy.
    service(
        "studio-t3",
        exec = "/usr/bin/ssh -NT -o BatchMode=yes -o IdentityAgent=none -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -L 127.0.0.1:13773:127.0.0.1:3773 studio",
        user = True,
        restart = "always",
        after = ["network"],
        description = "Tunnel to the CanaryCode server on the studio",
        systemd = {"RestartSec": 30},
    ),
    # The release holds bun alone; bunx is the same binary under another name.
    file("~/.local/bin/bunx", mode = "link", target = STORE + "/bun"),
    NODE,
    file("~/.config/fish/conf.d/node.fish", content = "fish_add_path --path %s\n" % NODE_BIN),
    # The pnpm CanaryCode pins in packageManager. Node 26 ships no corepack and the system's is too
    # old for pnpm 12, and vite-plus's vp runs the first pnpm on PATH.
    pkg("pnpm", version = "v12.26.0", source = github("pnpm/pnpm", asset = "pnpm-linux-x64.tar.gz"), bins = ["pnpm"]),
    # Node 26 ships no corepack, so the yarn a repo pins in packageManager comes from this one.
    COREPACK,
    file("~/.local/bin/yarn", content = '#!/bin/sh\nexec %s/node %s/dist/corepack.js yarn "$@"\n' % (NODE_BIN, COREPACK_DIR), perms = "0755"),
    # Sourced by vite-plus's git hook runner (.vite-hooks/_/h), which reads no shell profile.
    file("~/.config/vite-plus/hooks-init.sh", content = 'export PATH="%s:$PATH"\n' % NODE_BIN),
    # kyandesutter's own, beside the members' (modules/member.star, CLI_OFFSET).
    cli_service_port(3775),
]

# CanaryCode's CanaryLLM key, for kyandesutter's server through the fish export. Members' are in
# modules/member.star. The KangaPlanner token is read from its file by the kangaplanner-api skill,
# Poke's key by poke-me (modules/t3code).
SECRETS = linux_secrets(only = ["canarycode-canaryllm", "kangaplanner-api-token", "poke-api-key", "cloudflared-members", "bluebubbles"])

skaibox = host(
    name = "skaibox",
    platform = "x86_64-linux",
    system = ubuntu(packages = ["oras"]),
    ssh = "skaibox",
    users = [
        # First, so the host's own home files are his.
        user("kyandesutter", uid = 1001, shell = "fish", groups = ["sudo"]),
        user("kdesutter", uid = 1000, shell = "fish", groups = ["sudo", "docker"]),
    ] + member_users("skaibox", "x86_64-linux"),
    modules = [fspec, SYSTEM, ENROLL, ADOPTED, PACKAGES, messages_mcp(), docker, browser_sandbox, claude_login_files, SECRETS, members, agent_config, agent_clis, apps, home(desktop = False)],
)
