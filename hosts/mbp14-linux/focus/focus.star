load("//lib/paths.star", "STORE")
load("//lib/units.star", "gui", "oneshot")

UUID = "aurora-focus@axxzywastaken.github.io"

# systemd gives an app cpu.weight and cpu.uclamp.max only when it, or a neighbour, asks for CPU
# control. 100 is the default weight.
CPU_CONTROL = [
    file("~/.config/systemd/user/%s-.%s.d/aurora-focus.conf" % (prefix, kind), content = "[%s]\nCPUWeight=100\n" % kind.capitalize())
    for prefix in ["app", "dbus"]
    for kind in ["scope", "service"]
]

# Keeps apps with no window on screen on the efficiency cores. GNOME reports no window pids, so
# the daemon gets them from its extension.
FOCUS = CPU_CONTROL + [
    pkg(
        "aurora-focus",
        source = git("https://github.com/AxxzyWasTaken/aurora-focus", rev = "bd21aa4e5923f03b774c571e0cb3f7a09494ab6f"),
        # The script imports backends/ from its own directory.
        build = ["sh", "-c", 'install -Dm755 "$FSPEC_SRC/aurora-focus" "$FSPEC_OUT/bin/aurora-focus" && install -Dm644 -t "$FSPEC_OUT/bin/backends" "$FSPEC_SRC"/backends/*.py "$FSPEC_SRC/backends/kwin.js" && cp -r "$FSPEC_SRC/gnome-extension" "$FSPEC_OUT/extension"'],
        bins = ["aurora-focus"],
        share = {"gnome-shell/extensions/" + UUID: "extension"},
    ),
    gui(
        "aurora-focus",
        STORE + "/aurora-focus run",
        "Keep apps that are not on screen on the efficiency cores",
        restart = "always",
        RestartSec = 2,
        TimeoutStopSec = 5,
        # Runs after every kind of exit, SIGKILL included, so nothing stays capped.
        ExecStopPost = STORE + "/aurora-focus reset",
        # Outside app.slice, so it never lands under its own caps.
        Slice = "session.slice",
        NoNewPrivileges = True,
    ),
    # The shell only knows an extension that was there at login.
    oneshot(
        "aurora-focus-extension",
        "/usr/bin/gnome-extensions enable " + UUID,
        "Enable the Aurora Focus shell extension",
        user = True,
        remain = False,
        unit = {"After": "graphical-session.target", "PartOf": "graphical-session.target", "RefuseManualStart": True},
        install = {"WantedBy": "graphical-session.target"},
    ),
]
