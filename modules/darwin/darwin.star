load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//lib/paths.star", "USER")
load("//lib/tree.star", "tree")
load("//modules/darwin/spotlight.star", "spotlight")
load("//modules/secrets.star", "secrets")

def mac_secrets(host):
    return secrets(
        dir = "/var/run/fspec/secrets",
        owner = USER + ":staff",
        identities = ["~/.config/age/keys.txt"],
        host = host.name,
    ) + [
        # /var/run is emptied at boot.
        service("secrets", exec = "/usr/local/bin/fspec secret install"),
    ]

# What every Mac of Kyan's own shares: sshd and sudo for applies over ssh, the fonts, the secrets.

def darwin(host):
    return tree(["modules/darwin/rootfs/"], perms = {"/etc/sudoers.d/10-fspec": "0440"}) + [
        file("/etc/ssh/authorized_keys.d/" + USER, content = AUTHORIZED_KEYS, perms = "0644"),
        setting("systemsetup", "remotelogin", True),
        # The shared ssh config names the agent by the path 1Password uses on Linux.
        file("~/.1password/agent.sock", mode = "link", target = "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"),
        # Tailscale's CLI must run from inside the bundle: a symlink dies on an unknown bundle
        # identifier.
        file("~/.local/bin/tailscale", content = "#!/bin/sh\nexec /Applications/Tailscale.app/Contents/MacOS/Tailscale \"$@\"\n", perms = "0755"),
    ] + mac_secrets(host) + spotlight(host)
