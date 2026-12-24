load("//lib/units.star", "oneshot")

NAME = "Aurora-Proton11-9-19.shared-images"
SOURCE = "/usr/local/share/aurora-proton/" + NAME
DRIVER = "driver-2ab6c2b1292.lazy-twins"

# The x86 files are the ones in FEX's guest image: without them x86 Linux games find no driver.
STEAM = """#!/bin/sh
driver="$HOME/.local/share/aurora-proton/driver/aurora_icd.json"
icd=/usr/share/vulkan/icd.d
[ -f "$driver" ] && export VK_DRIVER_FILES="$driver:$icd/aurora_icd.x86_64.json:$icd/aurora_icd.i686.json"
exec /usr/bin/steam "$@"
"""

# /usr/bin/aurora-play sets its launcher to /usr/bin/steam.
PLAY = """#!/bin/sh
export AURORA_STEAM_LAUNCHER="$HOME/.local/bin/steam"
exec /usr/lib/aurora-steam-native/bin/aurora-play "$@"
"""

# aurora-proton 11.9-19 with three patches that are open upstream: aurora-silicon/fex#364 and
# aurora-silicon/aurora-steam-native#81 and #82. GTA IV loads in 27 seconds instead of 71 and
# its Rockstar launcher no longer fills the memory. Drop the package, the variable and the service when
# aurora-proton ships them. A changed build needs a new name: the tool in ~/.local/share is made once.
PROTON = [
    pkg(
        "aurora-proton-patched",
        source = url("https://github.com/FormalSnake/aurora-steam-native/releases/download/11.9-19.shared-images/%s.tar.xz" % NAME),
        share = {"aurora-proton/" + NAME: NAME},
    ),
    # vulkan-aurora 27.0.0_devel.202612221818.2ab6c2b1292-1 with aurora-silicon/mesa#3866. Without it the
    # driver compiles a second copy of every shader while a frame waits for the screen, and a game
    # without Steam's precompiled shaders freezes as it loads. ~/.local/bin/steam gives it to Steam. Drop
    # it and both launchers when the installed vulkan-aurora is built from cecd56c6c1c or later.
    pkg(
        "aurora-proton-driver",
        source = url("https://github.com/FormalSnake/mesa/releases/download/2ab6c2b1292.lazy-twins/aurora-proton-driver.tar.xz"),
        share = {"aurora-proton/" + DRIVER: "aurora-proton-driver"},
    ),
    oneshot(
        "aurora-proton-prepare",
        "/usr/bin/python3 %s/prepare-proton.py %s" % (SOURCE, SOURCE),
        "Prepare the patched Aurora Proton",
        user = True,
        install = {"WantedBy": "default.target"},
        # The games' container sees the home directory, not the store. The version in the path restarts
        # the service, and so copies the driver, when it changes.
        ExecStartPost = "/usr/bin/install -Dm644 -t %%h/.local/share/aurora-proton/driver /usr/local/share/aurora-proton/%s/libvulkan_aurora.so /usr/local/share/aurora-proton/%s/aurora_icd.json" % (DRIVER, DRIVER),
    ),
    # Steam's launcher prepares the packaged tool only when this is unset.
    file("~/.config/environment.d/50-proton.conf", content = "STEAM_EXTRA_COMPAT_TOOLS_PATHS=${HOME}/.local/share/aurora-proton/%s\n" % NAME),
    # Steam and its games need the same driver: compiled shaders are kept per driver, so Steam's shader
    # step would otherwise fill a cache no game reads. Steam's container passes the driver on.
    file("~/.local/bin/steam", content = STEAM, perms = "0755"),
    file("~/.local/bin/aurora-play", content = PLAY, perms = "0755"),
    file("~/.config/protonfixes/localfixes/12210.py", src = "hosts/mbp14-linux/proton/12210.py"),
]
