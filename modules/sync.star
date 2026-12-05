load("//lib/launchd.star", "agent", "home_of")

# The wallpaper folder, which `fspec sync` keeps between the g815 and the mbp14.

PEERS = ["g815", "mbp14"]

def _wallpaper_folder():
    return sync(
        "wallpapers",
        peers = PEERS,
        paths = ["~/Pictures/Wallpapers/"],
    )

def sync_items():
    return [_wallpaper_folder()]

def wallpaper_sync(host):
    """The folder, kept current by a watcher: for a Mac."""
    spec = "%s/.config/formalspec/spec.star" % home_of(host)
    return [
        _wallpaper_folder(),
        agent("wallpaper-sync", "/usr/local/bin/fspec --spec %s sync wallpapers --watch 300" % spec, ThrottleInterval = 60),
    ]
