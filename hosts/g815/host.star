load("//lib/paths.star", "CACHYOS", "USER")
load("//modules/boot/boot.star", "QUIET_ARGS", "boot")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/apps.star", "apps")
load("//modules/artcraft.star", "artcraft")
load("//modules/my_apps.star", "my_apps")
load("//modules/home/home.star", "home")
load("//modules/linux/base.star", "GROUPS", "firewall", "swapfile")
load("//modules/linux/linux.star", "linux")
load("//modules/linux/packages.star", "CACHYOS_PACKAGES", "PACKAGES", "for_distro")
load("//modules/linux/secrets.star", "linux_secrets")
load("//modules/linux/store.star", "sh", "usr_bin")
load("//modules/sync.star", "sync_items")
load("//modules/tools.star", "tools")
load("//modules/gaming/gaming.star", "GAMING_CACHYOS", "GAMING_PACKAGES", "gaming")
load("//modules/gamedev/gamedev.star", "gamedev")
load("//modules/local_llm.star", "local_llm")
load("//hosts/g815/airplay.star", "AIRPLAY")
load("//hosts/g815/hardware.star", "HARDWARE")
load("//hosts/g815/mac_apps.star", "MAC_APPS")
load("//hosts/g815/oled.star", "OLED")
load("//hosts/g815/overflow.star", "OVERFLOW")
load("//hosts/g815/padbridge.star", "PADBRIDGE")
load("//hosts/g815/rig.star", "RIG", "rig_users")
load("//hosts/g815/windows.star", "VMS", "WINDOWS", "WINDOWS_ESP")

# A dev client and, while it runs Linux, the fast builder, tester and GPU host: always on the charger, never asleep, dual-booting Windows.
# CachyOS with its v3 repos (Core Ultra 9 275HX: x86-64-v3, no AVX-512). The package lists are in
# Tumbleweed's names, which for_distro() maps.

HOST_PACKAGES = [
    "xwayland-satellite", "cage",
    # UxPlay's runtime.
    "libdns_sd", "gstreamer-plugins-ugly",
    # padbridge's BlueZ client.
    "python313-dbus-python",
    # ntfsinfo and ntfsfix, for clear-ntfs-dirty.
    "ntfsprogs",
    # oled.star's screen-off.
    "wlopm",
    # xvfb-run, for CanaryCode's desktop launch check when the g815 gates a commit.
    "xvfb-run",
]

# Windows is the boot default. For Linux the menu has the CachyOS-signed EAC kernel, and
# linux-cachyos, signed with sbctl's key, as the fallback should an EAC kernel update not boot.
KERNEL = ["linux-cachyos-eac", "linux-cachyos"]

VM_PACKAGES = [
    "qemu-x86", "qemu-ovmf-x86_64", "mtools", "socat", "ntfs-3g", "hivex", "xxd", "efibootmgr",
    "qemu-tools", "qemu-block-dmg", "qemu-ui-gtk", "qemu-audio-pipewire", "dosfstools", "gptfdisk",
    "libvirt-daemon-qemu", "virt-manager",
    # libvirt's default NAT network and lynk-win's TPM; Tumbleweed pulled them in as recommends.
    "dnsmasq", "swtpm",
    # fspec try's virtio-gpu with GL. Arch's -pci and -vga modules build on the base module without
    # depending on it, and QEMU crashes when libvirt probes them without it.
    "qemu-ui-opengl", "qemu-hw-display-virtio-gpu", "qemu-hw-display-virtio-vga", "qemu-hw-display-virtio-gpu-pci",
    # GL in a guest that has no window: Dwerg's comparison VMs (dwerg/dev/lab).
    "qemu-ui-egl-headless", "qemu-hw-display-virtio-gpu-gl", "qemu-hw-display-virtio-gpu-pci-gl",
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

# DEV_PACKAGES' wlrctl, which only the AUR packages for Arch.
WLRCTL = [
    pkg(
        "wlrctl",
        source = git(
            "https://git.sr.ht/~brocellous/wlrctl",
            rev = "v0.2.2",
            image = CACHYOS,
            deps = ["meson", "ninja", "gcc", "pkgconf", "wayland", "wayland-protocols", "libxkbcommon", "scdoc"],
        ),
        build = sh('meson setup "$FSPEC_SRC/build" "$FSPEC_SRC" -Dwerror=false && ninja -C "$FSPEC_SRC/build" && install -Dm755 "$FSPEC_SRC/build/wlrctl" "$FSPEC_OUT/bin/wlrctl"'),
    ),
    usr_bin("wlrctl"),
]

# Steam Remote Play and transfers, NordVPN's OpenVPN and meshnet.
PORTS = firewall(
    tcp = [443, 27036, 27037, 27040],
    udp = [1194, 10400, 10401, 27036],
    udp_ranges = ["27031-27035"],
)

g815 = host(
    name = "g815",
    platform = "x86_64-linux",
    system = cachyos(
        march = "v3",
        packages = KERNEL + for_distro("cachyos", PACKAGES + GAMING_PACKAGES + HOST_PACKAGES + VM_PACKAGES + DEV_PACKAGES) +
                   GAMING_CACHYOS + CACHYOS_PACKAGES,
        kernel_args = [
            "nvidia-drm.modeset=1", "acpi_backlight=native", "cfg80211.ieee80211_regdom=ES",
            "mitigations=off",
            # Steam's HTTP threads trip split-lock traps, and each trap stalls the thread.
            "split_lock_detect=off",
            # The SanDisk Portable SSD stalls I/O under uas (30 s aborts and a host reset), which
            # holds lvm2-monitor and so graphical.target for a minute, and uwsm waits on that.
            "usb-storage.quirks=0781:55bb:u",
            # EAC Linux v2 (Fortnite), eac-setup's EAC_REQ: https://www.easy.ac/support/articles#linux-setup.
            "lockdown=integrity", "lsm=landlock,lockdown,yama,integrity,bpf", "intel_iommu=on",
            "iommu.passthrough=0", "module.sig_enforce=1", "sysctl.kernel.kexec_load_disabled=1",
        ] + QUIET_ARGS,
    ),
    # The CachyOS install named en_US.UTF-8 in locale.conf and generated nothing, so every program ran in C.
    locale = "en_US.UTF-8",
    users = [user(USER, uid = 1000, shell = "fish", groups = GROUPS + ["gamemode", "libvirt"])] + rig_users(),
    modules = [
        # The 256 GB root counts as low under 45 GB.
        linux("g815", ports = PORTS, low_free_gb = 45, session = "formalwm-uwsm"),
        HARDWARE,
        gaming(),
        AIRPLAY,
        PADBRIDGE,
        WINDOWS,
        VMS,
        RIG,
        OVERFLOW,
        OLED,
        swapfile(),
        WLRCTL,
        linux_secrets(),
        sync_items(),
        home(),
        tools,
        my_apps,
        MAC_APPS,
        artcraft,
        gamedev,
        local_llm(),
        apps,
        fspec,
        fastfetch,
        boot(secure = True, windows = WINDOWS_ESP, preferred = "auto-windows"),
    ],
)
