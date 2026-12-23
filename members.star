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
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA84rbI1A77I3JAM4MWpka6CE2TexHGo7XwLEfpXn+qR ale@MacBook-Air-de-Alejandro.local", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKTirrJN5eC4e22LXnQE+Msu6Bru/0284r+sUHLRhL9n alejandro@skaibox"],
    },
    "nreynen": {
        "full_name": "Nico Reynen",
        "hosts": ["skaibox", "studio"],
        "port": 3776,
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOwOSP1Y+15m+oBpGjsd/SKQCBvoiL+AYxQtcvftlmlk nreynen@Nicos-MacBook-Pro.local", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBlCqOU5lRQ3xieJw81kzmSeXr2n5+lp9E3sqOUdwtgw nreynen@skaibox"],
    },
    "shafiga": {
        "full_name": "Shafiga Mamishova",
        "hosts": ["skaibox", "studio"],
        "port": 3777,
        "keys": ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK6D4IQAX0GxI0lENrtexd8+GGpj5tJTrf+11jmxcj0X shafiga@Shafigas-Air", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBY5T6Rz11so2+pKPh0N64Hzs8OYJT9tXrZDtDjBEWNH shafiga@skaibox"],
    },
}

# People who had an entry above, with the hosts they were on. Moving an entry here has sshd deny
# them and drops their lingering; docs/shared-server.md, "Remove a person", has the rest.
FORMER = {}
