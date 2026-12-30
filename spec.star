# Generated from the private spec by modules/publish/export.py. Do not edit: the next
# export overwrites it. One host per platform, holding every package a real host builds
# from source there, so the workflow beside this file fills the cache those hosts pull from.

AARCH64_DARWIN = [
    pkg("clipssh", source = git(**{
        "url": "https://github.com/samuellawrentz/clipssh",
        "rev": "c7f4e8ddcf102302c6375ba51534c7505ddc2616"
    }), build = [
        "sh",
        "-c",
        "mkdir -p $FSPEC_OUT/bin && install -m755 $FSPEC_SRC/clipssh $FSPEC_OUT/bin/clipssh"
    ]),
    pkg("fast", source = git(**{
        "url": "https://github.com/maaslalani/fast",
        "rev": "26d8fc9c189ba748c68f8930af11dee5c2467f7e",
        "deps": [
            "go"
        ]
    })),
    pkg("fetch", source = git(**{
        "url": "https://github.com/areofyl/fetch",
        "rev": "7b19d22c2d8e4b7b2295cc625c9fdf87adcabbcd"
    })),
    pkg("formalmusic", source = git(**{
        "url": "https://github.com/FormalStudio/formalmusic",
        "rev": "4aeef799e584f6a69a40eef9fb69d92f73b1611d"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && cargo build --release --locked --package formalmusic && mkdir -p \"$FSPEC_OUT/FormalMusic.app/Contents/MacOS\" \"$FSPEC_OUT/FormalMusic.app/Contents/Resources\" \"$FSPEC_OUT/bin\" && printf '%s' '<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleDevelopmentRegion</key><string>en</string><key>CFBundleExecutable</key><string>formalmusic</string><key>CFBundleIdentifier</key><string>dev.formalsnake.formalmusic</string><key>CFBundleInfoDictionaryVersion</key><string>6.0</string><key>CFBundleName</key><string>FormalMusic</string><key>CFBundleDisplayName</key><string>FormalMusic</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>0.1.0</string><key>CFBundleVersion</key><string>0.1.0</string><key>CFBundleIconFile</key><string>AppIcon</string><key>LSMinimumSystemVersion</key><string>14.0</string><key>NSPrincipalClass</key><string>NSApplication</string><key>NSHighResolutionCapable</key><true/><key>LSEnvironment</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict></dict></plist>' > \"$FSPEC_OUT/FormalMusic.app/Contents/Info.plist\" && printf 'APPL????' > \"$FSPEC_OUT/FormalMusic.app/Contents/PkgInfo\" && mkdir -p \"$FSPEC_SRC.iconset\" && for s in 16 32 128 256 512; do sips -z $s $s packaging/icon.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}.png\" > /dev/null; sips -z $((s*2)) $((s*2)) packaging/icon.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}@2x.png\" > /dev/null; done && iconutil -c icns \"$FSPEC_SRC.iconset\" -o \"$FSPEC_OUT/FormalMusic.app/Contents/Resources/AppIcon.icns\" && cp target/release/formalmusic \"$FSPEC_OUT/FormalMusic.app/Contents/MacOS/formalmusic\" && ln -s \"../FormalMusic.app/Contents/MacOS/formalmusic\" \"$FSPEC_OUT/bin/formalmusic\""
    ]),
    pkg("formalnotes", source = git(**{
        "url": "https://github.com/FormalStudio/formalnotes",
        "rev": "3b664864da8c08cdfdd54fbd98f70bda6679a7c1"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && cargo build --release --locked --package formalnotes && mkdir -p \"$FSPEC_OUT/Formal Notes.app/Contents/MacOS\" \"$FSPEC_OUT/Formal Notes.app/Contents/Resources\" \"$FSPEC_OUT/bin\" && printf '%s' '<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleDevelopmentRegion</key><string>en</string><key>CFBundleExecutable</key><string>formalnotes</string><key>CFBundleIdentifier</key><string>dev.formalsnake.formalnotes</string><key>CFBundleInfoDictionaryVersion</key><string>6.0</string><key>CFBundleName</key><string>Formal Notes</string><key>CFBundleDisplayName</key><string>Formal Notes</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>0.1.0</string><key>CFBundleVersion</key><string>0.1.0</string><key>CFBundleIconFile</key><string>AppIcon</string><key>LSMinimumSystemVersion</key><string>14.0</string><key>NSPrincipalClass</key><string>NSApplication</string><key>NSHighResolutionCapable</key><true/><key>LSEnvironment</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict></dict></plist>' > \"$FSPEC_OUT/Formal Notes.app/Contents/Info.plist\" && printf 'APPL????' > \"$FSPEC_OUT/Formal Notes.app/Contents/PkgInfo\" && mkdir -p \"$FSPEC_SRC.iconset\" && for s in 16 32 128 256 512; do sips -z $s $s packaging/icon.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}.png\" > /dev/null; sips -z $((s*2)) $((s*2)) packaging/icon.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}@2x.png\" > /dev/null; done && iconutil -c icns \"$FSPEC_SRC.iconset\" -o \"$FSPEC_OUT/Formal Notes.app/Contents/Resources/AppIcon.icns\" && cp target/release/formalnotes \"$FSPEC_OUT/Formal Notes.app/Contents/MacOS/formalnotes\" && ln -s \"../Formal Notes.app/Contents/MacOS/formalnotes\" \"$FSPEC_OUT/bin/formalnotes\""
    ]),
    pkg("messages", source = git(**{
        "url": "https://github.com/FormalStudio/messages",
        "rev": "fff5bfcb7e18a1cc7e513c34dda223a8357f6541"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && cargo build --release --locked --package messages && mkdir -p \"$FSPEC_OUT/Messages.app/Contents/MacOS\" \"$FSPEC_OUT/Messages.app/Contents/Resources\" \"$FSPEC_OUT/bin\" && printf '%s' '<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleDevelopmentRegion</key><string>en</string><key>CFBundleExecutable</key><string>messages</string><key>CFBundleIdentifier</key><string>dev.formalsnake.messages</string><key>CFBundleInfoDictionaryVersion</key><string>6.0</string><key>CFBundleName</key><string>Messages</string><key>CFBundleDisplayName</key><string>Messages</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>0.1.0</string><key>CFBundleVersion</key><string>0.1.0</string><key>CFBundleIconFile</key><string>AppIcon</string><key>LSMinimumSystemVersion</key><string>14.0</string><key>NSPrincipalClass</key><string>NSApplication</string><key>NSHighResolutionCapable</key><true/><key>LSEnvironment</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict></dict></plist>' > \"$FSPEC_OUT/Messages.app/Contents/Info.plist\" && printf 'APPL????' > \"$FSPEC_OUT/Messages.app/Contents/PkgInfo\" && mkdir -p \"$FSPEC_SRC.iconset\" && for s in 16 32 128 256 512; do sips -z $s $s packaging/linux/dev.formalsnake.messages.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}.png\" > /dev/null; sips -z $((s*2)) $((s*2)) packaging/linux/dev.formalsnake.messages.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}@2x.png\" > /dev/null; done && iconutil -c icns \"$FSPEC_SRC.iconset\" -o \"$FSPEC_OUT/Messages.app/Contents/Resources/AppIcon.icns\" && cp target/release/messages \"$FSPEC_OUT/Messages.app/Contents/MacOS/messages\" && ln -s \"../Messages.app/Contents/MacOS/messages\" \"$FSPEC_OUT/bin/messages\""
    ]),
    pkg("tmux-agent-sidebar", source = git(**{
        "url": "https://github.com/hiroppy/tmux-agent-sidebar",
        "rev": "2cff1cb955363394f8dd9c52d040d027536cfbd8"
    })),
    pkg("trove", source = git(**{
        "url": "https://github.com/FormalStudio/trove",
        "rev": "26d0afa4496f9af836b0d4609cd23bbbdfe9b96f"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && cargo build --release --locked --package trove && mkdir -p \"$FSPEC_OUT/Trove.app/Contents/MacOS\" \"$FSPEC_OUT/Trove.app/Contents/Resources\" \"$FSPEC_OUT/bin\" && printf '%s' '<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleDevelopmentRegion</key><string>en</string><key>CFBundleExecutable</key><string>trove</string><key>CFBundleIdentifier</key><string>dev.formalsnake.trove</string><key>CFBundleInfoDictionaryVersion</key><string>6.0</string><key>CFBundleName</key><string>Trove</string><key>CFBundleDisplayName</key><string>Trove</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>0.1.0</string><key>CFBundleVersion</key><string>0.1.0</string><key>CFBundleIconFile</key><string>AppIcon</string><key>LSMinimumSystemVersion</key><string>14.0</string><key>NSPrincipalClass</key><string>NSApplication</string><key>NSHighResolutionCapable</key><true/><key>LSEnvironment</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict></dict></plist>' > \"$FSPEC_OUT/Trove.app/Contents/Info.plist\" && printf 'APPL????' > \"$FSPEC_OUT/Trove.app/Contents/PkgInfo\" && mkdir -p \"$FSPEC_SRC.iconset\" && for s in 16 32 128 256 512; do sips -z $s $s packaging/icon.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}.png\" > /dev/null; sips -z $((s*2)) $((s*2)) packaging/icon.png --out \"$FSPEC_SRC.iconset/icon_${s}x${s}@2x.png\" > /dev/null; done && iconutil -c icns \"$FSPEC_SRC.iconset\" -o \"$FSPEC_OUT/Trove.app/Contents/Resources/AppIcon.icns\" && cp target/release/trove \"$FSPEC_OUT/Trove.app/Contents/MacOS/trove\" && ln -s \"../Trove.app/Contents/MacOS/trove\" \"$FSPEC_OUT/bin/trove\""
    ]),
]

AARCH64_LINUX = [
    pkg("aurora-focus", source = git(**{
        "url": "https://github.com/AxxzyWasTaken/aurora-focus",
        "rev": "bd21aa4e5923f03b774c571e0cb3f7a09494ab6f"
    }), build = [
        "sh",
        "-c",
        "install -Dm755 \"$FSPEC_SRC/aurora-focus\" \"$FSPEC_OUT/bin/aurora-focus\" && install -Dm644 -t \"$FSPEC_OUT/bin/backends\" \"$FSPEC_SRC\"/backends/*.py \"$FSPEC_SRC/backends/kwin.js\" && cp -r \"$FSPEC_SRC/gnome-extension\" \"$FSPEC_OUT/extension\""
    ]),
    pkg("clipssh", source = git(**{
        "url": "https://github.com/samuellawrentz/clipssh",
        "rev": "c7f4e8ddcf102302c6375ba51534c7505ddc2616"
    }), build = [
        "sh",
        "-c",
        "install -Dm755 $FSPEC_SRC/clipssh $FSPEC_OUT/bin/clipssh"
    ]),
    pkg("colloid-icon-theme", source = git(**{
        "url": "https://github.com/vinceliuice/Colloid-icon-theme",
        "rev": "e3a8f89fac888af715233f8f8ef0a5b1e350f0dd",
        "deps": [
            "bash",
            "sed",
            "findutils",
            "gtk-update-icon-cache"
        ],
        "image": "docker.io/library/debian:trixie"
    }), build = [
        "sh",
        "-c",
        "cd \"$FSPEC_SRC\" && mkdir -p \"$FSPEC_OUT/icons\" && bash ./install.sh -d \"$FSPEC_OUT/icons\" -s default -t default"
    ]),
    pkg("fast", source = git(**{
        "url": "https://github.com/maaslalani/fast",
        "rev": "26d8fc9c189ba748c68f8930af11dee5c2467f7e"
    })),
    pkg("fetch", source = git(**{
        "url": "https://github.com/areofyl/fetch",
        "rev": "7b19d22c2d8e4b7b2295cc625c9fdf87adcabbcd"
    })),
    pkg("formalshell", source = git(**{
        "url": "https://github.com/FormalStudio/FormalShell",
        "rev": "41f67e46d66df1ac3e046dd1be32becb6ebd4694",
        "image": "docker.io/library/debian:bookworm"
    }), build = [
        "sh",
        "-c",
        "WORK=\"$FSPEC_CACHE\" bash \"$FSPEC_SRC/dev/tarball.sh\" \"$FSPEC_OUT.tar\" && tar -xzf \"$FSPEC_OUT.tar\"/formalshell-*-linux.tar.gz -C \"$FSPEC_OUT\" && rm -rf \"$FSPEC_OUT.tar\""
    ]),
    pkg("fspec", source = git(**{
        "url": "https://github.com/FormalStudio/formalspec",
        "rev": "main",
        "deps": [
            "build-base"
        ],
        "image": "docker.io/library/rust:1.91-alpine3.22@sha256:8efbfb788786eeb127adc581394349c5fb567712156e0f8c2e499acadbc23756",
        "paths": [
            "crates",
            "Cargo.toml",
            "Cargo.lock"
        ]
    }), build = [
        "sh",
        "-c",
        "cd \"$FSPEC_SRC\" && t=\"$(uname -m)-unknown-linux-musl\" && cargo build --release --locked --target \"$t\" -p fspec && install -Dm755 \"target/$t/release/fspec\" \"$FSPEC_OUT/bin/fspec\""
    ]),
    pkg("kopuz", source = git(**{
        "url": "https://github.com/Kopuz-org/kopuz",
        "rev": "6c2ddb77e4970fceceb00b74a85b8badad8cedec",
        "deps": [
            "rustup",
            "cmake",
            "clang",
            "libopus-dev",
            "libxcb1-dev",
            "gcc",
            "g++",
            "make",
            "pkgconf",
            "git",
            "curl",
            "ca-certificates",
            "tar",
            "xz-utils",
            "libfontconfig-dev",
            "libfreetype-dev",
            "libxkbcommon-dev",
            "libxkbcommon-x11-dev",
            "libwayland-dev",
            "libvulkan-dev",
            "libx11-dev",
            "libasound2-dev",
            "libdbus-1-dev",
            "libssl-dev"
        ],
        "image": "docker.io/library/debian:trixie"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && bash scripts/pin-frontend.sh apps/kopuz && export SQLX_OFFLINE=true KOPUZ_FLAVOR=stable CARGO_TARGET_DIR=\"$FSPEC_SRC/target\" && cargo build --locked --release -p kopuz-kopuzd -p kopuz-ctl && cargo build --locked --release --manifest-path apps/kopuz/Cargo.toml -p kopuz && install -Dm755 -t \"$FSPEC_OUT/bin\" target/release/kopuz target/release/kopuzd target/release/kopuzctl && install -Dm644 data/moe.kopuz.kopuz.desktop \"$FSPEC_OUT/applications/moe.kopuz.kopuz.desktop\" && install -Dm644 apps/kopuz/assets/logo.svg \"$FSPEC_OUT/icons/hicolor/scalable/apps/moe.kopuz.kopuz.svg\""
    ]),
    pkg("lumen", source = git(**{
        "url": "https://github.com/jnsahaj/lumen",
        "rev": "4ad27231c3614e3f2acbc07bc794a4e8fde06fbf"
    })),
    pkg("meshtop", source = git(**{
        "url": "https://github.com/FormalSnake/meshtop",
        "rev": "3d4504fbacb532921870d2caa2d6e5d3e6e3ed77"
    })),
    pkg("messages", source = git(**{
        "url": "https://github.com/FormalStudio/messages",
        "rev": "fff5bfcb7e18a1cc7e513c34dda223a8357f6541",
        "deps": [
            "rustup",
            "gcc",
            "g++",
            "make",
            "pkgconf",
            "git",
            "curl",
            "ca-certificates",
            "tar",
            "xz-utils",
            "libfontconfig-dev",
            "libfreetype-dev",
            "libxkbcommon-dev",
            "libxkbcommon-x11-dev",
            "libwayland-dev",
            "libvulkan-dev",
            "libx11-dev",
            "libasound2-dev",
            "libdbus-1-dev",
            "libssl-dev"
        ],
        "image": "docker.io/library/debian:trixie"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && rustup -q default stable && mkdir -p \"$FSPEC_SRC.zig\" && curl -fsSL https://ziglang.org/download/0.16.0/zig-aarch64-linux-0.16.0.tar.xz | tar -xJ -C \"$FSPEC_SRC.zig\" --strip-components 1 && PATH=\"$FSPEC_SRC.zig:$PATH\" cargo build --release --locked --package messages && install -Dm755 target/release/messages \"$FSPEC_OUT/bin/messages\""
    ]),
    pkg("trove", source = git(**{
        "url": "https://github.com/FormalStudio/trove",
        "rev": "26d0afa4496f9af836b0d4609cd23bbbdfe9b96f",
        "deps": [
            "rustup",
            "gcc",
            "g++",
            "make",
            "pkgconf",
            "git",
            "curl",
            "ca-certificates",
            "tar",
            "xz-utils",
            "libfontconfig-dev",
            "libfreetype-dev",
            "libxkbcommon-dev",
            "libxkbcommon-x11-dev",
            "libwayland-dev",
            "libvulkan-dev",
            "libx11-dev",
            "libasound2-dev",
            "libdbus-1-dev",
            "libssl-dev"
        ],
        "image": "docker.io/library/debian:trixie"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && rustup -q default stable && mkdir -p \"$FSPEC_SRC.zig\" && curl -fsSL https://ziglang.org/download/0.16.0/zig-aarch64-linux-0.16.0.tar.xz | tar -xJ -C \"$FSPEC_SRC.zig\" --strip-components 1 && PATH=\"$FSPEC_SRC.zig:$PATH\" cargo build --release --locked --package trove && install -Dm755 target/release/trove \"$FSPEC_OUT/bin/trove\" && install -Dm644 packaging/linux/dev.formalsnake.trove.png \"$FSPEC_OUT/icons/hicolor/512x512/apps/dev.formalsnake.trove.png\" && install -Dm644 packaging/linux/dev.formalsnake.trove.desktop \"$FSPEC_OUT/applications/dev.formalsnake.trove.desktop\" && mkdir -p \"$FSPEC_OUT/dbus-1/services\" && sed 's|^Exec=/usr/bin/trove |Exec=/opt/fspec/current/bin/trove |' packaging/linux/org.freedesktop.impl.portal.desktop.trove.service > \"$FSPEC_OUT/dbus-1/services/org.freedesktop.impl.portal.desktop.trove.service\" && mkdir -p \"$FSPEC_OUT/dbus-1/services\" && sed 's|^Exec=/usr/bin/trove |Exec=/opt/fspec/current/bin/trove |' packaging/linux/org.freedesktop.FileManager1.service > \"$FSPEC_OUT/dbus-1/services/org.freedesktop.FileManager1.service\" && install -Dm644 packaging/linux/trove.portal \"$FSPEC_OUT/xdg-desktop-portal/portals/trove.portal\""
    ]),
    pkg("uboot-j604", source = git(**{
        "url": "https://github.com/aurora-silicon/u-boot",
        "rev": "e4210140203277a7bed9546da5e958fd53d15e81",
        "deps": [
            "bc",
            "bison",
            "flex",
            "gcc",
            "make",
            "device-tree-compiler",
            "python3-dev",
            "python3-pyelftools",
            "python3-setuptools",
            "swig",
            "libssl-dev",
            "libgnutls28-dev"
        ],
        "image": "docker.io/library/debian:trixie"
    }), patches = [
        "patches/uboot-j604-keyboard.patch"
    ], build = [
        "sh",
        "-c",
        "set -e\ncd \"$FSPEC_SRC\"\nexport SOURCE_DATE_EPOCH=1798040304\nprintf -- '-aurora-src.%s-g%.12s\\n' \"$(date -u -d @$SOURCE_DATE_EPOCH +%Y%m%d%H%M%S)\" e4210140203277a7bed9546da5e958fd53d15e81 > .scmversion\nset -- make O=build-aurora CROSS_COMPILE= PYTHON3=/usr/bin/python3 HOSTCFLAGS=-DOPENSSL_ENGINE_STUBS\n\"$@\" apple_m1_defconfig\n\"$@\" -j\"$(nproc)\"\ninstall -Dm644 build-aurora/u-boot-nodtb.bin \"$FSPEC_OUT/u-boot-nodtb.bin\"\n"
    ]),
    pkg("wlrctl", source = git(**{
        "url": "https://git.sr.ht/~brocellous/wlrctl",
        "rev": "afe60da062ea315b92f2a9857e50b77e0b3a4b7e",
        "deps": [
            "meson",
            "ninja",
            "gcc",
            "pkgconf",
            "pkgconfig(wayland-client)",
            "pkgconfig(wayland-protocols)",
            "pkgconfig(xkbcommon)",
            "wayland-devel"
        ],
        "image": "registry.opensuse.org/opensuse/tumbleweed"
    }), build_flags = [
        "-Dwerror=false"
    ]),
]

X86_64_LINUX = [
    pkg("ancs4linux", source = git(**{
        "url": "https://github.com/pzmarzly/ancs4linux",
        "rev": "138451721ff10d3c8634b32656ae3d38a99b9163",
        "deps": [
            "python-pip",
            "python-hatchling"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), patches = [
        "patches/ancs4linux-0-metadata.patch",
        "patches/ancs4linux-authorize.patch"
    ], build = [
        "sh",
        "-c",
        "set -e\npython3 -m pip install --no-deps --no-build-isolation --target \"$FSPEC_OUT/lib\" \"$FSPEC_SRC\"\nmkdir -p \"$FSPEC_OUT/bin\"\nfor m in observer advertising ctl desktop_integration; do\n  c=\"$FSPEC_OUT/bin/ancs4linux-$(echo $m | tr _ -)\"\n  cat > \"$c\" <<EOF\n#!/bin/sh\nPYTHONPATH=\"\\$(dirname \"\\$(readlink -f \"\\$0\")\")/../lib\" exec /usr/bin/python3 -c 'from ancs4linux.$m.main import app; app()' \"\\$@\"\nEOF\n  chmod 755 \"$c\"\ndone\n"
    ]),
    pkg("clipssh", source = git(**{
        "url": "https://github.com/samuellawrentz/clipssh",
        "rev": "c7f4e8ddcf102302c6375ba51534c7505ddc2616"
    }), build = [
        "sh",
        "-c",
        "install -Dm755 $FSPEC_SRC/clipssh $FSPEC_OUT/bin/clipssh"
    ]),
    pkg("colloid-icon-theme", source = git(**{
        "url": "https://github.com/vinceliuice/Colloid-icon-theme",
        "rev": "e3a8f89fac888af715233f8f8ef0a5b1e350f0dd",
        "deps": [
            "bash",
            "sed",
            "findutils",
            "gtk-update-icon-cache"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "cd \"$FSPEC_SRC\" && mkdir -p \"$FSPEC_OUT/icons\" && bash ./install.sh -d \"$FSPEC_OUT/icons\" -s default -t default"
    ]),
    pkg("fast", source = git(**{
        "url": "https://github.com/maaslalani/fast",
        "rev": "26d8fc9c189ba748c68f8930af11dee5c2467f7e"
    })),
    pkg("fetch", source = git(**{
        "url": "https://github.com/areofyl/fetch",
        "rev": "7b19d22c2d8e4b7b2295cc625c9fdf87adcabbcd"
    })),
    pkg("formalboot", source = git(**{
        "url": "https://github.com/FormalStudio/formalboot",
        "rev": "e8b4b1a349e5993adac7a64a2d4fea00ebd44287",
        "deps": [
            "rust",
            "gcc"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "cargo build --release --locked && install -Dm755 target/release/formalboot \"$FSPEC_OUT/bin/formalboot\""
    ]),
    pkg("formalmusic", source = git(**{
        "url": "https://github.com/FormalStudio/formalmusic",
        "rev": "4aeef799e584f6a69a40eef9fb69d92f73b1611d",
        "deps": [
            "cargo",
            "gcc",
            "make",
            "pkgconf",
            "git",
            "curl",
            "tar",
            "xz",
            "fontconfig",
            "freetype2",
            "libxkbcommon",
            "libxkbcommon-x11",
            "wayland",
            "vulkan-icd-loader",
            "vulkan-headers",
            "libx11",
            "alsa-lib",
            "dbus",
            "openssl"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && mkdir -p \"$FSPEC_SRC.zig\" && curl -fsSL https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz | tar -xJ -C \"$FSPEC_SRC.zig\" --strip-components 1 && PATH=\"$FSPEC_SRC.zig:$PATH\" cargo build --release --locked --package formalmusic && install -Dm755 target/release/formalmusic \"$FSPEC_OUT/bin/formalmusic\""
    ]),
    pkg("formalnotes", source = git(**{
        "url": "https://github.com/FormalStudio/formalnotes",
        "rev": "3b664864da8c08cdfdd54fbd98f70bda6679a7c1",
        "deps": [
            "rustup",
            "gcc",
            "make",
            "pkgconf",
            "git",
            "curl",
            "tar",
            "xz",
            "fontconfig",
            "freetype2",
            "libxkbcommon",
            "libxkbcommon-x11",
            "wayland",
            "vulkan-icd-loader",
            "vulkan-headers",
            "libx11",
            "alsa-lib",
            "dbus",
            "openssl"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && mkdir -p \"$FSPEC_SRC.zig\" && curl -fsSL https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz | tar -xJ -C \"$FSPEC_SRC.zig\" --strip-components 1 && PATH=\"$FSPEC_SRC.zig:$PATH\" cargo build --release --locked --package formalnotes && install -Dm755 target/release/formalnotes \"$FSPEC_OUT/bin/formalnotes\" && install -Dm644 packaging/linux/dev.formalsnake.formalnotes.png \"$FSPEC_OUT/icons/hicolor/512x512/apps/dev.formalsnake.formalnotes.png\" && install -Dm644 packaging/linux/dev.formalsnake.formalnotes.desktop \"$FSPEC_OUT/applications/dev.formalsnake.formalnotes.desktop\""
    ]),
    pkg("formalos-chime", source = git(**{
        "url": "https://github.com/FormalSnake/dotfiles",
        "rev": "98ca1b6c069b2eb1029cc9b816b735bcc3251202"
    }), build = [
        "sh",
        "-c",
        "mkdir -p \"$FSPEC_OUT\" && python3 \"$FSPEC_SRC/modules/nixos/mixins/core/chime/chime.py\" \"$FSPEC_OUT/formalos-chime.wav\""
    ]),
    pkg("formalpacer", source = git(**{
        "url": "https://github.com/FormalStudio/FormalPacer",
        "rev": "65deb288b2a0b9a5c2e0ab7fab0c9699f1022886",
        "deps": [
            "rustup",
            "lib32-glibc",
            "lib32-gcc-libs",
            "gcc",
            "make",
            "pkgconf",
            "git",
            "curl",
            "tar",
            "xz",
            "fontconfig",
            "freetype2",
            "libxkbcommon",
            "libxkbcommon-x11",
            "wayland",
            "vulkan-icd-loader",
            "vulkan-headers",
            "libx11",
            "alsa-lib",
            "dbus",
            "openssl"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "set -e\ncd \"$FSPEC_SRC\"\nmkdir -p \"$FSPEC_SRC.zig\"\ncurl -fsSL https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz | tar -xJ -C \"$FSPEC_SRC.zig\" --strip-components 1\nexport PATH=\"$FSPEC_SRC.zig:$PATH\"\nrustup -q target add i686-unknown-linux-gnu\ncargo build --release --locked -p formalpacer -p formalpacer-layer -p formalpacer-gl\ncargo build --release --locked -p formalpacer-layer -p formalpacer-gl --target i686-unknown-linux-gnu\ninstall -Dm755 target/release/formalpacer \"$FSPEC_OUT/bin/formalpacer\"\ninstall -Dm755 -t \"$FSPEC_OUT/lib/formalpacer\" target/release/libformalpacer_layer.so target/release/libformalpacer_gl.so\ninstall -Dm755 -t \"$FSPEC_OUT/lib/formalpacer/i686\" target/i686-unknown-linux-gnu/release/libformalpacer_layer.so target/i686-unknown-linux-gnu/release/libformalpacer_gl.so\nmkdir -p \"$FSPEC_OUT/vulkan/implicit_layer.d\"\nsed 's|@LAYER_NAME@|VK_LAYER_FORMALSTUDIO_formalpacer|; s|@LIBRARY_PATH@|/opt/fspec/current/pkgs/formalpacer/lib/formalpacer/libformalpacer_layer.so|; s|@LIBRARY_ARCH@|64|' packaging/linux/formalpacer-layer.json.in > \"$FSPEC_OUT/vulkan/implicit_layer.d/formalpacer.json\"\nsed 's|@LAYER_NAME@|VK_LAYER_FORMALSTUDIO_formalpacer_32|; s|@LIBRARY_PATH@|/opt/fspec/current/pkgs/formalpacer/lib/formalpacer/i686/libformalpacer_layer.so|; s|@LIBRARY_ARCH@|32|' packaging/linux/formalpacer-layer.json.in > \"$FSPEC_OUT/vulkan/implicit_layer.d/formalpacer-32.json\"\ninstall -Dm644 packaging/linux/dev.formalsnake.formalpacer.desktop \"$FSPEC_OUT/applications/dev.formalsnake.formalpacer.desktop\"\ninstall -Dm644 packaging/linux/dev.formalsnake.formalpacer.png \"$FSPEC_OUT/icons/hicolor/512x512/apps/dev.formalsnake.formalpacer.png\"\n"
    ]),
    pkg("formalshell", source = git(**{
        "url": "https://github.com/FormalStudio/FormalShell",
        "rev": "41f67e46d66df1ac3e046dd1be32becb6ebd4694",
        "image": "docker.io/library/debian:bookworm"
    }), build = [
        "sh",
        "-c",
        "WORK=\"$FSPEC_CACHE\" bash \"$FSPEC_SRC/dev/tarball.sh\" \"$FSPEC_OUT.tar\" && tar -xzf \"$FSPEC_OUT.tar\"/formalshell-*-linux.tar.gz -C \"$FSPEC_OUT\" && rm -rf \"$FSPEC_OUT.tar\""
    ]),
    pkg("formalwm", source = git(**{
        "url": "https://github.com/FormalStudio/FormalShell",
        "rev": "41f67e46d66df1ac3e046dd1be32becb6ebd4694",
        "deps": [
            "rustup",
            "clang",
            "gcc",
            "gcc-c++",
            "make",
            "cmake",
            "pkgconf",
            "git-core",
            "wayland-devel",
            "wayland-protocols-devel",
            "libxkbcommon-devel",
            "systemd-devel",
            "libinput-devel",
            "libgbm-devel",
            "Mesa-libEGL-devel",
            "libglvnd-devel",
            "libpixman-1-0-devel",
            "seatd-devel",
            "libdrm-devel",
            "liblcms2-devel",
            "libxcb-devel",
            "xcb-util-cursor-devel",
            "dbus-1-devel",
            "pipewire-devel"
        ],
        "image": "registry.opensuse.org/opensuse/tumbleweed"
    }), build = [
        "sh",
        "-c",
        "set -e\nexport RUSTUP_HOME=\"$FSPEC_CACHE/rustup\" CARGO_HOME=\"$FSPEC_CACHE/cargo\"\nrustup -q default stable\ncargo build --release --locked --manifest-path \"$FSPEC_SRC/wm/Cargo.toml\" --target-dir \"$FSPEC_CACHE/target\" -p formalwm\ninstall -Dm755 \"$FSPEC_CACHE/target/release/formalwm\" \"$FSPEC_OUT/bin/formalwm\"\n"
    ]),
    pkg("fspec", source = git(**{
        "url": "https://github.com/FormalStudio/formalspec",
        "rev": "main",
        "deps": [
            "build-base"
        ],
        "image": "docker.io/library/rust:1.91-alpine3.22@sha256:8efbfb788786eeb127adc581394349c5fb567712156e0f8c2e499acadbc23756",
        "paths": [
            "crates",
            "Cargo.toml",
            "Cargo.lock"
        ]
    }), build = [
        "sh",
        "-c",
        "cd \"$FSPEC_SRC\" && t=\"$(uname -m)-unknown-linux-musl\" && cargo build --release --locked --target \"$t\" -p fspec && install -Dm755 \"target/$t/release/fspec\" \"$FSPEC_OUT/bin/fspec\""
    ]),
    pkg("librepods", source = git(**{
        "url": "https://github.com/FormalSnake/omarchy-pods",
        "rev": "bed4b892f6af2d7d9a206eec14351dad81671f45",
        "deps": [
            "cmake",
            "make",
            "gcc",
            "pkgconf",
            "qt6-base",
            "qt6-declarative",
            "qt6-connectivity",
            "qt6-tools",
            "openssl",
            "libpulse"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "cmake -S \"$FSPEC_SRC/daemon\" -B \"$FSPEC_CACHE/build\" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=\"$FSPEC_OUT\" && cmake --build \"$FSPEC_CACHE/build\" -j && cmake --install \"$FSPEC_CACHE/build\""
    ]),
    pkg("lumen", source = git(**{
        "url": "https://github.com/jnsahaj/lumen",
        "rev": "4ad27231c3614e3f2acbc07bc794a4e8fde06fbf"
    })),
    pkg("meshtop", source = git(**{
        "url": "https://github.com/FormalSnake/meshtop",
        "rev": "3d4504fbacb532921870d2caa2d6e5d3e6e3ed77"
    })),
    pkg("messages", source = git(**{
        "url": "https://github.com/FormalStudio/messages",
        "rev": "fff5bfcb7e18a1cc7e513c34dda223a8357f6541",
        "deps": [
            "rustup",
            "gcc",
            "make",
            "pkgconf",
            "git",
            "curl",
            "tar",
            "xz",
            "fontconfig",
            "freetype2",
            "libxkbcommon",
            "libxkbcommon-x11",
            "wayland",
            "vulkan-icd-loader",
            "vulkan-headers",
            "libx11",
            "alsa-lib",
            "dbus",
            "openssl"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && mkdir -p \"$FSPEC_SRC.zig\" && curl -fsSL https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz | tar -xJ -C \"$FSPEC_SRC.zig\" --strip-components 1 && PATH=\"$FSPEC_SRC.zig:$PATH\" cargo build --release --locked --package messages && install -Dm755 target/release/messages \"$FSPEC_OUT/bin/messages\""
    ]),
    pkg("messages-mcp", source = git(**{
        "url": "https://github.com/FormalStudio/messages",
        "rev": "fff5bfcb7e18a1cc7e513c34dda223a8357f6541",
        "deps": [
            "rustup",
            "gcc",
            "libc6-dev",
            "pkgconf",
            "git",
            "curl",
            "ca-certificates",
            "libasound2-dev"
        ],
        "image": "docker.io/library/debian:trixie"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && rustup -q default stable && cargo build --release --locked --package messages-mcp && install -Dm755 target/release/messages-mcp \"$FSPEC_OUT/bin/messages-mcp\""
    ]),
    pkg("nil", source = git(**{
        "url": "https://github.com/oxalica/nil",
        "rev": "dbbb5c24f9215476992aa1bd305f8e5398e89654",
        "deps": [
            "rustup",
            "ca-certificates",
            "gcc",
            "libc6-dev",
            "nix-bin"
        ],
        "image": "docker.io/library/debian:trixie"
    }), build = [
        "sh",
        "-c",
        "set -e\nrustup -q default stable\ncargo build --release --locked --manifest-path \"$FSPEC_SRC/Cargo.toml\" --target-dir \"$FSPEC_SRC/target\" -p nil\ninstall -Dm755 \"$FSPEC_SRC/target/release/nil\" \"$FSPEC_OUT/bin/nil\"\n"
    ]),
    pkg("padbridge", source = git(**{
        "url": "https://github.com/FormalStudio/padbridge",
        "rev": "a03d36b3f308777730d7513bf41501432002d475",
        "deps": [
            "rust",
            "gcc"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "cargo build --release --locked && install -Dm755 target/release/padbridge \"$FSPEC_OUT/bin/padbridge\""
    ]),
    pkg("trove", source = git(**{
        "url": "https://github.com/FormalStudio/trove",
        "rev": "26d0afa4496f9af836b0d4609cd23bbbdfe9b96f",
        "deps": [
            "rustup",
            "gcc",
            "make",
            "pkgconf",
            "git",
            "curl",
            "tar",
            "xz",
            "fontconfig",
            "freetype2",
            "libxkbcommon",
            "libxkbcommon-x11",
            "wayland",
            "vulkan-icd-loader",
            "vulkan-headers",
            "libx11",
            "alsa-lib",
            "dbus",
            "openssl"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "set -e && cd \"$FSPEC_SRC\" && mkdir -p \"$FSPEC_SRC.zig\" && curl -fsSL https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz | tar -xJ -C \"$FSPEC_SRC.zig\" --strip-components 1 && PATH=\"$FSPEC_SRC.zig:$PATH\" cargo build --release --locked --package trove && install -Dm755 target/release/trove \"$FSPEC_OUT/bin/trove\" && install -Dm644 packaging/linux/dev.formalsnake.trove.png \"$FSPEC_OUT/icons/hicolor/512x512/apps/dev.formalsnake.trove.png\" && install -Dm644 packaging/linux/dev.formalsnake.trove.desktop \"$FSPEC_OUT/applications/dev.formalsnake.trove.desktop\" && mkdir -p \"$FSPEC_OUT/dbus-1/services\" && sed 's|^Exec=/usr/bin/trove |Exec=/opt/fspec/current/bin/trove |' packaging/linux/org.freedesktop.impl.portal.desktop.trove.service > \"$FSPEC_OUT/dbus-1/services/org.freedesktop.impl.portal.desktop.trove.service\" && mkdir -p \"$FSPEC_OUT/dbus-1/services\" && sed 's|^Exec=/usr/bin/trove |Exec=/opt/fspec/current/bin/trove |' packaging/linux/org.freedesktop.FileManager1.service > \"$FSPEC_OUT/dbus-1/services/org.freedesktop.FileManager1.service\" && install -Dm644 packaging/linux/trove.portal \"$FSPEC_OUT/xdg-desktop-portal/portals/trove.portal\""
    ]),
    pkg("uxplay", source = git(**{
        "url": "https://github.com/FDH2/UxPlay",
        "rev": "fbd040e70e754e01fa7e6df810fecd08b6484ada",
        "deps": [
            "cmake",
            "make",
            "gcc",
            "pkgconf",
            "openssl",
            "libplist",
            "gstreamer",
            "gst-plugins-base",
            "avahi"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build_flags = [
        "-DNO_MARCH_NATIVE=ON"
    ]),
    pkg("wl-clip-persist", source = git(**{
        "url": "https://github.com/Linus789/wl-clip-persist",
        "rev": "v0.5.0"
    })),
    pkg("wl-gammarelay-rs", source = git(**{
        "url": "https://github.com/MaxVerevkin/wl-gammarelay-rs",
        "rev": "v1.0.1"
    })),
    pkg("wlrctl", source = git(**{
        "url": "https://git.sr.ht/~brocellous/wlrctl",
        "rev": "v0.2.2",
        "deps": [
            "meson",
            "ninja",
            "gcc",
            "pkgconf",
            "wayland",
            "wayland-protocols",
            "libxkbcommon",
            "scdoc"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "meson setup \"$FSPEC_SRC/build\" \"$FSPEC_SRC\" -Dwerror=false && ninja -C \"$FSPEC_SRC/build\" && install -Dm755 \"$FSPEC_SRC/build/wlrctl\" \"$FSPEC_OUT/bin/wlrctl\""
    ]),
    pkg("wvkbd", source = git(**{
        "url": "https://github.com/jjsullivan5196/wvkbd",
        "rev": "v0.21",
        "deps": [
            "make",
            "gcc",
            "pkgconf",
            "wayland",
            "libxkbcommon",
            "pango",
            "cairo"
        ],
        "image": "docker.io/cachyos/cachyos-v3"
    }), build = [
        "sh",
        "-c",
        "make -C \"$FSPEC_SRC\" wvkbd-mobintl && install -Dm755 \"$FSPEC_SRC/wvkbd-mobintl\" \"$FSPEC_OUT/bin/wvkbd-mobintl\""
    ]),
    pkg("xdg-desktop-portal-shojiwm", source = git(**{
        "url": "https://github.com/FormalSnake/ShojiWM",
        "rev": "82c3c49aa2f6deb7883bad032ebfddab4984e3c6",
        "deps": [
            "rustup",
            "clang",
            "gcc",
            "gcc-c++",
            "make",
            "cmake",
            "pkgconf",
            "git-core",
            "wayland-devel",
            "wayland-protocols-devel",
            "libxkbcommon-devel",
            "systemd-devel",
            "libinput-devel",
            "libgbm-devel",
            "Mesa-libEGL-devel",
            "libglvnd-devel",
            "libpixman-1-0-devel",
            "seatd-devel",
            "libdrm-devel",
            "liblcms2-devel",
            "libxcb-devel",
            "xcb-util-cursor-devel",
            "dbus-1-devel",
            "pipewire-devel"
        ],
        "image": "registry.opensuse.org/opensuse/tumbleweed"
    }), build = [
        "sh",
        "-c",
        "set -e\nexport RUSTUP_HOME=\"$FSPEC_CACHE/rustup\" CARGO_HOME=\"$FSPEC_CACHE/cargo\"\nrustup -q default stable\ncargo build --release --locked --manifest-path \"$FSPEC_SRC/Cargo.toml\" --target-dir \"$FSPEC_CACHE/target\" -p xdg-desktop-portal-shojiwm\ninstall -Dm755 \"$FSPEC_CACHE/target/release/xdg-desktop-portal-shojiwm\" \"$FSPEC_OUT/bin/xdg-desktop-portal-shojiwm\"\ncd \"$FSPEC_SRC/dist\"\ninstall -Dm644 shojiwm.portal \"$FSPEC_OUT/xdg-desktop-portal/portals/shojiwm.portal\"\nmkdir -p \"$FSPEC_OUT/dbus-1/services\" \"$FSPEC_OUT/systemd/user\"\nsed 's|/usr/bin/|/opt/fspec/current/bin/|' org.freedesktop.impl.portal.desktop.shojiwm.service > \"$FSPEC_OUT/dbus-1/services/org.freedesktop.impl.portal.desktop.shojiwm.service\"\nsed 's|/usr/bin/|/opt/fspec/current/bin/|' xdg-desktop-portal-shojiwm.service > \"$FSPEC_OUT/systemd/user/xdg-desktop-portal-shojiwm.service\"\n"
    ]),
]

hosts = [
    host(name = "aarch64-darwin", platform = "aarch64-darwin", users = [], modules = [lambda h: AARCH64_DARWIN]),
    host(name = "aarch64-linux", platform = "aarch64-linux", system = arch(), users = [], modules = [lambda h: AARCH64_LINUX]),
    host(name = "x86_64-linux", platform = "x86_64-linux", system = arch(), users = [], modules = [lambda h: X86_64_LINUX]),
]
