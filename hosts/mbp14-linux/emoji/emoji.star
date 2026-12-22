load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")

# Super+. opens it; the key is in flexoki/files/dconf.ini.
EMOJI = [
    pkg("smile", source = flatpak("it.mijorus.smile")),
] + tree(["hosts/mbp14-linux/emoji/home/"], dest = "~/") + [
    shell_extension("emoji-paste", "Emoji Paste"),
]
