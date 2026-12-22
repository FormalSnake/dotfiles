load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")

NOTCH = tree(["hosts/mbp14-linux/notch/home/"], dest = "~/") + [shell_extension("notch-strip", "Notch Strip")]
