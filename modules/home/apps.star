load("//modules/linux/store.star", "sh")

# Stubs registerLinuxConfig, which rewrote Beeper.desktop on every launch. The stub is padded to
# the module's size so the asar header stays valid; Electron checks asar integrity only on macOS
# and Windows.
BEEPER_BUILD = """set -e
cd "$FSPEC_SRC"
chmod +x beeper
./beeper --appimage-extract >/dev/null
python3 - squashfs-root/resources/app.asar <<'PY'
import json, struct, sys
with open(sys.argv[1], "r+b") as f:
    head = f.read(16)
    base = 8 + struct.unpack_from("<I", head, 4)[0]
    header = json.loads(f.read(struct.unpack_from("<I", head, 12)[0]))
    main = header["files"]["build"]["files"]["main"]["files"]
    (name,) = [n for n in main if n.startswith("linux-") and n.endswith(".mjs")]
    stub = b"export function registerLinuxConfig(){}"
    assert len(stub) <= main[name]["size"]
    f.seek(base + int(main[name]["offset"]))
    f.write(stub.ljust(main[name]["size"]))
PY
cp -a squashfs-root/. "$FSPEC_OUT/"
mkdir -p "$FSPEC_OUT/bin"
printf '#!/bin/sh\nexec "$(dirname "$(readlink -f "$0")")/../AppRun" "$@"\n' > "$FSPEC_OUT/bin/beeper"
chmod +x "$FSPEC_OUT/bin/beeper"
"""

FLATPAKS = [
    pkg("signal", source = flatpak("org.signal.Signal")),
    # Its title bar is GTK3's: the theme, its colours and the fonts, which are links into the store.
    lambda host: pkg("adw-gtk3-dark-flatpak", source = flatpak("org.gtk.Gtk3theme.adw-gtk3-dark/%s/3.22" % host.platform.arch)),
    # The password store keeps Signal's database key in gnome-keyring, which the login unlocks,
    # instead of plaintext.
    file(
        "~/.local/share/flatpak/overrides/org.signal.Signal",
        content = "[Context]\nfilesystems=xdg-config/gtk-3.0:ro;/opt/fspec/store:ro;\n\n[Environment]\nSIGNAL_PASSWORD_STORE=gnome-libsecret\n",
    ),
    pkg("apostrophe", source = flatpak("org.gnome.gitlab.somas.Apostrophe")),
    # Remote desktop into a Sunshine host.
    pkg("moonlight", source = flatpak("com.moonlight_stream.Moonlight")),
]

# x86 only.
LADYBIRD = [
    pkg("ladybird", source = flatpak(
        "org.ladybird.Ladybird",
        remote = "ladybird",
        repo = "https://flatpak.ladybird.org/ladybird.flatpakrepo",
    )),
]

TOOLS = [
    # The distro's rustup starts with no default toolchain.
    lambda host: file("~/.rustup/settings.toml", mode = "patch", owns = {"default_toolchain": "stable-%s-unknown-linux-gnu" % host.platform.arch}),
    # Its releases carry only darwin assets.
    pkg("lumen", source = git("https://github.com/jnsahaj/lumen", rev = "4ad27231c3614e3f2acbc07bc794a4e8fde06fbf")),
    lambda host: pkg(
        "beeper",
        source = url("https://beeper-desktop.download.beeper.com/builds/Beeper-4.3.73-%s.AppImage" % ("arm64" if host.platform.arch == "aarch64" else "x86_64")),
        build = sh(BEEPER_BUILD),
    ),
]
