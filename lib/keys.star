# Every key that logs in as the user and, through a forwarded agent, authenticates sudo.
KEYS = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIcVJF2yg72gRq6NceAnchCIgIWfC2Xx2Va2vcq1GVOm personal_mac",
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJi88WllIdjMaW5UJYbT7+NRYzSCrnKKYjGR7wL4n4io mbp14",
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGxYo1mVlFzYfDSiHH4nWXYs+ZFz29vYlkRkWxQKxMFv kyandesutter@g815",
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIzOtD8dGRhHAsYHY8Mb8/sI9Oaf1k8/0iw/GGXaooFP kyandesutter@desktop-vjmk52d",
    # The mbp14 booted into Arch Linux ARM (hostname alarm).
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDz/vg7hRSptHY3Ai/dY6TzH3a1eLVtTLwg2K5mipYJp kyandesutter@alarm-skaibox",
    # Agents on the studio apply to the other hosts from here.
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILupZdA7hFVcnsZptZ3THG805U4+1xWwv8lnLcGt/oMA kyandesutter@studio",
    # The skaibox reaches g815 and the studio with it; it has no forwarded agent.
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDcqDwVlaHGGUQm1k1BJee8/ppVRqB3aoCOmL2cSFaxw kyandesutter@skaibox",
]

AUTHORIZED_KEYS = "\n".join(KEYS) + "\n"
