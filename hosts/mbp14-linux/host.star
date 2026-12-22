load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//hosts/mbp14-linux/scroll/scroll.star", "SCROLL")
load("//lib/tree.star", "tree")
load("//modules/apps.star", "apps")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/home/home.star", "home")
load("//modules/home/sunbird.star", "sunbird")
load("//modules/linux/ghostty.star", "GHOSTTY")
load("//modules/linux/packages.star", "for_distro")
load("//modules/linux/secrets.star", "linux_secrets")
load("//modules/linux/store.star", "FONTS")
load("//modules/my_apps.star", "meshtop")
load("//modules/tools.star", "cli", "tools")

# The mbp14 booted into Aurora Silicon on Arch Linux ARM: a dev client with GNOME, like its macOS
# side. The FormalWM desktop layer (linux(), home()'s desktop files) stays off it: greetd would
# replace GDM, and EasyEffects would sit in front of the speaker protection Aurora generates into
# ~/.config/pipewire and ~/.config/wireplumber.

GNOME = [
    "gdm", "gnome-shell-aurora", "mutter-aurora", "gnome-control-center-aurora", "gnome-settings-daemon-aurora",
    "aurora-gnome-topbar", "gnome-keyring", "gnome-tweaks", "gnome-extensions-app", "nautilus", "gvfs",
    "xdg-desktop-portal-gnome", "xorg-xwayland-aurora",
]

# corepack: Arch ships it apart from nodejs, and the pnpm shim in modules/tools.star runs it.
PACKAGES = GNOME + for_distro("arch", cli("linux") + [
    "gcc", "make", "pkgconf", "rustup", "tree-sitter", "tar", "openssh", "docker", "corepack", "flatpak",
    "wl-clipboard", "socat", "usbutils",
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
] + tree(["hosts/mbp14-linux/rootfs/"])

mbp14_linux = host(
    name = "mbp14-linux",
    platform = "aarch64-linux",
    system = arch(hardware = "aurora-silicon", packages = PACKAGES),
    locale = "en_US.UTF-8",
    timezone = "Atlantic/Canary",
    users = [user("kyandesutter", uid = 1000, shell = "fish", groups = ["wheel", "docker"])],
    modules = [fspec, SYSTEM, linux_secrets(), tools, meshtop(), apps, home(desktop = False), fastfetch, FONTS, GHOSTTY, sunbird, SCROLL],
)
