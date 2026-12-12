load("//lib/paths.star", "USER")
load("//modules/secrets.star", "secrets")

LINUX_SECRETS = "/run/fspec/secrets"
LINUX_IDENTITIES = ["/etc/ssh/ssh_host_ed25519_key", "~/.config/age/keys.txt"]

def linux_secrets(only = None):
    """secrets.star's files (or those in `only`) in /run/fspec/secrets, decrypted again at every boot."""
    return secrets(
        dir = LINUX_SECRETS,
        owner = USER + ":users",
        identities = LINUX_IDENTITIES,
        only = only,
    ) + [service(
        "secrets",
        exec = "/usr/local/bin/fspec secret install",
        description = "Decrypt fspec's secrets into /run/fspec/secrets",
        systemd = {"Type": "oneshot", "RemainAfterExit": True, "unit": {"Before": "systemd-user-sessions.service"}},
    )]
