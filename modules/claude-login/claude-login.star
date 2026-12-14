load("//lib/launchd.star", "logs", "path_of")
load("//lib/paths.star", "brew_of", "home_of")

# One Claude login for the mbp14 and the servers: sign in on the mbp14, in its own browser, and
# the others follow. Both ways, the newer token winning, because a refresh on any host replaces
# the token the others hold. The studio's keychain is locked without a GUI login, so the mbp14
# writes each profile's .credentials.json there, which Claude Code falls back to. The skaibox
# has no keychain and reads only the file.
# The Codex login rides along: ~/.codex/auth.json, the same on every host.
PEERS = ["studio", "skaibox"]
PROFILES = [".claude", ".claude-pulse"]

def _sync(host, args, launchd):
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
            launchd = logs("claude-login-sync", launchd, home),
        ),
    ]

def claude_login_mirror(host):
    """The far side: its keychain and the files, kept the same while it has a GUI login."""
    watched = ["%s/%s/.credentials.json" % (home_of(host), p) for p in PROFILES]
    return _sync(host, "mirror", {"StartInterval": 300, "WatchPaths": watched})

def claude_login_peer(host):
    """The Mac someone signs in on."""
    return _sync(host, "peer " + " ".join(PEERS), {"StartInterval": 120})
