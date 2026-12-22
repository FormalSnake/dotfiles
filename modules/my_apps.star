load("//lib/paths.star", "IMAGES", "STORE")

# The apps I make, one version for every host. NativeDesktop comes in through each app's Cargo.lock.

# `rust` is what builds it on Linux: rustup follows a rust-toolchain.toml, else the distro's cargo.
APPS = {
    "messages": {"title": "Messages", "rev": "c51a96332f874a9665a8b81be81763ea70ff12b5", "icon": "packaging/linux/dev.formalsnake.messages.png", "rust": "rustup"},
    "formalmusic": {"title": "FormalMusic", "rev": "4aeef799e584f6a69a40eef9fb69d92f73b1611d", "icon": "packaging/icon.png", "rust": "cargo"},
    "formalnotes": {"title": "Formal Notes", "rev": "3b664864da8c08cdfdd54fbd98f70bda6679a7c1", "icon": "packaging/icon.png", "rust": "rustup", "desktop": "dev.formalsnake.formalnotes"},
    # `dbus` names D-Bus services the app ships in packaging/linux, `portal` its xdg-desktop-portal backend.
    "trove": {"title": "Trove", "rev": "f4b2889e9d81dda0b2c253545b8def33314f27dd", "icon": "packaging/icon.png", "rust": "rustup", "desktop": "dev.formalsnake.trove",
              "dbus": ["org.freedesktop.impl.portal.desktop.trove", "org.freedesktop.FileManager1"], "portal": "trove"},
}

ND_DEPS = {
    "opensuse-tumbleweed": [
        "gcc", "gcc-c++", "make", "pkgconf", "git-core", "curl", "tar", "xz", "fontconfig-devel",
        "freetype2-devel", "libxkbcommon-devel", "libxkbcommon-x11-devel", "wayland-devel", "vulkan-devel",
        "libX11-devel", "alsa-devel", "dbus-1-devel", "libopenssl-devel",
    ],
    "cachyos": [
        "gcc", "make", "pkgconf", "git", "curl", "tar", "xz", "fontconfig", "freetype2", "libxkbcommon",
        "libxkbcommon-x11", "wayland", "vulkan-icd-loader", "vulkan-headers", "libx11", "alsa-lib", "dbus",
        "openssl",
    ],
    "arch": [
        "gcc", "g++", "make", "pkgconf", "git", "curl", "ca-certificates", "tar", "xz-utils", "libfontconfig-dev",
        "libfreetype-dev", "libxkbcommon-dev", "libxkbcommon-x11-dev", "libwayland-dev", "libvulkan-dev",
        "libx11-dev", "libasound2-dev", "libdbus-1-dev", "libssl-dev",
    ],
}

# libghostty-vt builds with zig 0.16.0.
ZIG = "https://ziglang.org/download/0.16.0/zig-%s-linux-0.16.0.tar.xz"

# The AppImage's bundled libs are older copies of the distro's, so only the binaries are kept.
KOPUZ_LINUX = """set -e
cd "$FSPEC_SRC"
chmod +x kopuz
./kopuz --appimage-extract >/dev/null
for b in kopuz kopuzd kopuzctl; do install -Dm755 squashfs-root/usr/bin/$b "$FSPEC_OUT/bin/$b"; done
install -Dm644 squashfs-root/kopuz.desktop "$FSPEC_OUT/applications/kopuz.desktop"
install -Dm644 squashfs-root/usr/share/icons/hicolor/440x440/apps/kopuz.png "$FSPEC_OUT/icons/hicolor/440x440/apps/kopuz.png"
"""
KOPUZ_SHARE = ["applications/kopuz.desktop", "icons/hicolor/440x440/apps/kopuz.png"]

def _sh(*steps):
    return ["sh", "-c", " && ".join(["set -e", 'cd "$FSPEC_SRC"'] + list(steps))]

def _plist(name, title):
    return "".join([
        '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>',
        "<key>CFBundleDevelopmentRegion</key><string>en</string>",
        "<key>CFBundleExecutable</key><string>%s</string>" % name,
        "<key>CFBundleIdentifier</key><string>dev.formalsnake.%s</string>" % name,
        "<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>",
        "<key>CFBundleName</key><string>%s</string>" % title,
        "<key>CFBundleDisplayName</key><string>%s</string>" % title,
        "<key>CFBundlePackageType</key><string>APPL</string>",
        "<key>CFBundleShortVersionString</key><string>0.1.0</string>",
        "<key>CFBundleVersion</key><string>0.1.0</string>",
        "<key>CFBundleIconFile</key><string>AppIcon</string>",
        "<key>LSMinimumSystemVersion</key><string>14.0</string>",
        "<key>NSPrincipalClass</key><string>NSApplication</string>",
        "<key>NSHighResolutionCapable</key><true/>",
        # A Dock launch has no Homebrew on PATH, and the apps shell out to ffmpeg.
        "<key>LSEnvironment</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>",
        "</dict></plist>",
    ])

def _nd_app(host, name, app):
    """A NativeDesktop app built from source: a bundle like its nix package made on a Mac,
    the bare binary on Linux."""
    url = "https://github.com/" + app.get("repo", "FormalStudio/" + name)
    if host.platform.is_linux:
        # Debian's cargo is older than some of these ask for.
        debian = host.distro == "arch"
        steps = (["rustup -q default stable"] if debian else []) + [
            'mkdir -p "$FSPEC_SRC.zig"',
            'curl -fsSL %s | tar -xJ -C "$FSPEC_SRC.zig" --strip-components 1' % (ZIG % host.platform.arch),
            'PATH="$FSPEC_SRC.zig:$PATH" cargo build --release --locked --package ' + name,
            'install -Dm755 target/release/%s "$FSPEC_OUT/bin/%s"' % (name, name),
        ]
        share = {}
        desktop = app.get("desktop")
        if desktop:
            entry = "applications/%s.desktop" % desktop
            icon = "icons/hicolor/512x512/apps/%s.png" % desktop
            steps += [
                'install -Dm644 packaging/linux/%s.png "$FSPEC_OUT/%s"' % (desktop, icon),
                'install -Dm644 packaging/linux/%s.desktop "$FSPEC_OUT/%s"' % (desktop, entry),
            ]
            share[entry] = entry
            share[icon] = icon
        # D-Bus runs Exec as written, so it names the store's link to the binary.
        for service in app.get("dbus", []):
            dest = "dbus-1/services/%s.service" % service
            steps += [
                'mkdir -p "$FSPEC_OUT/dbus-1/services"',
                "sed 's|^Exec=/usr/bin/%s |Exec=%s/%s |' packaging/linux/%s.service > \"$FSPEC_OUT/%s\"" % (name, STORE, name, service, dest),
            ]
            share[dest] = dest
        portal = app.get("portal")
        if portal:
            dest = "xdg-desktop-portal/portals/%s.portal" % portal
            steps.append('install -Dm644 packaging/linux/%s.portal "$FSPEC_OUT/%s"' % (portal, dest))
            share[dest] = dest
        return pkg(
            name,
            source = git(url, rev = app["rev"], image = IMAGES[host.distro], deps = ["rustup" if debian else app["rust"]] + ND_DEPS[host.distro]),
            build = _sh(*steps),
            share = share,
        )
    title, icon = app["title"], app["icon"]
    contents = "$FSPEC_OUT/%s.app/Contents" % title
    return pkg(
        name,
        source = git(url, rev = app["rev"]),
        build = _sh(
            "cargo build --release --locked --package " + name,
            "mkdir -p \"%s/MacOS\" \"%s/Resources\" \"$FSPEC_OUT/bin\"" % (contents, contents),
            "printf '%%s' '%s' > \"%s/Info.plist\"" % (_plist(name, title), contents),
            "printf 'APPL????' > \"%s/PkgInfo\"" % contents,
            # macOS 26's sips fails writing a 1024px PNG straight to icns; iconutil takes an iconset.
            "mkdir -p \"$FSPEC_SRC.iconset\"",
            "for s in 16 32 128 256 512; do sips -z $s $s %s --out \"$FSPEC_SRC.iconset/icon_${s}x${s}.png\" > /dev/null; sips -z $((s*2)) $((s*2)) %s --out \"$FSPEC_SRC.iconset/icon_${s}x${s}@2x.png\" > /dev/null; done" % (icon, icon),
            "iconutil -c icns \"$FSPEC_SRC.iconset\" -o \"%s/Resources/AppIcon.icns\"" % contents,
            "cp target/release/%s \"%s/MacOS/%s\"" % (name, contents, name),
            "ln -s \"../%s.app/Contents/MacOS/%s\" \"$FSPEC_OUT/bin/%s\"" % (title, name, name),
        ),
        apps = [title + ".app"],
    )

def meshtop(mac = False, apps = None):
    """meshtop. A Mac build adds Meshtop Desktop.app, the helper behind `meshtop desktop stream`.

    `apps` copies the helper into /Applications; without it meshtop finds it next to its own bin.
    """
    source = git("https://github.com/FormalSnake/meshtop", rev = "5a94c33d2122058d02c425a0e3f4f8ed279c25c8")
    if not mac:
        return pkg("meshtop", source = source)
    return pkg(
        "meshtop",
        source = source,
        build = _sh(
            "cargo build --release --locked --package meshtop",
            "mkdir -p \"$FSPEC_OUT/bin\"",
            "cp target/release/meshtop \"$FSPEC_OUT/bin/meshtop\"",
            # Signed with the certificate in ~/.claude/secrets/canarycode-signing: macOS keeps the
            # app's Screen Recording switch by signature, and an unsigned build turns it off.
            "sh desktop-helper/build.sh \"$FSPEC_OUT\"",
            'codesign -d --verbose=4 "$FSPEC_OUT/Meshtop Desktop.app" 2>&1 | grep -qx "Authority=CanaryCode Self-Signed" || { echo "Meshtop Desktop requires a signing certificate" >&2; exit 1; }',
        ),
        **({"apps": apps} if apps else {})
    )

# The daemon FormalMusic plays through, from the Kopuz revision its Cargo.toml pins. Elsewhere it
# comes with kopuz.
KOPUZD = pkg(
    "kopuzd",
    source = git(
        "https://github.com/Kopuz-org/kopuz",
        rev = "0a316dc257876aa4c2c4031f4a65113f20cd21ca",
        image = IMAGES["arch"],
        deps = [
            "rustup", "gcc", "g++", "make", "cmake", "clang", "libclang-dev", "pkgconf", "git", "curl",
            "ca-certificates", "perl", "libasound2-dev", "libssl-dev",
        ],
    ),
    build = _sh(
        "cargo build --release --locked --package kopuz-kopuzd --bin kopuzd",
        'install -Dm755 target/release/kopuzd "$FSPEC_OUT/bin/kopuzd"',
    ),
)

def my_apps(host):
    linux = host.platform.is_linux
    # kopuz has no ARM Linux release, and the one ARM Linux host can boot macOS for a Mac app.
    arm_linux = linux and host.platform.arch == "aarch64"
    return [_nd_app(host, name, app) for name, app in APPS.items() if linux or not app.get("linux_only")] + ([KOPUZD] if arm_linux else [
        # A desktop music player, released as a Linux AppImage.
        # The AppImage carries its own kopuzd.
        pkg(
            "kopuz",
            source = github("Kopuz-org/kopuz", asset = "Kopuz_*_x86_64.AppImage"),
            build = ["sh", "-c", KOPUZ_LINUX],
            share = {p: p for p in KOPUZ_SHARE},
        ),
    ] if linux else [
        pkg("kopuz", source = github("Kopuz-org/kopuz", asset = "Kopuz_*_aarch64.dmg"), apps = ["Kopuz.app"]),
    ]) + [
        meshtop(mac = not linux, apps = ["Meshtop Desktop.app"]),
    ] + ([
        # Runs Mac apps; mac(...) packages install through it.
        pkg("atoll", version = "0.1.10", source = github("FormalStudio/atoll")),
    ] if linux and not arm_linux else [])
