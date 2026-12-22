load("//lib/tree.star", "tree")
load("//lib/units.star", "oneshot")

EXTENSION = "even-scroll@mbp14-linux"

# One trackpad feel in every app: GTK's, since GTK has no setting for its speed or its decay.
SCROLL = tree(["hosts/mbp14-linux/scroll/rootfs/"]) + tree(["hosts/mbp14-linux/scroll/home/"], dest = "~/") + [
    # The shell only knows an extension that was there at login, so this works from the next one on.
    oneshot(
        "even-scroll",
        "/usr/bin/gnome-extensions enable " + EXTENSION,
        "Enable the Even Scroll shell extension",
        user = True,
        remain = False,
        unit = {"After": "graphical-session.target", "PartOf": "graphical-session.target"},
        install = {"WantedBy": "graphical-session.target"},
    ),
]
