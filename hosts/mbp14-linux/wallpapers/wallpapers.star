load("//lib/paths.star", "BIN")
load("//lib/units.star", "oneshot")

# A path unit does not look into subfolders, so each one is named.
PATH_UNIT = """[Unit]
Description=List new wallpapers in GNOME Settings

[Path]
PathChanged=%h/Pictures/Wallpapers
PathChanged=%h/Pictures/Wallpapers/dark
PathChanged=%h/Pictures/Wallpapers/light
PathChanged=%h/Pictures/Wallpapers/originals
Unit=fspec-gnome-wallpapers.service

[Install]
WantedBy=default.target
"""

GNOME_WALLPAPERS = [
    file("~/.local/bin/gnome-wallpapers", src = "hosts/mbp14-linux/wallpapers/gnome-wallpapers", perms = "0755"),
    oneshot("gnome-wallpapers", BIN + "/gnome-wallpapers", "List ~/Pictures/Wallpapers in GNOME Settings", user = True, remain = False, install = {"WantedBy": "default.target"}),
    file("~/.config/systemd/user/gnome-wallpapers.path", content = PATH_UNIT),
    service("gnome-wallpapers.path", user = True),
]
