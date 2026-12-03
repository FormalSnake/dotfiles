USER = "kyandesutter"
HOME = "/home/" + USER
BIN = HOME + "/.local/bin"
STORE = "/opt/fspec/current/bin"
LIBEXEC = "/usr/local/libexec"

# The Linux hosts that run Plasma beside Hyprland.
KDE_HOSTS = ["e1504g"]

# git() builds that link system libraries run in the target's distro, so the sonames match.
TUMBLEWEED = "registry.opensuse.org/opensuse/tumbleweed"
CACHYOS = "docker.io/cachyos/cachyos-v3"
IMAGES = {"opensuse-tumbleweed": TUMBLEWEED, "cachyos": CACHYOS}

def built_in(host, deps):
    """A git() build's image and deps for `host`: its distro's image, and `deps[host.distro]`,
    named the way that distro names them."""
    return {"image": IMAGES[host.distro], "deps": deps[host.distro]}

def home_of(host):
    return ("/Users/" if host.platform.is_darwin else "/home/") + USER
