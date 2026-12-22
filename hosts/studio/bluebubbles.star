load("//lib/launchd.star", "HOME", "logs")
load("//lib/paths.star", "STORE")

# The iMessage bridge the Messages app talks to on every other host (FormalStudio/messages). It reads
# this account's ~/Library/Messages, so Messages has to be signed in here, and BlueBubbles needs Full
# Disk Access. SIP stays on, this being a shared Mac, so there are no sent tapbacks, typing
# indicators, replies or read receipts.

# /Applications is shared, so the app stays in the store. Electron looks for its bundle beside the
# path it was started by, which cannot be a link.
BUILD = """set -e
cp -R "$FSPEC_SRC"/BlueBubbles.app "$FSPEC_OUT/"
codesign --verify --deep --strict "$FSPEC_OUT/BlueBubbles.app"
mkdir "$FSPEC_OUT/bin"
cat > "$FSPEC_OUT/bin/bluebubbles" <<'EOF'
#!/bin/sh
exec "$(dirname "$(readlink -f "$0")")/../BlueBubbles.app/Contents/MacOS/BlueBubbles" "$@"
EOF
chmod 755 "$FSPEC_OUT/bin/bluebubbles"
"""

# `lan-url` keeps the server off the internet: the default is a public Cloudflare tunnel. The app's
# parser takes a value only after a space.
FLAGS = " ".join(["--%s %s" % (k, v) for k, v in {
    "tutorial-is-done": "true",
    "proxy-service": "lan-url",
    "socket-port": "1234",
    "encrypt-coms": "false",
    "start-minimized": "true",
    "check-for-updates": "false",
    "open-findmy-on-startup": "false",
}.items()])

BLUEBUBBLES = [
    pkg(
        "bluebubbles",
        source = github("BlueBubblesApp/bluebubbles-server", asset = "BlueBubbles-*-arm64.dmg"),
        build = ["sh", "-c", BUILD],
    ),
    # One line, `password: ...`, the password the Messages app has on the other hosts.
    file("~/bluebubbles.yml", mode = "link", target = "/var/run/fspec/secrets/bluebubbles"),
    service(
        "bluebubbles",
        exec = "%s/bluebubbles %s" % (STORE, FLAGS),
        user = True,
        restart = "always",
        env = {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin"},
        launchd = logs("bluebubbles", {"ThrottleInterval": 30}),
    ),
]
