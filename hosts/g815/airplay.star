load("//lib/paths.star", "CACHYOS")

# FormalShell's AirPlay receiver; no Linux release ships it.
AIRPLAY = [
    pkg(
        "uxplay",
        source = git(
            "https://github.com/FDH2/UxPlay",
            rev = "fbd040e70e754e01fa7e6df810fecd08b6484ada",
            image = CACHYOS,
            deps = ["cmake", "make", "gcc", "pkgconf", "openssl", "libplist", "gstreamer", "gst-plugins-base", "avahi"],
        ),
        # -march=native on a CI runner emits instructions this CPU lacks.
        build_flags = ["-DNO_MARCH_NATIVE=ON"],
        bins = ["uxplay"],
    ),
]
