load("//lib/tree.star", "tree")
load("//lib/units.star", "oneshot")

# Steam, launchers and frame pacing for a Linux gaming host. docs/gaming.md has the commands.

# Distro packages, for the host's system list. The -32bit libraries are what 32-bit games load
# through gamemoderun and mangohud.
GAMING_PACKAGES = [
    "steam", "steam-devices", "gamescope", "gamescope-session-steam", "gamemode",
    "libgamemodeauto0-32bit", "mangohud", "mangohud-32bit", "heroic-games-launcher",
    "protontricks", "prismlauncher", "java-21-openjdk",
]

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

def gaming():
    return tree(["modules/gaming/rootfs/"]) + [
        file("/etc/environment.d/80-gaming.conf", content = _ENV),
        # Games run in Steam's runtime container, which has its own /etc but sees the home.
        file("~/.config/MangoHud/MangoHud.conf", content = _MANGOHUD),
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
