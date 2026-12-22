load("//modules/tools.star", "cli")

# The packages every Linux host installs, beside modules/tools.star's, by their Tumbleweed names.
# for_distro() turns a list into another distro's names. A `!name` removes one.

# hyprland (and hyprland-guiutils, which CachyOS's hyprland requires) stays only for the
# compositor FormalShell's smoke rig and Lynk's tests nest; the desktop session is formalwm.
# lsp-plugins carries the LV2 filter and equalizer every EasyEffects preset here loads; without it
# EasyEffects runs with those plugins as passthrough.
DESKTOP = [
    "hyprland", "uwsm", "xdg-desktop-portal-gtk", "greetd", "sway", "swaybg",
    "swayidle", "wl-clipboard", "grim", "slurp", "wf-recorder", "brightnessctl", "ddcutil", "wlsunset",
    "cava", "playerctl", "mpv", "qrencode", "wtype", "tesseract-ocr", "tesseract-ocr-traineddata-eng",
    "xdg-utils", "evolution-data-server", "geoclue2", "libgtk-4-1", "libadwaita-1-0", "python313-gobject",
    "ghostty", "adwaita-icon-theme", "libhidapi-hidraw0",
    "python313-evdev", "python313-FontTools", "python313-Pillow", "xrdb", "gnome-keyring",
    "gnome-keyring-pam", "hyprland-guiutils", "apparmor-abstractions", "gvfs", "tumbler", "nautilus",
    "qt6ct", "qt5ct", "dconf", "gsettings-backend-dconf", "glib2-tools", "adwaita-fonts",
    "google-noto-sans-symbols2-fonts", "google-noto-coloremoji-fonts", "google-noto-sans-cjk-fonts",
    "liberation-fonts", "easyeffects", "lsp-plugins", "pipewire-tools", "wvkbd", "flatpak", "xrandr",
    "at-spi2-core", "papers", "loupe", "gnome-text-editor", "celluloid", "udiskie",
    "kf6-kconfig", "qbittorrent", "socat",
]

# What the store's apps load at runtime: Messages, librepods, kopuz, formalmusic, the Electron
# apps and ancs4linux. atoll install fetches Linux Electron with curl, and atoll's
# WebKit.framework dlopens WPE WebKit.
RUNTIME = [
    "ffmpeg-8", "libnotify4", "libvulkan1", "gstreamer-plugins-good", "gstreamer-plugins-bad",
    "gstreamer-plugins-libav", "libQt6Core6", "libQt6DBus6", "libQt6Bluetooth6", "libpulse0",
    "libwebkit2gtk-4_1-0", "libgtk-3-0", "libsoup-3_0-0", "glib-networking", "libasound2", "xdotool",
    "libayatana-appindicator3-1", "libopus0", "libgbm1", "libxkbfile1", "libgtksourceview-5-0",
    "mozilla-nss", "libatk-bridge-2_0-0", "libcups2", "libXcomposite1", "libXdamage1", "libXrandr2",
    "libsecret-1-0", "secret-tool", "libpipewire-0_3-0", "libxshmfence1", "python313-dasbus",
    "python313-typer", "libfmt12", "libspdlog1_17", "libpcre2-8-0", "libbpf1", "libelf1", "curl",
    "libWPEWebKit-2_0-1",
]

# What formalwm, its in-process xwayland-satellite and ShojiWM's portal load. hwdata's pnp.ids
# names a display's maker, which a host.json `description` matches.
SHOJI_RUNTIME = [
    "xwayland", "libxcb-cursor0", "libseat1", "libinput10", "liblcms2-2", "libpixman-1-0", "libgbm1",
    "libxkbcommon0", "hwdata",
]

SYSTEM = [
    # The minimal base ships these two, which conflict with tuned-ppd and with fish's gzip.
    "!power-profiles-daemon", "!busybox-gzip",
    # Its busybox bzip2 conflicts with the real one, which rpm-build needs (cups-devel, for the
    # dev shells' libs, pulls it in).
    "!busybox-bzip2", "bzip2",
    # FormalShell serves org.freedesktop.Notifications. swaync's D-Bus activation takes the name
    # whenever a notification lands while the shell is down, and keeps it after the shell is back.
    # openSUSE's sway branding requires it; the greeter's sway runs its own config.
    "!SwayNotificationCenter", "!SwayNotificationCenter-bash-completion",
    "!SwayNotificationCenter-fish-completion", "!sway-branding-openSUSE", "sway-branding-upstream",
    "syncthing", "docker", "iputils", "iperf", "tuned", "tuned-ppd", "sshfs", "usbmuxd",
    "imobiledevice-tools", "ifuse", "smartmontools", "sof-firmware", "bluez",
    "chrony", "fwupd", "glibc-locale", "system-group-wheel", "system-group-hardware", "cnf",
    # A remote apply unpacks the spec with tar.
    "tar", "shadow",
    "intel-media-driver", "libva-utils", "irqbalance", "avahi", "nss-mdns", "cups-filters-cups-browsed",
    "traceroute", "mtr", "usbutils", "alsa-utils", "i2c-tools", "gnome-control-center", "earlyoom",
    "scx", "firewalld", "python313",
    # AppImages mount through the FUSE 2 fusermount; fuse3 ships only fusermount3.
    "fuse",
]

# binutils: gcc and clang link through its ld; without it zypper removes both.
CLI = [
    "gcc", "binutils", "tree-sitter", "make", "pkgconf",
    # Not the distro's rust-src: it pulls in a toolchain that conflicts with rustup.
    "rustup",
]

PACKAGES = DESKTOP + RUNTIME + SHOJI_RUNTIME + SYSTEM + CLI + cli("linux")

# Arch's and CachyOS's name for each Tumbleweed one that differs; None has no package there (the AUR-only
# ones come from modules/linux/store.star's AUR). A name missing here is the same on both.
ARCH_NAMES = {
    "earlyoom": None,
    "ImageMagick": "imagemagick",
    "SwayNotificationCenter": "swaync",
    "SwayNotificationCenter-bash-completion": None,
    "SwayNotificationCenter-fish-completion": None,
    "apparmor-abstractions": "apparmor",
    "busybox-bzip2": None,
    "busybox-gzip": None,
    "cnf": None,
    "cups-filters-cups-browsed": "cups-browsed",
    "dbus-1-daemon": "dbus",
    "ffmpeg-8": "ffmpeg",
    "fuse": "fuse2",
    "gamescope-session-steam": "gamescope-session-cachyos",
    "geoclue2": "geoclue",
    "gh": "github-cli",
    "glib2-tools": "glib2",
    "glibc-locale": "glibc",
    "gnome-keyring-pam": "gnome-keyring",
    "google-noto-coloremoji-fonts": "noto-fonts-emoji",
    "google-noto-sans-cjk-fonts": "noto-fonts-cjk",
    "google-noto-sans-symbols2-fonts": "noto-fonts",
    "gsettings-backend-dconf": "dconf",
    "gstreamer-plugins-bad": "gst-plugins-bad",
    "gstreamer-plugins-good": "gst-plugins-good",
    "gstreamer-plugins-libav": "gst-libav",
    "gstreamer-plugins-ugly": "gst-plugins-ugly",
    "imobiledevice-tools": "libimobiledevice",
    "iperf": "iperf3",
    "java-21-openjdk": "jre21-openjdk",
    "kf6-kconfig": "kconfig",
    "lsp-plugins": "lsp-plugins-lv2",
    "libQt6Bluetooth6": "qt6-connectivity",
    "libQt6Core6": "qt6-base",
    "libQt6DBus6": "qt6-base",
    "libWPEWebKit-2_0-1": "wpewebkit",
    "libXcomposite1": "libxcomposite",
    "libXdamage1": "libxdamage",
    "libXrandr2": "libxrandr",
    "libadwaita-1-0": "libadwaita",
    "libasound2": "alsa-lib",
    "libatk-bridge-2_0-0": "at-spi2-core",
    "libayatana-appindicator3-1": "libayatana-appindicator",
    "libbpf1": "libbpf",
    "libcups2": "libcups",
    "libdns_sd": "avahi",
    "libelf1": "libelf",
    "liberation-fonts": "ttf-liberation",
    "libfmt12": "fmt",
    "libgamemodeauto0-32bit": "lib32-gamemode",
    "libgbm1": "mesa",
    "libgtk-3-0": "gtk3",
    "libgtk-4-1": "gtk4",
    "libgtksourceview-5-0": "gtksourceview5",
    "libhidapi-hidraw0": "hidapi",
    "libinput10": "libinput",
    "liblcms2-2": "lcms2",
    "libnotify-tools": "libnotify",
    "libnotify4": "libnotify",
    "libopus0": "opus",
    "libpcre2-8-0": "pcre2",
    "libpipewire-0_3-0": "libpipewire",
    "libpixman-1-0": "pixman",
    "libpulse0": "libpulse",
    "libseat1": "seatd",
    "libsecret-1-0": "libsecret",
    "libsoup-3_0-0": "libsoup3",
    "libspdlog1_17": "spdlog",
    "libvirt-daemon-qemu": "libvirt",
    "libvulkan1": "vulkan-icd-loader",
    "libwebkit2gtk-4_1-0": "webkit2gtk-4.1",
    "libxcb-cursor0": "xcb-util-cursor",
    "libxkbcommon0": "libxkbcommon",
    "libxkbfile1": "libxkbfile",
    "libxshmfence1": "libxshmfence",
    "mangohud-32bit": "lib32-mangohud",
    "mozilla-nss": "nss",
    "nodejs24": "nodejs-lts-krypton",
    "npm24": "npm",
    "ntfsprogs": "ntfs-3g",
    "oras": None,
    "pipewire-tools": "pipewire",
    "pkgconfig(alsa)": "alsa-lib",
    "pkgconfig(egl)": "libglvnd",
    "pkgconfig(fontconfig)": "fontconfig",
    "pkgconfig(libnotify)": "libnotify",
    "pkgconfig(libpipewire-0.3)": "libpipewire",
    "pkgconfig(libspa-0.2)": "libpipewire",
    "pkgconfig(pam)": "pam",
    "pkgconfig(pam_misc)": "pam",
    "pkgconfig(vulkan)": "vulkan-icd-loader",
    "pkgconfig(wayland-client)": "wayland",
    "pkgconfig(wayland-protocols)": "wayland-protocols",
    "pkgconfig(x11)": "libx11",
    "pkgconfig(xcb)": "libxcb",
    "pkgconfig(xcursor)": "libxcursor",
    "pkgconfig(xi)": "libxi",
    "pkgconfig(xkbcommon)": "libxkbcommon",
    "pkgconfig(xkbcommon-x11)": "libxkbcommon-x11",
    "pkgconfig(xrandr)": "libxrandr",
    "pulseaudio-utils": "libpulse",
    "python313": "python",
    "python313-FontTools": "python-fonttools",
    "python313-Pillow": "python-pillow",
    "python313-dasbus": "python-dasbus",
    "python313-dbus-python": "python-dbus",
    "python313-evdev": "python-evdev",
    "python313-gobject": "python-gobject",
    "python313-typer": "python-typer",
    "qemu-ovmf-x86_64": "edk2-ovmf",
    "qemu-tools": "qemu-img",
    "qemu-x86": "qemu-system-x86",
    "scx": "scx-scheds",
    "secret-tool": "libsecret",
    "sway-branding-openSUSE": None,
    "sway-branding-upstream": None,
    "system-group-hardware": None,
    "system-group-libvirt": None,
    "system-group-wheel": None,
    "systemd-resolved": "systemd",
    "tesseract-ocr": "tesseract",
    "tesseract-ocr-traineddata-eng": "tesseract-data-eng",
    "wlrctl": None,
    "wvkbd": None,
    "xrandr": "xorg-xrandr",
    "xrdb": "xorg-xrdb",
    "xvfb-run": "xorg-server-xvfb",
    "xwayland": "xorg-xwayland",
    "xxd": "tinyxxd",
}

# What a CachyOS root needs that Tumbleweed's base brings or the spec got another way.
# cachyos-settings is CachyOS's own tuning; the parts the spec overrides are in base.star.
CACHYOS_PACKAGES = [
    "sudo", "openssh", "networkmanager", "btrfs-progs", "snapper", "zram-generator", "dracut",
    "linux-firmware", "intel-ucode", "podman", "cachyos-settings", "cachyos-rate-mirrors",
    "scx-tools", "ananicy-cpp", "cachyos-ananicy-rules",
    # Steam's vulkan-driver and lib32-vulkan-driver; without a provider in the same transaction
    # pacman takes the first one in repo order, CachyOS's mesa-git.
    "vulkan-intel", "lib32-vulkan-intel",
    # Makes PipeWire ALSA's default device. Without it `default` is card 0, the NVIDIA HDMI
    # output on g815, and an app that plays through ALSA (kopuz) finds no device.
    "pipewire-alsa",
    # Arch ships corepack apart from nodejs; the pnpm shim in modules/tools.star runs it.
    "corepack",
    # Defaults of a CachyOS install the spec does otherwise: firewalld, fspec generations and
    # explicit NVIDIA packages with prebuilt signed modules.
    "!ufw", "!earlyoom", "!cachy-update", "!cachyos-hello", "!snap-pac", "!chwd", "!nvidia-open-dkms", "!linux-cachyos-lts",
]

def for_distro(distro, names):
    """`names` as `distro` calls them, each once."""
    if distro not in ["arch", "cachyos"]:
        return names
    out = []
    for n in names:
        bang = "!" if n.startswith("!") else ""
        m = ARCH_NAMES.get(n.removeprefix("!"), n.removeprefix("!"))
        if m != None and bang + m not in out:
            out.append(bang + m)
    return out
