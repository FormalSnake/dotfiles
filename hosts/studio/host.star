load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//lib/paths.star", "BREW_PREFIX", "STORE", "USER")
load("//hosts/studio/services.star", "SERVICES")
load("//modules/agent_config.star", "agent_config")
load("//modules/apps.star", "apps")
load("//modules/claude-login/claude-login.star", "claude_login_mirror")
load("//modules/darwin/darwin.star", "mac_secrets")
load("//modules/darwin/spotlight.star", "spotlight")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/home/home.star", "home")
load("//modules/secrets.star", "canarycode_key")
load("//modules/t3code/t3code.star", "mac_server")
load("//modules/tools.star", "tools")

# The Mac Studio in the office, a dev server several people share, each in an account and a
# desktop session of their own. The machine is kdesutter's: that account is not in `users`, so
# nothing here lands in it, and what it owns stays as it is. That is why Homebrew is a second one
# under BREW, sshd keeps its own config and the Mac keeps its name.

BREW = BREW_PREFIX["studio"]

# Applies go through sudo without a password, and nothing else does.
SUDOERS = """kyandesutter ALL=(root) NOPASSWD:SETENV: /usr/local/bin/fspec
# What a controller runs to put a newer engine in place before an apply.
kyandesutter ALL=(root) NOPASSWD: /bin/mkdir -p /usr/local/bin, /usr/bin/install -m 0755 * /usr/local/bin/fspec
"""

SYSTEM = [
    file("/etc/sudoers.d/10-fspec", content = SUDOERS, perms = "0440"),
    file("~/.ssh/authorized_keys", content = AUTHORIZED_KEYS, perms = "0600"),
]

# The apps already in /Applications came from the other Homebrew, and a cask of the same app
# fails on them.
CASKS = ["helium-browser"]

PACKAGES = [pkg(n, source = brew(cask = True)) for n in CASKS] + [
    pkg("meshtop", source = git("https://github.com/FormalSnake/meshtop", rev = "771a69e622272c4cda5934d02c18379f278b4acf")),
    # gog, how agents send mail from Gmail. Its tokens sit in the file keyring, which needs
    # GOG_KEYRING_PASSWORD (~/.claude/secrets/gog-keyring-password), so it works without a login keychain.
    pkg("gogcli", source = brew()),
    # The pod in /usr/local/bin is 1.11.3, too old for the Expo podspecs of the iOS dev client.
    pkg("cocoapods", source = brew()),
    # FormalShell's rig scripts time their ssh waits with `timeout`.
    pkg("coreutils", source = brew()),
]

# kyandesutter's is 3773 (modules/t3code).
T3_PORTS = {"alejandro": 3774}

# Accounts whose server answers on the office LAN, for a laptop that connects without a tunnel.
T3_LAN = ["alejandro"]

MEMBER_KEYS = {
    "alejandro": "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA84rbI1A77I3JAM4MWpka6CE2TexHGo7XwLEfpXn+qR ale@MacBook-Air-de-Alejandro.local\n",
}

# CanaryCode's CanaryLLM key for each member's T3 Code server, exported from its zsh profile.
# kyandesutter's comes from the fish export in mac_secrets.
CANARYCODE_KEYS = {u: canarycode_key("/var/run/fspec/secrets", u, "staff", ["~/.config/age/keys.txt"]) for u in T3_PORTS}

def member(host):
    """What every account but the first gets: the tools on PATH, and its own `fspec app` list."""
    path = 'export PATH="$HOME/.local/bin:%s:%s/bin:%s/sbin:$PATH"\n' % (STORE, BREW, BREW)
    path += CANARYCODE_KEYS[host.user.name].export
    keys = file("~/.ssh/authorized_keys", content = MEMBER_KEYS[host.user.name], perms = "0600")
    return [file("~/.zprofile", content = path), keys] + apps(host) + mac_server(host, host.user.home, T3_PORTS[host.user.name], "/bin/zsh", lan = host.user.name in T3_LAN)

studio = host(
    name = "studio",
    platform = "aarch64-darwin",
    ssh = "studio",
    brew_user = "brew",
    brew_prefix = BREW,
    users = [
        user("kyandesutter", uid = 502, shell = BREW + "/bin/fish"),
        user("brew", full_name = "Homebrew", admin = True),
        # Remote Login here admits admins only, and com.apple.access_ssh is how anyone else gets in.
        user("alejandro", full_name = "Alejandro", admin = False, groups = ["com.apple.access_ssh"], modules = [member]),
    ],
    modules = [fspec, SYSTEM, mac_secrets, [k.secret for k in CANARYCODE_KEYS.values()], spotlight, tools, apps, PACKAGES, home(), fastfetch, SERVICES, claude_login_mirror, agent_config],
)
