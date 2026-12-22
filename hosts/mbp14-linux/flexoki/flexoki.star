load("//lib/paths.star", "BIN", "HOME")
load("//lib/tree.star", "tree")
load("//lib/units.star", "oneshot")
load("//modules/linux/store.star", "BIBATA", "COLLOID")

USER_THEME = "user-theme@gnome-shell-extensions.gcampax.github.com"

# Flexoki Dark in GNOME, GTK and the terminal tools. home/ is written by ./render.
FLEXOKI = tree(["hosts/mbp14-linux/flexoki/home/"], dest = "~/") + [
    BIBATA,
    COLLOID,
    # Sunbird applies a theme only from a plugin.
    file(
        "~/.local/share/discord-phoenix/sunbird/plugins/matugen-theme.js",
        src = "modules/linux/home/.local/share/discord-phoenix/sunbird/plugins/matugen-theme.js",
    ),
    file("~/.config/fspec/dconf.ini", src = "hosts/mbp14-linux/flexoki/files/dconf.ini"),
    file("~/.config/environment.d/10-cursor.conf", src = "hosts/mbp14-linux/flexoki/files/cursor.conf"),
    file("~/.local/bin/flexoki-shell", src = "hosts/mbp14-linux/flexoki/files/flexoki-shell", perms = "0755"),
    oneshot(
        "flexoki-settings",
        "/usr/bin/sh -c '%s/flexoki-shell && dconf load / < %s/.config/fspec/dconf.ini'" % (BIN, HOME),
        "Recolour GNOME Shell and set its fonts, icons and cursor",
        user = True,
        remain = False,
        unit = {"Before": "graphical-session-pre.target"},
        install = {"WantedBy": "graphical-session-pre.target"},
    ),
    # The shell only knows an extension that was there at login, so this works from the next one on.
    oneshot(
        "flexoki-shell-theme",
        "/usr/bin/gnome-extensions enable " + USER_THEME,
        "Enable the User Themes shell extension",
        user = True,
        remain = False,
        unit = {"After": "graphical-session.target", "PartOf": "graphical-session.target", "RefuseManualStart": True},
        install = {"WantedBy": "graphical-session.target"},
    ),
]
