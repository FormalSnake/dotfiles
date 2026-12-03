load("//lib/paths.star", "IMAGES", "STORE")
load("//lib/tree.star", "tree")
load("//lib/units.star", "oneshot")
load("//modules/my_apps.star", "ND_DEPS", "ZIG")

# Steam, launchers and frame pacing for a Linux gaming host. docs/gaming.md has the commands.

# Distro packages, for the host's system list, by their Tumbleweed names. The -32bit libraries
# are what 32-bit games load through gamemoderun and mangohud.
GAMING_PACKAGES = [
    "steam", "steam-devices", "gamescope", "gamescope-session-steam", "gamemode",
    "libgamemodeauto0-32bit", "mangohud", "mangohud-32bit", "heroic-games-launcher",
    "protontricks", "prismlauncher", "java-21-openjdk",
]

# CachyOS's Proton (with NTSYNC) beside GE-Proton, and umu for launchers outside Steam.
GAMING_CACHYOS = ["proton-cachyos-slr", "umu-launcher"]

# FormalPacer's i686 layer links against the 32-bit libc and libgcc.
FORMALPACER_DEPS = {
    "opensuse-tumbleweed": ["rustup", "glibc-devel-32bit", "gcc-32bit"],
    "cachyos": ["rustup", "lib32-glibc", "lib32-gcc-libs"],
}

PROTON_GE = "GE-Proton11-7"

# No frame cap here: FormalPacer caps every game, and a second cap under it fights its plan.
_ENV = "\n".join([
    "__GL_SHADER_DISK_CACHE_SIZE=10737418240",
    "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1",
    "DXVK_CONFIG_FILE=/etc/dxvk.conf",
    # VKD3D-Proton's VK_EXT_descriptor_heap path, opt-in in GE-Proton11-7: it cuts the
    # GPU-bound DX12 loss on NVIDIA (driver 595.84 or later). A game that crashes with it
    # takes `VKD3D_CONFIG= %command%`.
    "VKD3D_CONFIG=descriptor_heap",
    # DLSS and Reflex on NVIDIA.
    "PROTON_ENABLE_NVAPI=1",
    "STEAM_EXTRA_COMPAT_TOOLS_PATHS=/usr/local/share/steam/compatibilitytools.d",
    # SDL2 drops fullscreen when a fullscreen window loses focus, so it can minimize. Hyprland
    # never minimizes, so SDL never sees a restore: the game (GMod) stays tiled at the wrong size.
    "SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS=0",
    "",
])

_MANGOHUD = "\n".join([
    # A compact strip; Shift_R+F12 hides it.
    "horizontal",
    "hud_compact",
    "toggle_hud=Shift_R+F12",
    "gpu_temp",
    "cpu_temp",
    "frametime",
    "frame_timing",
    "position=top-left",
    "",
])

FORMALPACER_REV = "2ffc081dd9d275f03d734a39c5ea8915542c4273"

# The layer manifests name the libraries through current/pkgs, which survives a rev bump, so a
# game started after an update loads the new layer. A source build never updates itself, unlike
# the release AppImage.
FORMALPACER_LIB = "/opt/fspec/current/pkgs/formalpacer/lib/formalpacer"

def _formalpacer_manifest(name, library, bits):
    return "sed 's|@LAYER_NAME@|%s|; s|@LIBRARY_PATH@|%s/%s|; s|@LIBRARY_ARCH@|%s|' packaging/linux/formalpacer-layer.json.in" % (name, FORMALPACER_LIB, library, bits)

FORMALPACER_BUILD = """set -e
cd "$FSPEC_SRC"
mkdir -p "$FSPEC_SRC.zig"
curl -fsSL %s | tar -xJ -C "$FSPEC_SRC.zig" --strip-components 1
export PATH="$FSPEC_SRC.zig:$PATH"
rustup -q target add i686-unknown-linux-gnu
cargo build --release --locked -p formalpacer -p formalpacer-layer -p formalpacer-gl
cargo build --release --locked -p formalpacer-layer -p formalpacer-gl --target i686-unknown-linux-gnu
install -Dm755 target/release/formalpacer "$FSPEC_OUT/bin/formalpacer"
install -Dm755 -t "$FSPEC_OUT/lib/formalpacer" target/release/libformalpacer_layer.so target/release/libformalpacer_gl.so
install -Dm755 -t "$FSPEC_OUT/lib/formalpacer/i686" target/i686-unknown-linux-gnu/release/libformalpacer_layer.so target/i686-unknown-linux-gnu/release/libformalpacer_gl.so
mkdir -p "$FSPEC_OUT/vulkan/implicit_layer.d"
%s > "$FSPEC_OUT/vulkan/implicit_layer.d/formalpacer.json"
%s > "$FSPEC_OUT/vulkan/implicit_layer.d/formalpacer-32.json"
install -Dm644 packaging/linux/dev.formalsnake.formalpacer.desktop "$FSPEC_OUT/applications/dev.formalsnake.formalpacer.desktop"
install -Dm644 packaging/linux/dev.formalsnake.formalpacer.png "$FSPEC_OUT/icons/hicolor/512x512/apps/dev.formalsnake.formalpacer.png"
""" % (
    ZIG,
    _formalpacer_manifest("VK_LAYER_FORMALSTUDIO_formalpacer", "libformalpacer_layer.so", 64),
    _formalpacer_manifest("VK_LAYER_FORMALSTUDIO_formalpacer_32", "i686/libformalpacer_layer.so", 32),
)

FORMALPACER_SHARE = [
    "vulkan/implicit_layer.d/formalpacer.json",
    "vulkan/implicit_layer.d/formalpacer-32.json",
    "applications/dev.formalsnake.formalpacer.desktop",
    "icons/hicolor/512x512/apps/dev.formalsnake.formalpacer.png",
]

# gamescope-session-cachyos pulls in the Steam Deck's jupiter-hw-support, whose udev rule mounts
# every unclaimed partition at boot (the Steam library before its own automount) and whose units
# flash a Deck's BIOS and controller.
JUPITER_OFF = [
    file("/etc/udev/rules.d/99-holo-automount.rules", mode = "link", target = "/dev/null"),
] + [
    file("/etc/systemd/system/" + u, mode = "link", target = "/dev/null")
    for u in ["jupiter-biosupdate.service", "jupiter-controller-update.service"]
]

def gaming():
    # CachyOS's kernel already has the multi-gen LRU on.
    return [lambda host: tree(["modules/gaming/rootfs/"], skip = ["etc/tmpfiles.d/90-mglru.conf"] if host.distro == "cachyos" else [])] + [
        lambda host: JUPITER_OFF if host.distro == "cachyos" else [],
        file("/etc/environment.d/80-gaming.conf", content = _ENV),
        # Games run in Steam's runtime container, which has its own /etc but sees the home.
        file("~/.config/MangoHud/MangoHud.conf", content = _MANGOHUD),
        lambda host: pkg(
            "formalpacer",
            source = git(
                "https://github.com/FormalStudio/FormalPacer",
                rev = FORMALPACER_REV,
                image = IMAGES[host.distro],
                deps = FORMALPACER_DEPS[host.distro] + ND_DEPS[host.distro],
            ),
            build = ["sh", "-c", FORMALPACER_BUILD],
            share = {p: p for p in FORMALPACER_SHARE},
        ),
        file("~/.config/autostart/dev.formalsnake.formalpacer.desktop", content = "\n".join([
            "[Desktop Entry]",
            "Type=Application",
            "Name=FormalPacer",
            "Comment=Frame pacing for games, in the tray",
            "Exec=%s/formalpacer --background" % STORE,
            "Icon=dev.formalsnake.formalpacer",
            "Terminal=false",
            "X-GNOME-Autostart-enabled=true",
            "",
        ])),
        pkg(
            "proton-ge",
            version = PROTON_GE,
            source = github("GloriousEggroll/proton-ge-custom", asset = "GE-Proton*-x86_64.tar.gz"),
            share = {"steam/compatibilitytools.d/" + PROTON_GE: PROTON_GE + "-x86_64"},
        ),
        # It replaces its own AppImage to update, so /usr/local/bin/epic-games-launcher seeds a
        # writable copy in the home.
        pkg("epic-games-launcher-appimage", source = url("https://content-download-egs.distro.on.epicgames.com/Builds/EGLv2/0.126.0%2Bgcd2ec5e/Linux/EpicGamesLauncher-x86_64.AppImage")),
        pkg("modrinth-app", version = "0.21.6", source = github("modrinth/code", asset = "Modrinth.App_*_amd64.AppImage")),
        # A Rust reimplementation of the Java Edition client; it reads the game files the official
        # launcher downloaded, so Minecraft has to have been launched once there first.
        pkg("horizon-launcher", version = "launcher@0.2.58", source = github("horizon-rust/horizon", asset = "horizon-launcher-linux-x86_64.AppImage")),
        # The launcher writes its own entry against the versioned store path, which a bump removes.
        # It leaves an entry alone while its Exec still exists, and the icon is the one it installs.
        file("~/.local/share/applications/horizon-launcher.desktop", content = "\n".join([
            "[Desktop Entry]",
            "Type=Application",
            "Name=Horizon",
            "GenericName=Game launcher",
            "Exec=/opt/fspec/current/bin/horizon-launcher",
            "Icon=horizon",
            "Terminal=false",
            "Categories=Game;",
            "StartupWMClass=horizon-launcher",
            "",
        ])),
        pkg("sober", source = flatpak("org.vinegarhq.Sober")),
        pkg("mangohud-vulkan-layer", source = flatpak("org.freedesktop.Platform.VulkanLayer.MangoHud/x86_64/25.08")),
        # NVENC capture with a replay buffer; Alt+Z opens its overlay.
        pkg("gpu-screen-recorder", source = flatpak("com.dec05eba.gpu_screen_recorder")),
    ]
