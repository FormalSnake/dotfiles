load("//lib/paths.star", "KDE_HOSTS")
load("//modules/linux/base.star", "ANANICY_RULES", "CACHYOS_MASKS", "FILES", "REPOS", "firewall", "rootfs", "services")
load("//modules/linux/sessions.star", "sessions")
load("//modules/linux/store.star", "AUR", "KDE_STORE", "SHOJI", "STORE")
load("//modules/storage-gc/storage-gc.star", "storage_gc")

def linux(host, gaming = False, ports = None, low_free_gb = None, session = "hyprland-uwsm"):
    """The system layer every Linux host shares, plus hosts/<host>/rootfs. `session` is what
    the host logs into at boot and what the greeter offers first."""

    def layer(h):
        cachyos = h.distro == "cachyos"
        return (
            (CACHYOS_MASKS + AUR if cachyos else REPOS) + rootfs(host, h.distro) + FILES +
            ([] if cachyos else [ANANICY_RULES]) + STORE + SHOJI +
            (KDE_STORE if host in KDE_HOSTS else []) + services(h.distro) +
            sessions(gaming, session) +
            [ports or firewall(), storage_gc(low_free_gb)]
        )

    return layer
