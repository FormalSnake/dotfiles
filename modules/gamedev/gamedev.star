load("//modules/linux/store.star", "sh")

# Godot with C# and Blender for the launcher. Each game's dev.star pins its own copies; these
# are for opening the editors by hand. Godot finds the SDK through the `dotnet` on PATH.

GODOT = "4.7.2"
GODOT_EXE = "Godot_v%s-stable_mono_linux.x86_64" % GODOT

# Each archive unpacks into a versioned top directory; lifting it keeps the paths inside fixed.
LIFT = sh('cp -a "$FSPEC_SRC"/*/. "$FSPEC_OUT/"')

# misc/dist/linux/org.godotengine.Godot.desktop from the release tag, English only.
GODOT_DESKTOP = """[Desktop Entry]
Name=Godot Engine
GenericName=Libre game engine
Comment=Godot %s with C#
Keywords=game development;development;IDE;game engine;
Exec=godot %%f
Icon=godot
Terminal=false
Type=Application
MimeType=application/x-godot-project;
Categories=Development;IDE;
StartupWMClass=Godot
""" % GODOT

def gamedev(host):
    if not host.platform.is_linux:
        return []
    return [
        pkg(
            "godot-mono",
            source = url("https://github.com/godotengine/godot/releases/download/%s-stable/Godot_v%s-stable_mono_linux_x86_64.zip" % (GODOT, GODOT)),
            build = LIFT,
            bins = [GODOT_EXE],
            links = {"godot": GODOT_EXE},
        ),
        pkg("dotnet-sdk", source = url("https://builds.dotnet.microsoft.com/dotnet/Sdk/8.0.428/dotnet-sdk-8.0.428-linux-x64.tar.gz"), bins = ["dotnet"]),
        pkg(
            "blender",
            source = url("https://download.blender.org/release/Blender5.3/blender-5.3.0-linux-x64.tar.xz"),
            build = LIFT,
            bins = ["blender"],
            share = {"applications/blender.desktop": "blender.desktop", "icons/hicolor/scalable/apps/blender.svg": "blender.svg"},
        ),
        file("~/.local/share/applications/org.godotengine.Godot.desktop", content = GODOT_DESKTOP),
        # misc/logo/icon.svg from the release tag.
        file("~/.local/share/icons/hicolor/scalable/apps/godot.svg", src = "modules/gamedev/godot.svg"),
    ]
