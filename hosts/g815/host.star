load("//lib/paths.star", "USER")
load("//modules/boot/boot.star", "QUIET_ARGS", "boot")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/apps.star", "apps")
load("//modules/artcraft.star", "artcraft")
load("//modules/my_apps.star", "my_apps")
load("//modules/home/home.star", "home")
load("//modules/linux/base.star", "GROUPS", "firewall", "swapfile")
load("//modules/linux/linux.star", "linux")
load("//modules/linux/packages.star", "PACKAGES")
load("//modules/linux/secrets.star", "linux_secrets")
load("//modules/sync.star", "sync_items")
load("//modules/tools.star", "tools")
load("//modules/gaming/gaming.star", "GAMING_PACKAGES", "gaming")
load("//modules/gamedev/gamedev.star", "gamedev")
load("//modules/nfs_projects.star", "nfs_projects")
load("//hosts/g815/airplay.star", "AIRPLAY")
load("//hosts/g815/drive.star", "DRIVE")
load("//hosts/g815/hardware.star", "HARDWARE")
load("//hosts/g815/mac_apps.star", "MAC_APPS")
load("//hosts/g815/padbridge.star", "PADBRIDGE")
load("//hosts/g815/rig.star", "RIG", "rig_users")
load("//hosts/g815/windows.star", "VMS", "WINDOWS", "WINDOWS_ESP")

# The compiler, tester and GPU host: always on the charger, never asleep, dual-booting Windows.

HOST_PACKAGES = [
    "xwayland-satellite", "cage",
    # UxPlay's runtime.
    "libdns_sd", "gstreamer-plugins-ugly",
    # padbridge's BlueZ client.
    "python313-dbus-python",
    # ntfsinfo and ntfsfix, for clear-ntfs-dirty.
    "ntfsprogs",
]

VM_PACKAGES = [
    "qemu-x86", "qemu-ovmf-x86_64", "mtools", "socat", "ntfs-3g", "hivex", "xxd", "efibootmgr",
    "qemu-tools", "qemu-block-dmg", "qemu-ui-gtk", "qemu-audio-pipewire", "dosfstools", "gptfdisk",
    "libvirt-daemon-qemu", "virt-manager", "system-group-libvirt",
    # fspec try's virtio-gpu with GL.
    "qemu-ui-opengl", "qemu-hw-display-virtio-vga", "qemu-hw-display-virtio-gpu-pci",
]

# What FormalShell's smoke rig and its dev.star ask the system for.
DEV_PACKAGES = [
    "labwc", "foot", "rsync", "mpv-mpris", "libnotify-tools", "pulseaudio-utils", "wlrctl", "strace", "perf",
    "hostapd", "dbus-1-daemon", "pkgconfig(libpipewire-0.3)", "pkgconfig(libspa-0.2)",
    "pkgconfig(wayland-client)", "pkgconfig(xkbcommon)", "pkgconfig(fontconfig)", "pkgconfig(pam)",
    "pkgconfig(pam_misc)", "clang", "duperemove",
    # NativeDesktop apps (trove, messages, formalmusic): GPUI's link and dlopen set, dev.star's LIBS.
    "pkgconfig(xcb)", "pkgconfig(xkbcommon-x11)", "pkgconfig(wayland-protocols)", "pkgconfig(vulkan)",
    "pkgconfig(x11)", "pkgconfig(xcursor)", "pkgconfig(xi)", "pkgconfig(xrandr)", "pkgconfig(egl)",
    "pkgconfig(alsa)", "pkgconfig(libnotify)",
]

# Steam Remote Play and transfers, NordVPN's OpenVPN and meshnet, NFS for modules/nfs_projects.star.
PORTS = firewall(
    tcp = [443, 2049, 27036, 27037, 27040],
    udp = [1194, 10400, 10401, 27036],
    udp_ranges = ["27031-27035"],
)

g815 = host(
    name = "g815",
    platform = "x86_64-linux",
    system = tumbleweed(
        packages = PACKAGES + GAMING_PACKAGES + HOST_PACKAGES + VM_PACKAGES + DEV_PACKAGES + [
            "systemd-resolved", "!patterns-kde-kde_plasma", "!plasma6-session", "!plasma6-desktop", "!plasma6-workspace", "!kwin6",
            "!konsole", "!kscreen6", "!libplasma6-components", "!libplasma6-desktoptheme", "!plasma6-activities",
            "!breeze6", "!breeze6-cursors", "!breeze6-decoration", "!breeze6-style", "!breeze6-style-qt5",
            "!breeze6-wallpapers", "!kdialog", "!drkonqi6",
            # systemd-boot recommends these, and sdbootutil installs its own systemd-boot ahead of
            # Limine in the firmware's boot order. boot(secure = True) only needs the signed binary.
            "!sdbootutil", "!sdbootutil-snapper", "!sdbootutil-dracut-measure-pcr", "!sdbootutil-bash-completion",
        ],
        kernel_args = [
            "nvidia-drm.modeset=1", "acpi_backlight=native", "cfg80211.ieee80211_regdom=ES",
            "mitigations=off",
            # Steam's HTTP threads trip split-lock traps, and each trap stalls the thread.
            "split_lock_detect=off",
            # The SanDisk Portable SSD stalls I/O under uas (30 s aborts and a host reset), which
            # holds lvm2-monitor and so graphical.target for a minute, and uwsm waits on that.
            "usb-storage.quirks=0781:55bb:u",
            # EAC Linux v2 (Fortnite): https://www.easy.ac/support/articles#linux-setup. The BPF LSM
            # is already in Tumbleweed's default lsm= list.
            "lockdown=integrity", "intel_iommu=on", "iommu.passthrough=0", "sysctl.kernel.kexec_load_disabled=1",
        ] + QUIET_ARGS,
    ),
    users = [user(USER, uid = 1000, shell = "fish", groups = GROUPS + ["gamemode", "libvirt"])] + rig_users(),
    modules = [
        # The 256 GB root counts as low under 45 GB.
        linux("g815", gaming = True, ports = PORTS, low_free_gb = 45, session = "formalwm-uwsm"),
        HARDWARE,
        gaming(),
        AIRPLAY,
        PADBRIDGE,
        WINDOWS,
        VMS,
        RIG,
        DRIVE,
        swapfile(),
        linux_secrets("g815"),
        sync_items(),
        home(),
        tools,
        my_apps,
        MAC_APPS,
        artcraft,
        gamedev,
        nfs_projects,
        apps,
        fspec,
        fastfetch,
        boot(secure = True, windows = WINDOWS_ESP),
    ],
)
