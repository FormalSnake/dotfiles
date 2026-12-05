load("//modules/apps.star", "apps")
load("//modules/darwin/darwin.star", "darwin")
load("//modules/darwin/defaults.star", "dock", "mac_defaults")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/home/home.star", "home")
load("//modules/my_apps.star", "my_apps")
load("//modules/storage-gc/storage-gc.star", "storage_gc")
load("//modules/sync.star", "wallpaper_sync")
load("//modules/tools.star", "tools")

# The laptop Kyan sits at: a client of the dev server, like the e1504g, that can build on the road.

FORMULAE = ["coreutils", "mas"]

CASKS = [
    "ghostty", "font-geist", "font-geist-mono", "font-geist-serif", "font-sf-pro",
    "helium-browser", "tailscale-app", "t3-code",
    # Remote desktop into the server's Sunshine.
    "moonlight",
    # Discord is Sunbird's Discord Phoenix (modules/home/sunbird.star).
    "obsidian", "signal", "beeper",
]

BREW = [pkg(n, source = brew()) for n in FORMULAE] + [pkg(n, source = brew(cask = True)) for n in CASKS]

SYSTEM = mac_defaults({
    "com.apple.dock": {
        "persistent-apps": dock(
            "/Applications/Helium.app",
            "/Applications/Ghostty.app",
            "/Applications/T3 Code (Beta).app",
            "/System/Applications/Calendar.app",
            "/System/Applications/Messages.app",
        ),
    },
})

mbp14 = host(
    name = "mbp14",
    platform = "aarch64-darwin",
    # The first account macOS setup creates.
    users = [user("kyandesutter", uid = 501, shell = "/opt/homebrew/bin/fish")],
    modules = [fspec, tools, my_apps, apps, BREW, home(), fastfetch, darwin, SYSTEM, storage_gc(), wallpaper_sync],
)
