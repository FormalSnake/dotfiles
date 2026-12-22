# Coworkers on the shared hosts. One entry here is one person: an account on each of `hosts`,
# with what modules/member.star gives every member. docs/shared-server.md, "Add a person".
#
# full_name  shown at login
# hosts      any of "skaibox" and "studio"
# port       their CanaryCode server's, the same on every host. Never 3773 or 3775, never one
#            another member has, and never changed once given: their laptop and phone pair with it.
# keys       ssh public keys that log in as them on every host in `hosts`
# shell      optional: "fish". Without it, bash on Linux and zsh on macOS.
MEMBERS = {
    "alejandro": {
        "full_name": "Alejandro",
        "hosts": ["skaibox", "studio"],
        "port": 3774,
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA84rbI1A77I3JAM4MWpka6CE2TexHGo7XwLEfpXn+qR ale@MacBook-Air-de-Alejandro.local"],
    },
    "canarytest": {
        "full_name": "Canary Tést",
        "hosts": ["skaibox", "studio"],
        "port": 3776,
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJBXLxOzsT5Lj5Mga5/cNjdDxqiX3jklROODa3jFp/RC test@laptop", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINyjZFyxpl4dpNyJoICWOktQEUGiupJ0ileJvN/IZksS canarytest@skaibox"],
    },
    "canarytest2": {
        "full_name": "Canary Twee",
        "hosts": ["skaibox", "studio"],
        "port": 3777,
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG/Sj8JaT6PJk7dfTsXQ4exSXxN4dD1nGTQRxwLK/F+J t2@laptop", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMAl/JodOUsQr0w8Qqxdv0f2HmaKYcm421tLOmtecapP canarytest2@skaibox"],
    },
    "canarytest3": {
        "full_name": "Canary Drie",
        "hosts": ["skaibox", "studio"],
        "port": 3778,
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGiIDAtxlOQIMzehvLEeKxtq/KSvpmBb2G79yVmjZaya t3@laptop", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICXUwwyCMmewXsJBujVjRYd183O2KAzfsBCcFuFBRux0 canarytest3@skaibox"],
    },
    "canarytest4": {
        "full_name": "Canary Test Four",
        "hosts": ["skaibox", "studio"],
        "port": 3779,
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG+LTJKh92TZvgYRsotyUN8oZmDadoi6xgrdoWcc62Mk kyandesutter@skaibox", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII6V5NXd4qC7bAcw/N0BQwQdnYpfc/skLzCMSLxm/80d canarytest4@skaibox"],
    },
}

# People who had an entry above, with the hosts they were on. Moving an entry here has sshd deny
# them and drops their lingering; docs/shared-server.md, "Remove a person", has the rest.
FORMER = {}
