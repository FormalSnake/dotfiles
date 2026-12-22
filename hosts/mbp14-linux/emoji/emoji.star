load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")
load("//lib/units.star", "gui")

# Super+. opens it; the key is in flexoki/files/dconf.ini. Smile takes over a second to start, so it
# starts hidden with the session and only shows its window on the key. Closing that window ends it.
EMOJI = [
    pkg("smile", source = flatpak("it.mijorus.smile")),
] + tree(["hosts/mbp14-linux/emoji/home/"], dest = "~/") + [
    shell_extension("emoji-paste", "Emoji Paste"),
    gui(
        "smile",
        "/usr/bin/flatpak run it.mijorus.smile --start-hidden",
        "Emoji picker, waiting for its key",
        restart = "always",
        RestartSec = 1,
        ExecStartPre = "/usr/bin/flatpak run --command=gsettings it.mijorus.smile set it.mijorus.smile load-hidden-on-startup true",
    ),
]
