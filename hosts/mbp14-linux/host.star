load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//hosts/mbp14-linux/aurorashell/aurorashell.star", "AURORA_SHELL")
load("//hosts/mbp14-linux/brightness/brightness.star", "BRIGHTNESS")
load("//hosts/mbp14-linux/flexoki/flexoki.star", "FLEXOKI")
load("//hosts/mbp14-linux/focus/focus.star", "FOCUS")
load("//hosts/mbp14-linux/notch/notch.star", "NOTCH")
load("//hosts/mbp14-linux/nowplaying/nowplaying.star", "NOW_PLAYING")
load("//hosts/mbp14-linux/printer/printer.star", "PRINTER")
load("//hosts/mbp14-linux/proton/proton.star", "PROTON")
load("//hosts/mbp14-linux/scroll/scroll.star", "SCROLL")
load("//hosts/mbp14-linux/session/session.star", "SESSION")
load("//hosts/mbp14-linux/touchid/touchid.star", "TOUCHID")
load("//hosts/mbp14-linux/emoji/emoji.star", "EMOJI")
load("//hosts/mbp14-linux/uboot/uboot.star", "UBOOT")
load("//hosts/mbp14-linux/wallpapers/wallpapers.star", "GNOME_WALLPAPERS")
load("//lib/tree.star", "tree")
load("//modules/apps.star", "apps")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/home/apps.star", "FLATPAKS", "TOOLS")
load("//modules/home/home.star", "home")
load("//modules/home/sunbird.star", "sunbird")
load("//modules/linux/ghostty.star", "GHOSTTY")
load("//modules/linux/onepassword.star", "ONEPASSWORD_TRAY")
load("//modules/linux/packages.star", "for_distro")
load("//modules/linux/secrets.star", "linux_secrets")
load("//modules/linux/store.star", "FONTS")
load("//modules/my_apps.star", "my_apps")
load("//modules/sync.star", "wallpaper_sync")
load("//modules/tools.star", "cli", "tools")

# The mbp14 booted into Aurora Silicon on Arch Linux ARM: a dev client with GNOME, like its macOS
# side. The FormalWM desktop layer (linux(), home()'s desktop files) stays off it: greetd would
# replace GDM, and EasyEffects would sit in front of the speaker protection Aurora generates into
# ~/.config/pipewire and ~/.config/wireplumber.

GNOME = [
    "gdm", "gnome-shell-aurora", "mutter-aurora", "gnome-control-center-aurora", "gnome-settings-daemon-aurora",
    "aurora-gnome-topbar", "gnome-keyring", "gnome-tweaks", "gnome-extensions-app", "nautilus", "gvfs",
    "xdg-desktop-portal-gnome", "xorg-xwayland-aurora", "gnome-shell-extensions", "adw-gtk-theme",
]

APPS = [
    "loupe", "papers", "gnome-text-editor", "celluloid", "snapshot", "gnome-calculator", "gnome-calendar",
    "gnome-clocks", "gnome-system-monitor", "gnome-disk-utility", "file-roller", "qbittorrent",
    # Aurora Shell's weather by the clock, and the text recognition in its screenshot tools.
    "gnome-weather", "tesseract", "tesseract-data-eng", "tesseract-data-spa", "tesseract-data-nld",
    # What Celluloid and the store's apps load at runtime.
    "gst-plugins-good", "gst-plugins-bad", "gst-libav", "libnotify", "libsecret", "webkit2gtk-4.1",
    "noto-fonts", "noto-fonts-cjk", "noto-fonts-emoji", "ttf-liberation",
]

# The entries and icons of store apps that bring none of their own.
# KangaSuite is no store app: it updates itself by replacing ~/Applications/KangaSuite.AppImage.
ENTRIES = [
    file("~/.local/share/" + p, src = "modules/linux/home/.local/share/" + p)
    for p in ["applications/%s.desktop" % n for n in ["Beeper", "dev.formalsnake.messages", "kangasuite"]] +
             ["icons/hicolor/512x512/apps/%s.png" % n for n in ["beepertexts", "dev.formalsnake.messages", "kangasuite"]]
]

# Trove opens folders, not GNOME Files. GNOME reads this list before mimeapps.list, which apps write.
# Its portal backend answers Open and Save dialogs too. A user portals file replaces the system
# one whole, so the other two lines repeat /usr/share/xdg-desktop-portal/gnome-portals.conf.
FILE_MANAGER = [
    file("~/.config/gnome-mimeapps.list", content = "[Default Applications]\ninode/directory=dev.formalsnake.trove.desktop\nx-scheme-handler/kangasuite=kangasuite.desktop\n"),
    file("~/.config/xdg-desktop-portal/gnome-portals.conf", content = "[preferred]\ndefault=gnome;gtk;\norg.freedesktop.impl.portal.FileChooser=trove\norg.freedesktop.impl.portal.Secret=oo7-portal;gnome-keyring;\n"),
]

# corepack: Arch ships it apart from nodejs, and the pnpm shim in modules/tools.star runs it.
PACKAGES = GNOME + APPS + for_distro("arch", cli("linux") + [
    "gcc", "make", "pkgconf", "rustup", "tree-sitter", "tar", "openssh", "docker", "corepack", "flatpak",
    "wl-clipboard", "socat", "usbutils", "ddcutil",
    # Opt-in on Aurora: ramps the fans gradually and caps CPU frequency when hot.
    "aurora-j604-fan-profile",
    # The helper lets GNOME Settings manage printers.
    "cups", "cups-pk-helper",
    # Without swap a full memory stalls the whole desktop before anything is killed.
    "zram-generator",
    # gresource, for aurora-sep-greeter-fingerprint.
    "glib2-devel",
    # Valve's native ARM64 client in 4K pages; steam brings GameMode. aurora-proton runs Windows
    # games with FEX inside, fex-emu-steam runs x86 Linux ones.
    "steam", "aurora-proton", "fex-emu-steam",
])

SYSTEM = [
    file("/etc/hostname", content = "mbp14-linux\n"),
    file("/etc/sudoers.d/10-fspec", src = "modules/linux/rootfs/etc/sudoers.d/10-fspec", perms = "0440"),
    file("/etc/ssh/sshd_config.d/10-fspec.conf", src = "modules/linux/rootfs/etc/ssh/sshd_config.d/10-fspec.conf"),
    file("/etc/ssh/authorized_keys.d/kyandesutter", content = AUTHORIZED_KEYS),
    file("/etc/profile.d/fspec-store.sh", src = "modules/linux/rootfs/etc/profile.d/fspec-store.sh"),
    service("sshd"),
    service("gdm"),
    # The CanaryCode release scripts build Linux arm64 here. The socket starts the daemon on first use.
    service("docker.socket"),
    service("j604-fan-profile"),
] + tree(["hosts/mbp14-linux/rootfs/"])

mbp14_linux = host(
    name = "mbp14-linux",
    platform = "aarch64-linux",
    system = arch(hardware = "aurora-silicon", packages = PACKAGES),
    locale = "en_US.UTF-8",
    timezone = "Atlantic/Canary",
    users = [user("kyandesutter", uid = 1000, shell = "fish", groups = ["wheel", "docker"])],
    modules = [fspec, SYSTEM, linux_secrets(), tools, my_apps, apps, home(desktop = False), fastfetch, FONTS, GHOSTTY, sunbird, SCROLL, NOTCH, BRIGHTNESS, SESSION, TOUCHID, UBOOT, PROTON, EMOJI, NOW_PLAYING, AURORA_SHELL, FLEXOKI, FOCUS, PRINTER, FLATPAKS, TOOLS, ENTRIES, FILE_MANAGER, ONEPASSWORD_TRAY, wallpaper_sync, GNOME_WALLPAPERS],
)
