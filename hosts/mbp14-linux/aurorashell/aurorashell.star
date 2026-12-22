load("//lib/units.star", "oneshot")

UUID = "aurora-shell@luminusos.github.io"
VERSION = "51.1"
REPLACED = ["appindicatorsupport@rgcjonas.gmail.com", "clipboard-indicator@tudmotu.com", "dash-to-dock@micxgx.gmail.com"]

# Its style repaints the shell's own panel, switchers and OSD in fixed greys, over Flexoki.
# Those rules go, and the greys left in its own widgets become Flexoki's.
STYLE = " ".join([
    "sed -i",
    "-e '/^#panel {$/,/^#dash \\.dash-background {$/{/^#dash /!d}'",
    "-e '/^\\.switcher-list,$/,/^\\.aurora-bt-menu /{/^\\.aurora-bt-menu /!d}'",
    "-e 's/#303030/#1c1b1a/g; s/#fafafb/#cecdc3/g; s/#3584e4/#4385be/g'",
    "stylesheet-dark.css",
])

# The dock's edge barrier. The class field declared for its position is initialised after _init and
# wipes it, so a dock on the right got the bottom's barrier, which held the pointer between the two
# displays. The right's own barrier faces outwards, where it never feels a push.
BARRIER = " ".join([
    "sed -i",
    "-e '/^    _position;$/d'",
    "-e 's/x\\([12]\\): right,/x\\1: right - 1,/; s/BarrierDirection\\.POSITIVE_X/BarrierDirection.NEGATIVE_X/'",
    "dock/hotArea.js",
])

# Its modules and the clipboard history's key are set in flexoki/files/dconf.ini.
AURORA_SHELL = [
    pkg(
        "aurora-shell",
        source = url("https://github.com/luminusOS/aurora-shell/releases/download/v%s/aurora-shell%%40luminusos.github.io.shell-extension.zip" % VERSION),
        build = ["sh", "-c", 'cp -r "$FSPEC_SRC/." "$FSPEC_OUT/" && cd "$FSPEC_OUT" && glib-compile-schemas schemas && ' + STYLE + " && " + BARRIER],
        share = {"gnome-shell/extensions/" + UUID: "."},
    ),
    # It and AppIndicator serve the tray on one bus name, so AppIndicator lets go of it first. The
    # shell only knows an extension that was there at login, and until then the old ones stay.
    oneshot(
        "aurora-shell",
        "/usr/bin/sh -c 'gnome-extensions info %s && { %s; gnome-extensions enable %s; }'" % (
            UUID,
            "; ".join(["gnome-extensions disable " + e for e in REPLACED]),
            UUID,
        ),
        "Enable the Aurora Shell extension in place of the tray, clipboard and dock ones",
        user = True,
        remain = False,
        unit = {"After": "graphical-session.target", "PartOf": "graphical-session.target", "RefuseManualStart": True},
        install = {"WantedBy": "graphical-session.target"},
    ),
]
