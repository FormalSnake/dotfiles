load("//lib/paths.star", "BIN")
load("//lib/units.star", "oneshot")

# Discord Phoenix, Discord's native Rust client, from the mirror sunbird.tools links to: Discord
# publishes no Linux build of it. sunbird.tools lists SHA-256 7e7680a3...6d359 for this one.
PHOENIX = "https://dl.redeem.saarland/desktop/gef01fa9/linux-x64.AppImage"

# Sunbird's plugins and the matugen theme they apply are plain files under
# modules/linux/home/.local/share/discord-phoenix/sunbird/.
SUNBIRD = [
    pkg("discord-phoenix-appimage", source = url(PHOENIX)),
    oneshot("sunbird", BIN + "/sunbird-setup", "Seed Discord Phoenix and install the Sunbird launcher", user = True, remain = False),
]
