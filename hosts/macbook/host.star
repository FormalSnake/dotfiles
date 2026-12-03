load("//modules/apps.star", "apps")
load("//modules/darwin/darwin.star", "darwin")
load("//modules/fastfetch/fastfetch.star", "fastfetch")
load("//modules/fspec.star", "fspec")
load("//modules/my_apps.star", "my_apps")
load("//modules/nfs_projects.star", "nfs_projects")
load("//modules/home/home.star", "home")
load("//modules/reaper/reaper.star", "reaper")
load("//modules/storage-gc/storage-gc.star", "storage_gc")
load("//modules/tools.star", "tools")
load("//hosts/macbook/defaults.star", "SYSTEM")
load("//hosts/macbook/packages.star", "BREW", "STORE")
load("//hosts/macbook/services.star", "SERVICES")

# The dev server the laptops reach over ssh and mosh.

ROOT = "hosts/macbook/"

# What apps or Kyan edit in place, linked into the repo so the edit lands here.
LINKED = [
    ROOT + "home/.config/lynk-browser",
    "home/.pi/agent/extensions/mcp-bridge",
    "home/.pi/agent/extensions/mode-cycle",
    "home/.pi/agent/settings.json",
    "home/.pi/agent/keybindings.json",
    "home/.claude/agents",
    "home/.claude/commands",
    "home/.claude/hooks",
    "home/.claude/CLAUDE.md",
    "home/.claude/AGENTS.md",
]

# On the external SSD; the links dangle while it is unmounted. A directory still on the internal
# disk is moved there by the apply, so stop what writes to it before adding one.
DRIVE = "/Volumes/Kyan Drive"
ON_DRIVE = {
    "Movies": "Movies",
    ".gradle": "gradle",
    "Library/Developer/CoreSimulator": "CoreSimulator",
    ".android/avd": "android-avd",
    "Library/Android/sdk": "android-sdk",
}

# cargo expands {workspace-path-hash}, so each workspace gets its own directory and two builds
# never share a lock. storage-gc sweeps them by the CACHEDIR.TAG cargo writes.
CARGO = """[build]
build-dir = "%s/dev-cache.noindex/cargo-build/{workspace-path-hash}"
""" % DRIVE

HOME_FILES = [file("~/" + p, mode = "link", target = DRIVE + "/" + sub, move = True) for p, sub in ON_DRIVE.items()] + [
    file("~/.cargo/config.toml", content = CARGO),
    # sshfs on the g815 mounts the drive through this: its remote path cannot hold a space.
    file("~/drive", mode = "link", target = DRIVE),
]

# Cloudflare over IPv4 only: IPv6 DNS times out on the network the macbook sits on.
DNS = [
    service("dns-" + s.lower().replace(" ", "-"), exec = "/usr/sbin/networksetup -setdnsservers '%s' 1.1.1.1 1.0.0.1" % s)
    for s in ["Wi-Fi", "Display Ethernet"]
]

macbook = host(
    name = "macbook",
    platform = "aarch64-darwin",
    users = [user("kyandesutter", uid = 502, shell = "/opt/homebrew/bin/fish")],
    modules = [fspec, tools, my_apps, apps, BREW, STORE, home(linked = LINKED), HOME_FILES, fastfetch, darwin, DNS, SYSTEM, SERVICES, storage_gc(), reaper, nfs_projects],
)
