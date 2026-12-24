load("//lib/paths.star", "IMAGES")

REV = "e4210140203277a7bed9546da5e958fd53d15e81"

# update-aura orders U-Boot images by the source time and commit in the version, as Aurora's own
# PKGBUILD writes them. 1798040304 is REV's commit time.
BUILD = """set -e
cd "$FSPEC_SRC"
export SOURCE_DATE_EPOCH=1798040304
printf -- '-aurora-src.%%s-g%%.12s\\n' "$(date -u -d @$SOURCE_DATE_EPOCH +%%Y%%m%%d%%H%%M%%S)" %s > .scmversion
set -- make O=build-aurora CROSS_COMPILE= PYTHON3=/usr/bin/python3 HOSTCFLAGS=-DOPENSSL_ENGINE_STUBS
"$@" apple_m1_defconfig
"$@" -j"$(nproc)"
install -Dm644 build-aurora/u-boot-nodtb.bin "$FSPEC_OUT/u-boot-nodtb.bin"
""" % REV

# U-Boot leaves the j604's built-in keyboard off, so Limine's menu takes no keys.
# https://github.com/aurora-silicon/u-boot/pull/143 starts it; drop this directory when
# uboot-aurora ships that. update-aura boots a changed image once as a trial and keeps the old one
# unless Linux comes up. Its pacman hook runs it on kernel updates; after a new REV, run it by hand.
# The trial does not test the keyboard. Going back to an older uboot-aurora needs
# `update-aura --allow-downgrade`.
UBOOT = [
    pkg(
        "uboot-j604",
        source = git(
            "https://github.com/aurora-silicon/u-boot",
            rev = REV,
            image = IMAGES["arch"],
            deps = ["bc", "bison", "flex", "gcc", "make", "device-tree-compiler", "python3-dev", "python3-pyelftools", "python3-setuptools", "swig", "libssl-dev", "libgnutls28-dev"],
        ),
        patches = ["patches/uboot-j604-keyboard.patch"],
        build = ["sh", "-c", BUILD],
        share = {"aurora-boot/uboot-j604": "."},
    ),
    file("/etc/default/update-aura", content = "[ ! -s /usr/local/share/aurora-boot/uboot-j604/u-boot-nodtb.bin ] || U_BOOT=/usr/local/share/aurora-boot/uboot-j604/u-boot-nodtb.bin\n"),
]
