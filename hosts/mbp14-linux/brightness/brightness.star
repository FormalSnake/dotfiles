load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")

# The keys that go with it are in flexoki/files/dconf.ini.
BRIGHTNESS = tree(["hosts/mbp14-linux/brightness/home/"], dest = "~/") + [
    shell_extension("active-brightness", "Active Brightness"),
    shell_extension("extra-brightness", "Extra Brightness"),
]
