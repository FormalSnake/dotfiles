load("//lib/launchd.star", "logs", "path_of")
load("//lib/paths.star", "brew_of", "home_of")

# One Claude and Codex login for the mbp14 and the servers: sign in on any of them and the others
# follow. Both ways, the newer login winning, because a refresh on any host replaces the token the
# others hold. The studio's keychain is locked without a GUI login, so its .credentials.json files
# are what Claude Code falls back to there; the skaibox has no keychain and reads only the files.
# Codex keeps ~/.codex/auth.json on every host. The two servers sync each other directly the
# moment a login file changes, so a refresh on one reaches the other with no laptop awake.
# The servers also share wrangler's logins, one file per auth profile: default is the CanaryCoders
# account, kangacoders the KangaCoders one.
PEERS = ["studio", "skaibox"]
FILES = [".claude/.credentials.json", ".claude-pulse/.credentials.json", ".codex/auth.json"]
WRANGLER_PROFILES = ["default", "kangacoders"]

def _wrangler(dir):
    return ["%s/%s.toml" % (dir, p) for p in WRANGLER_PROFILES]

def _watched(host, wrangler = False):
    files = FILES + (_wrangler("Library/Preferences/.wrangler/config") if wrangler else [])
    return ["%s/%s" % (home_of(host), f) for f in files]

def _sync(host, args, launchd = {}, systemd = {}):
    home = home_of(host)
    return [
        file("~/.local/bin/claude-login-sync", src = "modules/claude-login/claude-login-sync", perms = "0755"),
        # Codex's default, pinned: in the keychain the login would be out of the script's reach.
        file("~/.codex/config.toml", mode = "patch", owns = {"cli_auth_credentials_store": "file"}),
        service(
            "claude-login-sync",
            exec = "%s/.local/bin/claude-login-sync %s" % (home, args),
            user = True,
            env = {"PATH": path_of(home, brew_of(host))},
            launchd = logs("claude-login-sync", launchd, home) if host.platform.is_darwin else {},
            systemd = systemd,
        ),
    ]

def claude_login_mirror(host):
    """The studio: its keychain and the files, kept the same while it has a GUI login, and the files
    with the skaibox's."""
    return _sync(host, "mirror skaibox", launchd = {"StartInterval": 60, "WatchPaths": _watched(host, wrangler = True)})

def claude_login_peer(host):
    """The Mac someone signs in on."""
    return _sync(host, "peer " + " ".join(PEERS), launchd = {"StartInterval": 120, "WatchPaths": _watched(host)})

# The skaibox's run starts when a login file changes, and every minute for what the studio
# changed while this host could not see it.
PATH_UNIT = """[Unit]
Description=claude-login-sync when a login file changes

[Path]
%s
Unit=fspec-claude-login-sync.service

[Install]
WantedBy=default.target
""" % "\n".join(["PathChanged=%h/" + f for f in FILES + _wrangler(".config/.wrangler/config")])

TIMER_UNIT = """[Unit]
Description=claude-login-sync every minute

[Timer]
OnBootSec=1min
OnUnitInactiveSec=1min
AccuracySec=1s
Unit=fspec-claude-login-sync.service

[Install]
WantedBy=timers.target
"""

def claude_login_files(host):
    """The skaibox: its files with the studio's."""
    return _sync(host, "files studio", systemd = {"Type": "oneshot"}) + [
        file("~/.config/systemd/user/claude-login-sync.path", content = PATH_UNIT),
        file("~/.config/systemd/user/claude-login-sync.timer", content = TIMER_UNIT),
        service("claude-login-sync.path", user = True),
        service("claude-login-sync.timer", user = True),
    ]
