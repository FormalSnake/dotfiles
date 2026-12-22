load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")

NOW_PLAYING = tree(["hosts/mbp14-linux/nowplaying/home/"], dest = "~/") + [
    shell_extension("now-playing", "Now Playing"),
]
