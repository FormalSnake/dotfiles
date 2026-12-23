load("//lib/units.star", "oneshot")

UUID = "now-playing@formalsnake.dev"
VERSION = "1.0.1"

# Kopuz and Cider get likes, shuffle and repeat through their own APIs.
NOW_PLAYING = [
    pkg(
        "now-playing",
        source = url("https://github.com/FormalSnake/gnome-now-playing/releases/download/v%s/now-playing%%40formalsnake.dev.shell-extension.zip" % VERSION),
        share = {"gnome-shell/extensions/" + UUID: "."},
    ),
    # The shell only knows an extension that was there at login.
    oneshot(
        "now-playing",
        "/usr/bin/gnome-extensions enable " + UUID,
        "Enable the Now Playing shell extension",
        user = True,
        remain = False,
        unit = {"After": "graphical-session.target", "PartOf": "graphical-session.target", "RefuseManualStart": True},
        install = {"WantedBy": "graphical-session.target"},
    ),
]
