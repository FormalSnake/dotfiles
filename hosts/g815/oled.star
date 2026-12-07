load("//lib/paths.star", "LIBEXEC")
load("//lib/units.star", "gui")

# The desk monitor is a QD-OLED, so a static desktop left idle burns in. The shell's screensaver
# takes over at 10 minutes (screensaver.timeoutSeconds); at 15 every other output powers off
# through wlr-output-power-management and comes back on input. An idle inhibitor (a fullscreen
# video or game) holds both off.
# The QD-OLED (HDMI-A-1) stays on its screensaver: woken from standby it raises its hotplugs
# before its HDMI 2.1 side is ready, nvidia-modeset's FRL training fails, and the connector keeps
# only TMDS modes, 120 Hz at 1440p instead of 240, until the next reboot.
OLED = [
    gui(
        "oled-idle-off",
        "/usr/bin/swayidle -w timeout 900 %s/outputs-off-but-oled resume \"/usr/bin/wlopm --on '*'\"" % LIBEXEC,
        "Power the g815's outputs but the QD-OLED off after 15 idle minutes",
        restart = "on_failure",
        RestartSec = 5,
    ),
    # Run by hand to check HDR on the monitor: PQ/BT.2020 patterns through mpv.
    file("~/.local/bin/hdr-test", src = "hosts/g815/hdr-test", perms = "0755"),
]
