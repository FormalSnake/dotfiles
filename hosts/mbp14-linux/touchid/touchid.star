load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")

# Touch ID from the first login after a boot, where Aurora asks for the password.
TOUCHID = tree(["hosts/mbp14-linux/touchid/rootfs/"]) + tree(["hosts/mbp14-linux/touchid/home/"], dest = "~/") + [
    service("aurora-sep-greeter-fingerprint"),
    shell_extension("touchid-ready", "Touch ID Ready"),
]
