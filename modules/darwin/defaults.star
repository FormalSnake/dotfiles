# The macOS preferences every Mac gets. A host passes its own domains and keys on top.

def dock(*apps):
    return [{"tile-data": {"file-data": {"_CFURLString": a, "_CFURLStringType": 0}}} for a in apps]

DEFAULTS = {
    "NSGlobalDomain": {
        "AppleInterfaceStyle": "Dark",
        "AppleShowAllExtensions": True,
        "_HIHideMenuBar": False,
        "AppleMenuBarVisibleInFullscreen": False,
        "KeyRepeat": 2,
        "ApplePressAndHoldEnabled": False,
        "NSAutomaticSpellingCorrectionEnabled": False,
        "NSAutomaticCapitalizationEnabled": False,
        "NSAutomaticDashSubstitutionEnabled": False,
        "NSAutomaticPeriodSubstitutionEnabled": True,
        "NSAutomaticQuoteSubstitutionEnabled": False,
        "NSNavPanelExpandedStateForSaveMode": True,
        "com.apple.swipescrolldirection": True,
    },
    "com.apple.dock": {
        "autohide": True,
        "orientation": "bottom",
        "tilesize": 48,
        "minimize-to-application": True,
    },
    "com.apple.finder": {
        "AppleShowAllFiles": True,
        "ShowPathbar": True,
        "ShowStatusBar": True,
        "FXPreferredViewStyle": "clmv",
        "FXDefaultSearchScope": "SCcf",
    },
    "com.apple.screencapture": {
        "location": "~/Pictures/screenshots",
        "type": "png",
        "disable-shadow": True,
        "show-thumbnail": True,
        "style": "window",
        "showsClicks": True,
    },
    "com.apple.WindowManager": {"GloballyEnabled": False},
}

def mac_defaults(extra = {}):
    out = {d: dict(keys) for d, keys in DEFAULTS.items()}
    for d, keys in extra.items():
        out.setdefault(d, {}).update(keys)
    return [defaults(d, k, v) for d, keys in out.items() for k, v in keys.items()]
