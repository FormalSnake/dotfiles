load("//lib/launchd.star", "logs", "path_of")
load("//lib/paths.star", "brew_of", "home_of")

# One Claude login for the mbp14 and the studio: sign in on the mbp14, in its own browser, and
# the studio follows. Both ways, the newer token winning, because a refresh on either Mac
# replaces the token the other one holds. The studio's keychain is locked to an ssh session, so
# its own agent mirrors it into files the mbp14 reads and writes over ssh.
PEER = "studio"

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
    """The far side: its keychain and the files, kept the same."""
    watched = home_of(host) + "/.local/state/claude-login-sync"
    return [file("~/.local/state/claude-login-sync/.keep", mode = "seed", content = "")] + _sync(host, "mirror", {"StartInterval": 300, "WatchPaths": [watched]})

def claude_login_peer(host):
    """The Mac someone signs in on."""
    return _sync(host, "peer " + PEER, {"StartInterval": 120})
