load("//lib/paths.star", "brew_of", "home_of")

# Folders agents and builds write to all day. mds re-indexes each on every write, which costs
# more CPU than the builds leave spare.
HOME = [
    "Developer",
    "build",
    "go",
    ".agent-desktop",
    ".agent-device",
    ".bun",
    ".cache",
    ".canarycode",
    ".cargo",
    ".claude",
    ".claude-pulse",
    ".cocoapods",
    ".codex",
    ".config",
    ".cursor",
    ".electron-gyp",
    ".expo",
    ".gem",
    ".gemini",
    ".gradle",
    ".grok",
    ".local",
    ".npm",
    ".pi",
    ".playwriter",
    ".pnpm-state",
    ".rustup",
    ".swiftpm",
    ".canarycode-app",
    ".yarn",
    "Library/Caches",
    "Library/Developer",
    "Library/Logs",
    "Library/pnpm",
]

APP_SUPPORT = [
    "Antigravity",
    "Arc",
    "BeeperTexts",
    "Claude",
    "Codex",
    "Cursor",
    "Google",
    "Microsoft Edge Beta",
    "Microsoft Edge Canary",
    "Microsoft Edge Dev",
    "Mozilla",
    "Signal",
    "Vivaldi",
    "Vivaldi Snapshot",
    "Xcode",
    "com.apple.dt.Xcode",
    "discord",
    "go",
    "net.imput.helium",
    "t3code-backend-recovery",
    "t3code-v2",
    "trove",
    "turborepo",
    "vitest",
]

def spotlight(host):
    home = home_of(host)
    paths = [home + "/" + d for d in HOME] + [home + "/Library/Application Support/" + d for d in APP_SUPPORT]
    return [setting("mdutil", "exclusions", paths + ["/opt/fspec", brew_of(host)])]
