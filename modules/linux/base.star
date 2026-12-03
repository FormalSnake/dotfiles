load("//lib/keys.star", "AUTHORIZED_KEYS")
load("//lib/paths.star", "LIBEXEC", "STORE", "USER")
load("//lib/tree.star", "tree")
load("//lib/units.star", "oneshot")

PODMAN_PRUNE = "/bin/sh -c 'command -v podman >/dev/null || exit 0; exec podman image prune -af --filter until=72h'"

GROUPS = ["wheel", "video", "audio", "input", "docker", "uinput", "i2c", "nordvpn", "ancs4linux"]

# Tumbleweed's vendor repos and codecs. Both vendors document these baseurls for openSUSE. fspec
# imports a key only when its fingerprint matches.
REPOS = [
    repo(
        "1password",
        url = "https://downloads.1password.com/linux/rpm/stable/x86_64",
        key = "https://downloads.1password.com/linux/keys/1password.asc",
        fingerprint = "3FEF9748469ADBE15DA7CA80AC2D62742012EA22",
    ),
    repo(
        "nordvpn",
        url = "https://repo.nordvpn.com/yum/nordvpn/centos/x86_64",
        key = "https://repo.nordvpn.com/gpg/nordvpn_public.asc",
        fingerprint = "BC5480EFEC5C081CE5BCFBE26B219E535C964CA1",
    ),
    # Tumbleweed's ffmpeg decodes h264 only through libopenh264, and its own libopenh264-8 is
    # the noopenh264 stub, so FormalShell's animated album covers (h264 mp4s) never decode.
    # openSUSE builds the real one; Cisco hosts it (the patent licence covers only their
    # binaries). Same vendor and a newer version than the stub, so it replaces it in place.
    repo(
        "openh264",
        url = "https://codecs.opensuse.org/openh264/openSUSE_Tumbleweed",
        key = "https://codecs.opensuse.org/openh264/openSUSE_Tumbleweed/repodata/repomd.xml.key",
        fingerprint = "AD485664E901B867051AB15F35A2F86E29B700A4",
    ),
    pkg("libopenh264-8", source = zypper(repo = "openh264")),
    # openSUSE strips HEVC from its ffmpeg, so mpv cannot play the iPhone mirror stream.
    # Packman Essentials builds the same ffmpeg version with it; zypper(repo = ...) installs
    # with --from, which moves the already-installed openSUSE libs over to Packman.
    repo(
        "packman-essentials",
        url = "https://ftp.gwdg.de/pub/linux/misc/packman/suse/openSUSE_Tumbleweed/Essentials",
        key = "https://ftp.gwdg.de/pub/linux/misc/packman/suse/openSUSE_Tumbleweed/Essentials/repodata/repomd.xml.key",
        fingerprint = "F8875B880D518B6B8C530D1345A1D0671ABD1AFB",
    ),
    pkg("ffmpeg-packman", source = zypper([
        "ffmpeg-8", "libavcodec62", "libavdevice62", "libavfilter11", "libavformat62",
        "libavutil60", "libswresample6", "libswscale9",
    ], repo = "packman-essentials")),
]

# sshd, syncthing, LocalSend, UxPlay and mDNS. The tailnet is trusted (rootfs/etc/firewalld).
FIREWALL_TCP = [22, 7000, 7001, 7100, 22000, 53317]
FIREWALL_UDP = [5353, 6000, 6001, 7011, 22000, 53317]

def firewall(tcp = [], udp = [], udp_ranges = []):
    ports = ['  <port protocol="tcp" port="%d"/>' % p for p in FIREWALL_TCP + tcp]
    ports += ['  <port protocol="udp" port="%d"/>' % p for p in FIREWALL_UDP + udp]
    ports += ['  <port protocol="udp" port="%s"/>' % r for r in udp_ranges]
    return file("/etc/firewalld/zones/public.xml", content = "\n".join([
        '<?xml version="1.0" encoding="utf-8"?>',
        "<zone>",
        "  <short>Public</short>",
    ] + ports + ["</zone>", ""]))

def rootfs(host, distro):
    """modules/linux/rootfs/, then on CachyOS modules/linux/rootfs-cachyos/ over it, then
    hosts/<host>/rootfs/, each a mirror of /."""
    skip = ["etc/NetworkManager/conf.d/90-kyan-dns.conf", "etc/formalshell-greeter/wayland-sessions/plasma.desktop"] if host == "g815" else []
    roots, rename = ["modules/linux/rootfs/"], {}
    if distro == "cachyos":
        # scx_loader reads its own config, and Arch's earlyoom unit reads /etc/default.
        skip = skip + ["etc/default/scx"]
        rename = {"etc/sysconfig/earlyoom": "etc/default/earlyoom"}
        roots.append("modules/linux/rootfs-cachyos/")
    return tree(roots + ["hosts/%s/rootfs/" % host], skip = skip, rename = rename, perms = {"/etc/sudoers.d/10-fspec": "0440", "/usr/libexec/fspec/fspec": "0755"}) + [
        file("/etc/ssh/authorized_keys.d/" + USER, content = AUTHORIZED_KEYS),
    ]

FILES = [
    file("/etc/localtime", mode = "link", src = "/usr/share/zoneinfo/Atlantic/Canary"),
    # A migration runbook writes this passwordless grant for the first apply.
    file("/etc/sudoers.d/99-first-apply", mode = "absent"),
    # fspec-switch copies NixOS's `%wheel ... SETENV: ALL` here; it sorts after 10-fspec, and
    # sudo's last match wins, so it took NOPASSWD away once pam_ssh_agent_auth was gone.
    file("/etc/sudoers.d/50-fspec-inherit", mode = "absent"),
]

# ananicy-cpp reads only /etc/ananicy.d. The target arrives with ananicy-rules, later in the apply.
# CachyOS's cachyos-ananicy-rules installs the directory itself.
ANANICY_RULES = file("/etc/ananicy.d", mode = "link", target = "/usr/local/share/ananicy-rules/cachyos")

def mask(unit):
    return file("/etc/systemd/system/" + unit, mode = "link", target = "/dev/null")

# What a CachyOS install enables that the spec does otherwise: earlyoom over systemd-oomd and the
# regulatory domain from the cfg80211 kernel argument. Then the parts of cachyos-settings that
# would break a host: the watchdog blacklist takes the driver RuntimeWatchdogSec reboots a hung
# resume through, the writeback caps hold a USB disk to 16 MB of dirty pages (the g815's build
# overflow), and NVIDIA runtime power management sleeps the GPU the MUX wires the panel to.
CACHYOS_MASKS = [mask(u) for u in ["systemd-oomd.service", "systemd-oomd.socket", "cachyos-iw-set-regdomain.path"]] + [
    file(path, mode = "link", target = "/dev/null")
    for path in [
        "/etc/modprobe.d/blacklist.conf",
        "/etc/udev/rules.d/61-writeback-limits.rules",
        "/etc/udev/rules.d/71-nvidia.rules",
    ]
] + [
    # fspec switch writes a capped one; cachyos-settings' zram covers all of RAM.
    file("/etc/systemd/zram-generator.conf", mode = "absent"),
]

def services(distro):
    """The system units every Linux host runs, the scheduler and ananicy-cpp as `distro` has them."""
    cachyos = distro == "cachyos"
    return [service(s) for s in [
        "sshd", "bluetooth", "chronyd", "irqbalance", "avahi-daemon", "cups-browsed",
        "earlyoom", "firewalld", "scx_loader" if cachyos else "scx", "usbflux-export.socket", "formalshell-greeter-mirror.path",
        "tuned", "tuned-ppd", "docker.socket", "syncthing@kyandesutter",
    ] + (["pci-latency", "cachyos-rate-mirrors.timer"] if cachyos else [])] + [
        oneshot("hwdb", "/usr/bin/systemd-hwdb update", "Compile /etc/udev/hwdb.d"),
        # Tumbleweed boots to multi-user.target, under which greetd never starts.
        service("greetd", display_manager = True),
        service(
            "formalshell-power-poll",
            exec = LIBEXEC + "/formalshell-power-poll",
            restart = "on_failure",
            description = "FormalShell USB-C and CPU power readings for the Power panel",
            systemd = {"RuntimeDirectory": "formalshell", "RuntimeDirectoryMode": "0755"},
        ),
        service(
            "ancs4linux-observer",
            exec = STORE + "/ancs4linux-observer",
            description = "ancs4linux Observer daemon (ANCS notifications over BLE)",
            systemd = {"Type": "dbus", "BusName": "ancs4linux.Observer", "unit": {"Requires": "bluetooth.service", "After": "bluetooth.service", "ConditionPathExists": STORE + "/ancs4linux-observer"}},
        ),
        service(
            "ancs4linux-advertising",
            exec = STORE + "/ancs4linux-advertising",
            description = "ancs4linux Advertising daemon (BLE pairing)",
            systemd = {"Type": "dbus", "BusName": "ancs4linux.Advertising", "unit": {"Requires": "bluetooth.service", "After": "bluetooth.service", "ConditionPathExists": STORE + "/ancs4linux-advertising"}},
        ),
        # CachyOS ships the daemon and its unit.
        service("ananicy-cpp") if cachyos else service(
            "ananicy-cpp",
            exec = STORE + "/ananicy-cpp start",
            restart = "always",
            description = "Ananicy-Cpp - ANother Auto NICe daemon in C++",
            systemd = {
                "ExecReload": STORE + "/ananicy-cpp --reload",
                "Nice": -5,
                "SuccessExitStatus": 143,
                "OOMScoreAdjust": -999,
                "RestartSec": 10,
                "MemoryHigh": "16M",
                "MemoryMax": "64M",
                "unit": {"After": "local-fs.target", "ConditionPathExists": STORE + "/ananicy-cpp"},
            },
        ),
        oneshot(
            "nordvpn-settings",
            LIBEXEC + "/nordvpn-settings",
            "Enforce declarative NordVPN settings (allowlist, LAN discovery)",
            Group = "nordvpn",
            Environment = "HOME=/root",
            unit = {"After": "nordvpnd.service", "Requires": "nordvpnd.service"},
        ),
        oneshot(
            "tailscale-nordvpn-routing",
            LIBEXEC + "/tailscale-nordvpn-routing",
            "Route Tailscale's marked underlay through the NordVPN tunnel",
            unit = {"After": ["nordvpnd.service", "tailscaled.service"], "Wants": "tailscaled.service"},
        ),
        timer("docker-prune", exec = "/usr/bin/docker system prune -f --all --filter until=72h", schedule = "0 0 * * *"),
        timer("fspec-gc", exec = "/usr/local/bin/fspec gc --older-than 14d", schedule = "30 0 * * *"),
        # fspec builds in root's and the user's rootless podman, each its own image store; every base
        # image a build pulled stays there after its tag moves on. A timer's name is its key across
        # both scopes, so the user one needs its own.
        timer("podman-prune", exec = PODMAN_PRUNE, schedule = "15 0 * * *"),
        timer("podman-prune-user", exec = PODMAN_PRUNE, schedule = "15 0 * * *", user = True),
        # Full debuginfo is most of a dev target/ (kopuz: 20 of 30 GB in deps). Cargo reads the
        # .cargo/config.toml of every parent directory, so this one covers each user's checkouts,
        # the rig slots' included. Line tables keep backtraces readable; a debugger session needs
        # `debug = true` back for that run.
        file("/home/.cargo/config.toml", content = '[profile.dev]\ndebug = "line-tables-only"\n'),
        # An app update leaves its old runtime installed; on the g815 that was 3 runtimes nobody used.
        timer("flatpak-prune", exec = "/usr/bin/flatpak uninstall --unused -y --noninteractive", schedule = "45 0 * * *"),
    ]

def swapfile():
    """The 16 GB swapfile in @swap behind zram; swap.mount is per host."""
    return [service("swap.mount"), service("swap-swapfile.swap")]
