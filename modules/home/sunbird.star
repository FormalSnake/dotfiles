load("//lib/paths.star", "BIN")
load("//lib/units.star", "oneshot")
load("//modules/linux/store.star", "sh")

# Discord Phoenix, Discord's native Rust client, from its development distro. Sunbird supports one
# Phoenix build at a time (`desktop` in its web/discord.json), so this tracks that pin.
PHOENIX = "https://development.dl2.discordapp.net/distro/phoenix/development/%s/2.0.1/full.distro"

# The distro nests its install prefix under files/; lifting it to the root puts bin/discord-phoenix
# where fspec links executables from, with lib/ beside it where the binary looks.
PHOENIX_BUILD = """set -e
cd "$FSPEC_SRC"
cp -a files/. "$FSPEC_OUT/"
"""

def sunbird(host):
    arch = "arm64" if host.platform.arch == "aarch64" else "x64"
    return [
        pkg("discord-phoenix", source = url(PHOENIX % ("linux/" + arch)), build = sh(PHOENIX_BUILD)),
        file("~/.local/bin/sunbird-setup", src = "modules/home/sunbird/sunbird-setup", perms = "0755"),
        oneshot("sunbird", BIN + "/sunbird-setup", "Install the Sunbird launcher for Discord Phoenix", user = True, remain = False),
        # The other plugins and the matugen theme they apply are plain files under
        # modules/linux/home/.local/share/discord-phoenix/sunbird/.
        file("~/.local/share/discord-phoenix/sunbird/plugins/gif-roulette.js", src = "modules/home/sunbird/gif-roulette.js"),
    ]
