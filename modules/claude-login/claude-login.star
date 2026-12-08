load("//lib/launchd.star", "logs", "path_of")
load("//lib/paths.star", "brew_of", "home_of")

# One Claude login for the mbp14 and the studio: sign in on the mbp14, in its own browser, and
# the studio follows. Both ways, the newer token winning, because a refresh on either Mac
# replaces the token the other one holds. The studio's keychain is locked without a GUI login,
# so the mbp14 writes each profile's .credentials.json there, which Claude Code falls back to.
PEER = "studio"
PROFILES = [".claude", ".claude-pulse"]

def _sync(host, args, launchd):
    home = home_of(host)
    return [
        file("~/.local/bin/claude-login-sync", src = "modules/claude-login/claude-login-sync", perms = "0755"),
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
    return _sync(host, "peer " + PEER, {"StartInterval": 120})
