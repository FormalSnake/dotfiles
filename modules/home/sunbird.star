load("//lib/launchd.star", "logs", MAC_BIN = "BIN")
load("//lib/paths.star", "BIN")
load("//lib/units.star", "oneshot")
load("//modules/linux/store.star", "sh")

# Discord Phoenix, Discord's native Rust client, from its development distro. Sunbird supports one
# Phoenix build at a time (`desktop` in its web/discord.json), so this tracks that pin.
PHOENIX = "https://development.dl2.discordapp.net/distro/phoenix/development/%s/2.0.1/full.distro"

# The distro nests its install prefix under files/; lifting it to the root puts bin/discord-phoenix
# where fspec links executables from, with lib/ beside it where the binary looks. On macOS the
# prefix holds the app bundle.
PHOENIX_BUILD = """set -e
cd "$FSPEC_SRC"
cp -a files/. "$FSPEC_OUT/"
"""

# The Macs someone sits at. The server runs no desktop apps.
MACS = ["mbp14"]

# Sunbird's data sits under Phoenix's own, which each platform keeps elsewhere. gif-roulette loads
# on every host; the Linux plugins and the matugen theme they apply are plain files under
# modules/linux/home/.local/share/discord-phoenix/sunbird/.
def _gif_roulette(data):
    return file("~/%s/sunbird/plugins/gif-roulette.js" % data, src = "modules/home/sunbird/gif-roulette.js")

def sunbird(host):
    if host.platform.is_darwin:
        if host.name not in MACS:
            return []
        return [
            pkg("discord-phoenix", source = url(PHOENIX % "osx/arm64"), build = sh(PHOENIX_BUILD), apps = ["Discord Phoenix.app"]),
            file("~/.local/bin/sunbird-setup", src = "modules/home/sunbird/setup-macos.sh", perms = "0755"),
            service("sunbird", exec = MAC_BIN + "/sunbird-setup", user = True, launchd = logs("sunbird", {"KeepAlive": False})),
            _gif_roulette("Library/Application Support/libdiscord"),
        ]
    return [
        pkg("discord-phoenix", source = url(PHOENIX % "linux/x64"), build = sh(PHOENIX_BUILD)),
        oneshot("sunbird", BIN + "/sunbird-setup", "Install the Sunbird launcher for Discord Phoenix", user = True, remain = False),
        _gif_roulette(".local/share/discord-phoenix"),
    ]
