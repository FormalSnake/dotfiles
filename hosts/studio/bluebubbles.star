load("//lib/launchd.star", "BIN", "logs")
load("//modules/tailscale.star", "serve")

# The iMessage bridge the Messages app talks to on every other host (FormalStudio/messages). It reads
# this account's ~/Library/Messages, so Messages has to be signed in here, and BlueBubbles needs Full
# Disk Access. SIP stays on, this being a shared Mac, so there are no sent tapbacks, typing
# indicators, replies or read receipts.

# /Applications is shared, so the app stays in the store. Electron finds its bundle by the path it was
# started by, so bluebubbles-run resolves the link first.
BUILD = """set -e
cp -R "$FSPEC_SRC"/BlueBubbles.app "$FSPEC_OUT/"
codesign --verify --deep --strict "$FSPEC_OUT/BlueBubbles.app"
mkdir "$FSPEC_OUT/bin"
ln -s ../BlueBubbles.app/Contents/MacOS/BlueBubbles "$FSPEC_OUT/bin/bluebubbles"
"""

BLUEBUBBLES = [
    pkg(
        "bluebubbles",
        source = github("BlueBubblesApp/bluebubbles-server", asset = "BlueBubbles-*-arm64.dmg"),
        build = ["sh", "-c", BUILD],
    ),
    # Its password is the one the Messages app has on the other hosts.
    file("~/.local/bin/bluebubbles-run", src = "hosts/studio/bluebubbles-run", perms = "0755"),
    service(
        "bluebubbles",
        exec = BIN + "/bluebubbles-run",
        user = True,
        restart = "always",
        env = {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin"},
        launchd = logs("bluebubbles", {"ThrottleInterval": 30, "ProcessType": "Interactive"}),
    ),
]

# The same server over HTTPS with the tailnet's certificate, for a client whose way to the tailnet is
# a proxy other accounts could stand in for (the skaibox's messages-mcp-run).
BLUEBUBBLES_HTTPS = serve("bluebubbles-serve", 1235, "http://127.0.0.1:1234")
