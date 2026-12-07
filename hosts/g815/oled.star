load("//lib/units.star", "gui")

# The desk monitor is a QD-OLED, so a static desktop left idle burns in. The shell's screensaver
# takes over at 10 minutes (screensaver.timeoutSeconds); at 15 every output powers off through
# wlr-output-power-management and comes back on input. An idle inhibitor (a fullscreen video or
# game) holds both off.
OLED = [
    gui(
        "oled-idle-off",
        "/usr/bin/swayidle -w timeout 900 \"/usr/bin/wlopm --off '*'\" resume \"/usr/bin/wlopm --on '*'\"",
        "Power the g815's outputs off after 15 idle minutes",
        restart = "on_failure",
        RestartSec = 5,
    ),
    # Run by hand to check HDR on the monitor: PQ/BT.2020 patterns through mpv.
    file("~/.local/bin/hdr-test", src = "hosts/g815/hdr-test", perms = "0755"),
]
