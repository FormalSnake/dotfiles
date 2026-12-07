# Spaceman tiling with the FormalShell binds, workspaces and rules, Super on a hyper key. Right Option stays AltGr for
# the Spanish ISO layout, so right Command is the hyper key: ctrl+alt+cmd, without shift, so the
# shift binds stay their own chords.

HYPER = ["control", "option", "command"]

def _key(key, to, shift = False):
    return {
        "type": "basic",
        "from": {"key_code": key, "modifiers": {"mandatory": HYPER + (["shift"] if shift else [])}},
        "to": [to],
    }

def _open(*args):
    return {"shell_command": "open " + " ".join(args)}

# The FormalShell binds Spaceman has no action for: it cannot spawn or close.
LAUNCH = [
    _key("return_or_enter", _open("-na", "Ghostty")),
    _key("b", _open("-na", "Helium", "--args", "--new-window")),
    _key("q", {"key_code": "w", "modifiers": ["left_command"]}),
    _key("spacebar", {"key_code": "spacebar", "modifiers": ["left_command"]}),
    _key("s", {"key_code": "5", "modifiers": ["left_command", "left_shift"]}, shift = True),
]

KARABINER = {
    "global": {"show_in_menu_bar": False},
    "profiles": [{
        "name": "Default",
        "selected": True,
        "virtual_hid_keyboard": {"keyboard_type_v2": "iso"},
        # formalwm's caps:escape.
        "simple_modifications": [{"from": {"key_code": "caps_lock"}, "to": [{"key_code": "escape"}]}],
        "complex_modifications": {"rules": [
            {
                "description": "Right Command is hyper (ctrl+alt+cmd)",
                "manipulators": [{
                    "type": "basic",
                    "from": {"key_code": "right_command", "modifiers": {"optional": ["any"]}},
                    "to": [{"key_code": "left_control", "modifiers": ["left_option", "left_command"]}],
                }],
            },
            {"description": "Hyper launches and closes like FormalShell", "manipulators": LAUNCH},
        ]},
    }],
}

spaceman = [
    pkg("anomaly-spaceman", source = brew(cask = True)),
    pkg("karabiner-elements", source = brew(cask = True)),
    file("~/Library/Application Support/Spaceman/config.toml", src = "modules/spaceman/config.toml", perms = "0600"),
    file("~/.config/karabiner/karabiner.json", content = KARABINER, format = "json"),
]
