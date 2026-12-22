USER = "kyandesutter"
HOME = "/home/" + USER
BIN = HOME + "/.local/bin"
STORE = "/opt/fspec/current/bin"
LIBEXEC = "/usr/local/libexec"

# git() builds that link system libraries run in the target's distro, so the sonames match.
TUMBLEWEED = "registry.opensuse.org/opensuse/tumbleweed"
CACHYOS = "docker.io/cachyos/cachyos-v3"
# Arch Linux ARM has no image of its own. Debian's libraries carry the same sonames and an older glibc.
IMAGES = {"opensuse-tumbleweed": TUMBLEWEED, "cachyos": CACHYOS, "arch": "docker.io/library/debian:trixie"}

def built_in(host, deps):
    """A git() build's image and deps for `host`: its distro's image, and `deps[host.distro]`,
    named the way that distro names them."""
    return {"image": IMAGES[host.distro], "deps": deps[host.distro]}

# Where a Mac's Homebrew is. The Studio's /opt/homebrew is its owner's, so the spec's is a second
# one, owned by the brew account (host(brew_prefix = ...)).
BREW_PREFIX = {"studio": "/opt/fspec-brew"}

def brew_of(host):
    return BREW_PREFIX.get(host.name, "/opt/homebrew")

def bun_of(host):
    """bun on a Mac: Homebrew's, or the store's where Homebrew would compile it (modules/tools.star)."""
    return (STORE if host.name in BREW_PREFIX else brew_of(host) + "/bin") + "/bun"

def home_of(host):
    return ("/Users/" if host.platform.is_darwin else "/home/") + USER
