load("//hosts/mbp14-linux/extension.star", "shell_extension")
load("//lib/tree.star", "tree")

# The workspaces it places apps on, and the keys to reach them, are in flexoki/files/dconf.ini.
SESSION = tree(["hosts/mbp14-linux/session/home/"], dest = "~/") + [
    shell_extension("session-resume", "Session Resume"),
    shell_extension("steady-logout", "Steady Logout"),
]
