load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")

# One trackpad feel in every app: GTK's, since GTK has no setting for its speed or its decay.
SCROLL = tree(["hosts/mbp14-linux/scroll/rootfs/"]) + tree(["hosts/mbp14-linux/scroll/home/"], dest = "~/") + [
    shell_extension("even-scroll", "Even Scroll"),
]
