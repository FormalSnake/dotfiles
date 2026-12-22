load("//lib/launchd.star", "agent")
load("//lib/paths.star", "home_of")

# The wallpaper folder, which `fspec sync` keeps between the g815 and the mbp14's two systems. Those
# two are never up together, so what one gets reaches the other through the g815.

PEERS = ["g815", "mbp14", "mbp14-linux"]

def _wallpaper_folder():
    return sync(
        "wallpapers",
        peers = PEERS,
        paths = ["~/Pictures/Wallpapers/"],
    )

def sync_items():
    return [_wallpaper_folder()]

def wallpaper_sync(host):
    """The folder, kept current by a watcher."""
    checkout = "%s/.config/formalspec" % home_of(host)
    spec = checkout + "/spec.star"
    if host.platform.is_linux:
        # The watcher reads the item from the checkout, so a machine without one gets it first.
        return [
            _wallpaper_folder(),
            service(
                "wallpaper-sync",
                exec = "/opt/fspec/current/bin/fspec --spec %s sync wallpapers --watch 300" % spec,
                user = True,
                restart = "always",
                description = "Keep the wallpaper folder in step with the other machines",
                systemd = {
                    "RestartSec": 60,
                    "ExecStartPre": [
                        "/usr/bin/sh -c 'test -e %s || git clone https://github.com/FormalSnake/dotfiles.git %s'" % (spec, checkout),
                        "-/usr/bin/git -C %s pull --ff-only" % checkout,
                    ],
                },
            ),
        ]
    return [
        _wallpaper_folder(),
        agent("wallpaper-sync", "/usr/local/bin/fspec --spec %s sync wallpapers --watch 300" % spec, ThrottleInterval = 60),
    ]
