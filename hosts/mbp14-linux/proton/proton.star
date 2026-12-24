load("//lib/units.star", "oneshot")

NAME = "Aurora-Proton11-9-19.shared-images"
SOURCE = "/usr/local/share/aurora-proton/" + NAME
DRIVER = "driver-2ab6c2b1292.lazy-twins"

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
    # without Steam's precompiled shaders freezes as it loads. default.py gives it to every game Proton
    # runs. Drop both when the installed vulkan-aurora is built from cecd56c6c1c or later.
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
    file("~/.config/protonfixes/localfixes/default.py", src = "hosts/mbp14-linux/proton/default.py"),
    file("~/.config/protonfixes/localfixes/12210.py", src = "hosts/mbp14-linux/proton/12210.py"),
]
