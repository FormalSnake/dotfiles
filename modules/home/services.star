load("//lib/paths.star", "BIN", "HOME", "STORE")
load("//lib/units.star", "autostart", "gui", "oneshot")

MACBOOK_MOUNT = HOME + "/.macbook"

SERVICES = [
    # `formalshell install` names these units, and its watchdog restarts them by name.
    service("formalshell.service", user = True),
    service("formalshell-watchdog.timer", user = True),
    # Serves ~/.ssh/id_ed25519, which the other hosts accept.
    service("gcr-ssh-agent.socket", user = True),
    # The keyring with its pkcs11 and secrets parts. The daemon PAM starts for an autologin has
    # neither, so it refuses the boot lock's unlock, and the distro's autostart entries that add
    # them show only under GNOME, MATE and Xfce.
    service("gnome-keyring-daemon.socket", user = True),
    # The spec checkout FSPEC_SPEC names, which `fspec app` commits installs from the shell to and
    # fast-forwards before each one. Cloned over https since the repo is public; pushes
    # authenticate through gh.
    oneshot(
        "formalspec-checkout",
        "/usr/bin/sh -c 'test -d " + HOME + "/.config/formalspec/.git || git clone -q " +
        "-c credential.helper= -c \"credential.helper=!gh auth git-credential\" " +
        "https://github.com/FormalSnake/dotfiles.git " + HOME + "/.config/formalspec'",
        "Clone the spec that installs from the shell commit to",
        user = True,
        unit = {"After": "network-online.target"},
    ),

    # formalwm reads its settings at start and on `reload`, so an apply that rewrites settings.json
    # changes nothing in the running session (the screenshot binds stayed the old verbs after one).
    # Not RemainAfterExit: a path unit cannot start a unit that still counts as active.
    oneshot(
        "formalwm-reload",
        "/usr/bin/sh -c 'for s in \"$XDG_RUNTIME_DIR\"/shojiwm.wayland-*.sock; do [ -S \"$s\" ] && printf \"reload\\n\" | socat - UNIX-CONNECT:\"$s\"; done; true'",
        "Tell the running formalwm to read settings.json again",
        user = True,
        remain = False,
    ),
    file("~/.config/systemd/user/formalwm-reload.path", content = """[Unit]
Description=Reload formalwm when settings.json changes

[Path]
PathChanged=%h/.config/formalwm/settings.json
Unit=fspec-formalwm-reload.service

[Install]
WantedBy=paths.target
"""),
    service("formalwm-reload.path", user = True),

    autostart("beeper", STORE + "/beeper", "Beeper", needs = STORE + "/beeper"),
    autostart("signal", "/usr/bin/flatpak run org.signal.Signal --start-in-tray", "Signal (tray)"),
    autostart("messages", STORE + "/messages", "Messages", needs = STORE + "/messages"),
    # Mounts any drive plugged in under /run/media. A host's ~/.config/udiskie/config.yml skips the
    # volumes it mounts with units of its own.
    gui("udiskie", "/usr/bin/udiskie --automount --no-tray", "udiskie (automount removable drives)", restart = "on_failure", needs = "/usr/bin/udiskie"),
    gui("1password", "/usr/bin/1password --silent", "1Password (tray)", restart = "on_failure", needs = "/usr/bin/1password", RestartSec = 2),
    gui(
        "wl-clip-persist",
        STORE + "/wl-clip-persist --clipboard regular",
        "wl-clip-persist (keep regular clipboard alive)",
        formalshell = True,
        needs = STORE + "/wl-clip-persist",
    ),
    gui(
        "librepods",
        STORE + "/librepods --headless",
        "librepods AirPods daemon (omarchy-pods build, headless)",
        restart = "on_failure",
        env = {"QT_LOGGING_RULES": "openpods.debug=false"},
        RestartSec = 5,
    ),
    gui(
        "macbook-mount",
        "/usr/bin/sshfs -f -o reconnect -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o ConnectTimeout=10 -o idmap=user macbook: " + MACBOOK_MOUNT,
        "SSHFS mount of the macbook's home at ~/.macbook",
        restart = "on_failure",
        unit = {"After": ["graphical-session.target", "fspec-1password.service"], "Wants": "fspec-1password.service", "StartLimitIntervalSec": 0},
        RestartSec = 30,
        ExecStartPre = ["-/usr/bin/fusermount3 -uz " + MACBOOK_MOUNT, "/usr/bin/mkdir -p " + MACBOOK_MOUNT],
        ExecStopPost = "-/usr/bin/fusermount3 -uz " + MACBOOK_MOUNT,
    ),
    gui(
        "dualsense-sync",
        "/usr/bin/dualsensectl monitor add " + BIN + "/dualsense-settle",
        "Paint the DualSense lightbar and player LEDs on hotplug",
        restart = "always",
        needs = "/usr/bin/dualsensectl",
        RestartSec = 5,
    ),
    gui("dualsense-agents", BIN + "/dualsense-agents", "Mirror T3 Code agent state onto the DualSense lightbar", restart = "always", RestartSec = 30),
    timer("dualsense-battery", exec = BIN + "/dualsense-sync", schedule = "*/2 * * * *", user = True),
    gui("streamdeck-keys", BIN + "/streamdeck-keys", "Stream Deck keys for T3 Code agents, system and Discord controls", restart = "always", RestartSec = 5),
    # An apply that swaps the script leaves the old one running, Phoenix bridge and all.
    oneshot(
        "streamdeck-keys-restart",
        "/usr/bin/systemctl --user try-restart fspec-streamdeck-keys.service",
        "Restart streamdeck-keys when its script changes",
        user = True,
        remain = False,
    ),
    file("~/.config/systemd/user/streamdeck-keys-restart.path", content = """[Unit]
Description=Restart streamdeck-keys when its script changes

[Path]
PathChanged=%h/.local/bin/streamdeck-keys
Unit=fspec-streamdeck-keys-restart.service

[Install]
WantedBy=paths.target
"""),
    service("streamdeck-keys-restart.path", user = True),
    # Without a delay it burns its start limit while the compositor goes away at logout.
    gui(
        "swayidle",
        "/usr/bin/swayidle -w timeout 900 " + BIN + "/idle-lock",
        "Idle manager for Wayland",
        restart = "always",
        unit = {"ConditionEnvironment": "WAYLAND_DISPLAY"},
        RestartSec = 2,
    ),
    gui(
        "panel-gamma",
        STORE + "/wl-gammarelay-rs run",
        "Punchier panel gamma via wl-gammarelay-rs",
        restart = "on_failure",
        formalshell = True,
        needs = STORE + "/wl-gammarelay-rs",
        Type = "dbus",
        BusName = "rs.wl-gammarelay",
        RestartSec = 2,
        ExecStartPost = "/usr/bin/busctl --user set-property rs.wl-gammarelay / rs.wl.gammarelay Gamma d 1.1",
    ),
    gui("power-saver-dim", BIN + "/power-saver-dim", "Dim backlight while the power-saver profile is active", restart = "always", RestartSec = 2),
    oneshot(
        "gtk-session-css",
        BIN + "/gtk-session-css",
        "Point GTK's session.css at the FormalShell desktop's theme",
        user = True,
        remain = False,
        unit = {"Before": ["wayland-session-pre@hyprland.desktop.target", "wayland-session-pre@formalwm.desktop.target"]},
        install = {"WantedBy": ["wayland-session-pre@hyprland.desktop.target", "wayland-session-pre@formalwm.desktop.target"]},
    ),
    gui(
        "nordvpn-tray-off",
        BIN + "/nordvpn-tray-off",
        "Disable the NordVPN tray icon (upstream double-registers it)",
        needs = "/usr/bin/nordvpn",
        Type = "oneshot",
        RemainAfterExit = True,
    ),
    gui(
        "easyeffects",
        "/usr/bin/easyeffects --hide-window --service-mode",
        "Easyeffects daemon",
        restart = "on_failure",
        unit = {"After": ["graphical-session.target", "pipewire.service"], "PartOf": ["graphical-session.target", "pipewire.service"], "Wants": "pipewire.service"},
        RestartSec = 5,
        ExecStop = "/usr/bin/easyeffects --quit",
        KillMode = "mixed",
        TimeoutStopSec = 10,
    ),
    gui(
        "ee-preset-sync",
        BIN + "/ee-preset-sync",
        "Sync EasyEffects output preset to the default sink",
        restart = "on_failure",
        unit = {"After": ["pipewire.service", "fspec-easyeffects.service"], "BindsTo": "fspec-easyeffects.service"},
        RestartSec = 2,
        install = {"WantedBy": "fspec-easyeffects.service"},
    ),
    timer("fish-completions", exec = "/usr/bin/fish -c fish_update_completions", schedule = "0 4 * * 0", user = True),
    oneshot(
        "xrdb-merge",
        "/usr/bin/xrdb -merge " + HOME + "/.Xresources",
        "Merge ~/.Xresources into the Xwayland resource database",
        user = True,
        unit = {"After": "graphical-session.target", "PartOf": "graphical-session.target", "ConditionEnvironment": "DISPLAY"},
        install = {"WantedBy": "graphical-session.target"},
    ),
    oneshot(
        "dconf-load",
        "/usr/bin/sh -c 'dconf load / < " + HOME + "/.config/fspec/dconf.ini'",
        "Load the GNOME interface keys from ~/.config/fspec/dconf.ini",
        user = True,
    ),
    service(
        "audio-autoswitch",
        exec = BIN + "/audio-autoswitch",
        user = True,
        restart = "always",
        description = "Move Bluetooth audio cards that come up profile-less to A2DP",
        systemd = {"RestartSec": 3, "unit": {"After": "wireplumber.service"}, "install": {"WantedBy": "pipewire.service"}},
    ),
]
