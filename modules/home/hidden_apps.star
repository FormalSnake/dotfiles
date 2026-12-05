# Launcher entries the distro patterns pull in that nothing here asked for.
HIDDEN = [
    "kdesystemsettings", "org.opensuse.YaST", "org.opensuse.yast.Packager", "ipython-3.13", "jupyterlab",
    "jupyter-nbclassic", "jupyter-notebook", "org.alacritty.Alacritty", "org.gnome.Evince",
    "org.gnome.ColorProfileViewer", "uuctl", "winetricks",
]

def hide_app(id):
    return file("~/.local/share/applications/%s.desktop" % id, content = "[Desktop Entry]\nType=Application\nName=%s\nHidden=true\n" % id)

HIDDEN_APPS = [hide_app(id) for id in HIDDEN]
