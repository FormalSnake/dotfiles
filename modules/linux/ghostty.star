load("//lib/paths.star", "STORE")
load("//modules/linux/store.star", "sh")

# Arch Linux ARM does not package Ghostty, so this is Ubuntu's. It finds its themes and terminfo
# next to its own bin. The desktop entry starts the store's command: the .deb's names one on PATH,
# and D-Bus would look for it in /usr/bin.
BUILD = """set -e
cd "$FSPEC_SRC"
bsdtar -xf ghostty "data.tar.*"
bsdtar -xf data.tar.* -C "$FSPEC_OUT" --strip-components 2 ./usr
sed -i 's|^\\(Try\\)\\{0,1\\}Exec=ghostty|\\1Exec=%s/ghostty|; s|^DBusActivatable=true|DBusActivatable=false|' "$FSPEC_OUT/share/applications/com.mitchellh.ghostty.desktop"
""" % STORE

SHARE = ["applications/com.mitchellh.ghostty.desktop"] + [
    "icons/hicolor/%s/apps/com.mitchellh.ghostty.png" % s
    for s in ["16x16", "32x32", "128x128", "256x256", "512x512"]
]

GHOSTTY = pkg(
    "ghostty",
    version = "1.4.0-0-ppa2",
    source = github("mkasberg/ghostty-ubuntu", asset = "ghostty_*_arm64_26.04.deb"),
    build = sh(BUILD),
    share = {p: "share/" + p for p in SHARE},
)
