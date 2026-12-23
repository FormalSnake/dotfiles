load("//lib/launchd.star", "BIN", "logs")

# The iMessage server the Messages app talks to (FormalStudio/petrel), next to BlueBubbles until every
# client has moved. It reads this account's ~/Library/Messages, so Messages has to be signed in here, and
# Petrel needs Full Disk Access, Automation of Messages and Accessibility. macOS keeps those by the app's
# signature, so an update keeps them. The ping that keeps Apple's connection alive is SYSTEM's in host.star.

# /Applications is shared, so the app stays in the store. macOS finds an app's bundle by the path it was
# started by, so petrel-run resolves the link first.
BUILD = """set -e
app=$(find "$FSPEC_SRC" -maxdepth 2 -name Petrel.app | head -n 1)
cp -R "${app:-$FSPEC_SRC}" "$FSPEC_OUT/Petrel.app"
codesign --verify --strict "$FSPEC_OUT/Petrel.app"
mkdir "$FSPEC_OUT/bin"
ln -s ../Petrel.app/Contents/MacOS/petrel "$FSPEC_OUT/bin/petrel"
"""

PETREL = [
    pkg(
        "petrel",
        source = github("FormalStudio/petrel", asset = "Petrel-arm64.zip"),
        build = ["sh", "-c", BUILD],
    ),
    # Its token and certificate it makes itself. `petrel pair` on the studio prints the link that holds both.
    file("~/Library/Application Support/Petrel/config.toml", content = 'host = "studio.tailb24294.ts.net"\n'),
    file("~/.local/bin/petrel-run", src = "hosts/studio/petrel-run", perms = "0755"),
    service(
        "petrel",
        exec = BIN + "/petrel-run",
        user = True,
        restart = "always",
        env = {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin"},
        launchd = logs("petrel", {"ThrottleInterval": 10, "ProcessType": "Interactive"}),
    ),
]
