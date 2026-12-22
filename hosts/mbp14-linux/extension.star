load("//lib/units.star", "oneshot")

def shell_extension(name, title):
    """Enables `<name>@mbp14-linux`. The shell only knows an extension that was there at login, so a
    new one works from the next login on."""
    return oneshot(
        name,
        "/usr/bin/gnome-extensions enable %s@mbp14-linux" % name,
        "Enable the %s shell extension" % title,
        user = True,
        remain = False,
        unit = {"After": "graphical-session.target", "PartOf": "graphical-session.target"},
        install = {"WantedBy": "graphical-session.target"},
    )
