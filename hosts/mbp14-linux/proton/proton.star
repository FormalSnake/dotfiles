load("//lib/units.star", "oneshot")

NAME = "Aurora-Proton11-9-19.shared-images"
SOURCE = "/usr/local/share/aurora-proton/" + NAME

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
    oneshot("aurora-proton-prepare", "/usr/bin/python3 %s/prepare-proton.py %s" % (SOURCE, SOURCE), "Prepare the patched Aurora Proton", user = True, install = {"WantedBy": "default.target"}),
    # Steam's launcher prepares the packaged tool only when this is unset.
    file("~/.config/environment.d/50-proton.conf", content = "STEAM_EXTRA_COMPAT_TOOLS_PATHS=${HOME}/.local/share/aurora-proton/%s\n" % NAME),
    file("~/.config/protonfixes/localfixes/12210.py", src = "hosts/mbp14-linux/proton/12210.py"),
]
