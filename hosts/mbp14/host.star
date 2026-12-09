load("//modules/apps.star", "apps")
load("//modules/claude-login/claude-login.star", "claude_login_peer")
load("//modules/darwin/darwin.star", "darwin")
load("//modules/darwin/defaults.star", "dock", "mac_defaults")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/home/home.star", "home")
load("//modules/my_apps.star", "my_apps")
load("//modules/spaceman/spaceman.star", "spaceman")
load("//modules/storage-gc/storage-gc.star", "storage_gc")
load("//modules/sync.star", "wallpaper_sync")
load("//modules/tools.star", "tools")

# The laptop Kyan sits at, a dev client. Agent runs, simulators and builds go to the studio.

FORMULAE = ["coreutils", "mas"]

CASKS = [
    "ghostty", "font-geist", "font-geist-mono", "font-geist-serif", "font-sf-pro",
    "helium-browser", "tailscale-app",
    # Remote desktop into a Sunshine host.
    "moonlight",
    # Discord is Sunbird's Discord Phoenix (modules/home/sunbird.star).
    "signal", "beeper", "alcove",
    # External monitor brightness and volume over DDC.
    "monitorcontrol",
    # Superlogical's terminal multiplexer.
    "rex-app",
    # macOS has one natural scrolling switch for every device; this reverses it for mice only.
    "linearmouse",
]

BREW = [pkg(n, source = brew()) for n in FORMULAE] + [pkg(n, source = brew(cask = True)) for n in CASKS] + [
    # Chromium browser with an Arc-style sidebar (ardia.dev).
    pkg("ardia", source = brew(cask = True, tap = "ardia-browser/tap")),
]

# 1Password writes its native messaging manifest only into the browsers it knows, so its
# extension in Helium finds no desktop app. Helium also has to be added under Settings > Browser
# in 1Password, which checks the signature of whoever connects.
HELIUM_1PASSWORD = [file(
    "~/Library/Application Support/net.imput.helium/NativeMessagingHosts/com.1password.1password.json",
    content = {
        "name": "com.1password.1password",
        "description": "1Password BrowserSupport",
        "path": "/Applications/1Password.app/Contents/Library/LoginItems/1Password Browser Helper.app/Contents/MacOS/1Password-BrowserSupport",
        "type": "stdio",
        "allowed_origins": ["chrome-extension://aeblfdkhhhdcdjpifhhbdiojplfjncoa/"],
    },
)]

LINEARMOUSE = [file(
    "~/Library/Application Support/linearmouse/linearmouse.json",
    content = {
        "$schema": "https://app.linearmouse.org/schema/0.13.0",
        "schemes": [{"if": {"device": {"category": "mouse"}}, "scrolling": {"reverse": {"vertical": True}}}],
    },
), # The app's own "Start at login" toggle registers no login item, so launchd starts it.
service("linearmouse", exec = "/usr/bin/open -g -a LinearMouse", user = True)]

SYSTEM = mac_defaults({
    "NSGlobalDomain": {"com.apple.swipescrolldirection": True},
    "com.apple.dock": {
        "orientation": "right",
        "persistent-apps": dock(
            "/Applications/Helium.app",
            "/Applications/Ghostty.app",
            "/Applications/CanaryCode (Beta).app",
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
    modules = [fspec, tools, my_apps, apps, BREW, home(), fastfetch, darwin, SYSTEM, HELIUM_1PASSWORD, LINEARMOUSE, storage_gc(), wallpaper_sync, claude_login_peer, spaceman],
)
