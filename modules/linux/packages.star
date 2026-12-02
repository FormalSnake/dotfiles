load("//modules/tools.star", "cli")

# Tumbleweed packages both Linux hosts install, beside modules/tools.star's. A `!name` removes one.

DESKTOP = [
    "hyprland", "uwsm", "xdg-desktop-portal-hyprland", "xdg-desktop-portal-gtk", "greetd", "sway", "swaybg",
    "swayidle", "wl-clipboard", "grim", "slurp", "wf-recorder", "brightnessctl", "ddcutil", "wlsunset",
    "cava", "playerctl", "mpv", "qrencode", "wtype", "tesseract-ocr", "tesseract-ocr-traineddata-eng",
    "xdg-utils", "evolution-data-server", "geoclue2", "libgtk-4-1", "libadwaita-1-0", "python313-gobject",
    "hyprlock", "hypridle", "hyprpicker", "ghostty", "adwaita-icon-theme", "libhidapi-hidraw0",
    "python313-evdev", "python313-FontTools", "python313-Pillow", "xrdb", "gnome-keyring",
    "gnome-keyring-pam", "hyprland-guiutils", "apparmor-abstractions", "gvfs", "tumbler", "nautilus",
    "qt6ct", "qt5ct", "dconf", "gsettings-backend-dconf", "glib2-tools", "adwaita-fonts",
    "google-noto-sans-symbols2-fonts", "google-noto-coloremoji-fonts", "google-noto-sans-cjk-fonts",
    "liberation-fonts", "easyeffects", "pipewire-tools", "wvkbd", "dualsensectl", "flatpak", "xrandr",
    "at-spi2-core", "papers", "loupe", "gnome-text-editor", "celluloid", "udiskie",
    "kf6-kconfig", "qbittorrent", "socat",
]

# Only on lib/paths.star's KDE_HOSTS.
KDE_PACKAGES = ["patterns-kde-kde_plasma", "kscreen6"]

# What the store's apps load at runtime: Messages, librepods, kopuz, formalmusic, the Electron
# apps, ancs4linux and ananicy-cpp. atoll install fetches Linux Electron with curl, and atoll's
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
