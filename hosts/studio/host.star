load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//lib/paths.star", "BREW_PREFIX")
load("//hosts/studio/petrel.star", "PETREL")
load("//hosts/studio/services.star", "SERVICES")
load("//modules/agent_config.star", "agent_config")
load("//modules/apps.star", "apps")
load("//modules/claude-login/claude-login.star", "claude_login_mirror")
load("//modules/darwin/darwin.star", "mac_secrets")
load("//modules/darwin/remote_management.star", "remote_management")
load("//modules/darwin/spotlight.star", "spotlight")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/home/home.star", "home")
load("//modules/member.star", "member_users", "members")
load("//modules/my_apps.star", "meshtop")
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
# The root half of adding a member (modules/enroll).
kyandesutter ALL=(root) NOPASSWD: /usr/local/libexec/member-add
"""

SYSTEM = [
    file("/etc/sudoers.d/10-fspec", content = SUDOERS, perms = "0440"),
    file("~/.ssh/authorized_keys", content = AUTHORIZED_KEYS, perms = "0600"),
    # Where builds sent over from the skaibox go: the external SSD, since the internal disk is
    # nearly full. The link keeps the space in the volume's name out of build paths.
    file("~/build-ext", mode = "link", target = "/Volumes/Kyan Drive/build"),
    # CanaryCode's device service has /opt/homebrew/bin before the spec's Homebrew, and the ffmpeg
    # there lost its x265 library. ~/.local/bin comes before both.
    file("~/.local/bin/ffmpeg", mode = "link", target = BREW + "/bin/ffmpeg"),
    # The idle screen saver starts after 20 minutes unless its per-host idleTime says otherwise,
    # and its lock shield covers the console session, hiding the permission prompts and System
    # Settings panes that agents and Screen Sharing visitors need to reach. The display stays
    # awake too.
    defaults("com.apple.screensaver", "idleTime", 0, current_host = True),
    setting("pmset", "displaysleep", 0),
    # Messages came in minutes late: apsd stretches the pause between its pings to Apple until the
    # office router has dropped the idle connection. This caps the pause in seconds, for every account.
    # apsd reads it when it starts, and can only read the global domain and its own.
    defaults("NSGlobalDomain", "PCForceDemoMaxHBI", 240, system = True),
]

# The apps already in /Applications came from the other Homebrew, and a cask of the same app
# fails on them.
CASKS = ["helium-browser"]

PACKAGES = [pkg(n, source = brew(cask = True)) for n in CASKS] + [
    # /Applications is shared here, so the helper app stays in the package.
    meshtop(mac = True),
    # gog, how agents send mail from Gmail. Its tokens sit in the file keyring, which needs
    # GOG_KEYRING_PASSWORD (~/.claude/secrets/gog-keyring-password), so it works without a login keychain.
    pkg("gogcli", source = brew()),
    # The pod in /usr/local/bin is 1.11.3, too old for the Expo podspecs of the iOS dev client.
    pkg("cocoapods", source = brew()),
    # FormalShell's rig scripts time their ssh waits with `timeout`.
    pkg("coreutils", source = brew()),
    # CanaryCode streams Android emulators with it (libx264).
    pkg("ffmpeg", source = brew()),
]

studio = host(
    name = "studio",
    platform = "aarch64-darwin",
    ssh = "studio",
    brew_user = "brew",
    brew_prefix = BREW,
    users = [
        user("kyandesutter", uid = 502, shell = BREW + "/bin/fish"),
        user("brew", full_name = "Homebrew", admin = True),
    ] + member_users("studio", "aarch64-darwin"),
    modules = [fspec, SYSTEM, mac_secrets, members, remote_management, spotlight, tools, apps, PACKAGES, home(), fastfetch, SERVICES, PETREL, claude_login_mirror, agent_config],
)
