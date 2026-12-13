load("//lib/paths.star", "LIBEXEC", "STORE")
load("//lib/units.star", "oneshot")

def nvidia(name, **kw):
    return pkg(name, source = zypper(repo = "nvidia"), **kw)

POWERD = [service("nvidia-powerd")]

# Tumbleweed: NVIDIA's own repo; G07 is the newest series it carries. The meta package pulls the
# signed open kernel module.
NVIDIA_TUMBLEWEED = [
    repo(
        "nvidia",
        url = "https://download.nvidia.com/opensuse/tumbleweed",
        key = "https://download.nvidia.com/opensuse/tumbleweed/repodata/repomd.xml.key",
        fingerprint = "2FB03195DECD49492BD1C17AB1D0D788DB27FD5A",
    ),
    nvidia("nvidia-open-driver-G07-signed-kmp-meta"),
    nvidia("nvidia-video-G07"),
    nvidia("nvidia-gl-G07"),
    nvidia("nvidia-gl-G07-32bit"),
    nvidia("nvidia-compute-utils-G07", services = POWERD),
    nvidia("nvidia-settings"),
]

# CachyOS: the open modules prebuilt for each kernel and signed with its key, the only ones they
# load. nvidia-utils has to be the version they were built against, which pacman holds them to.
NVIDIA_CACHYOS = [
    pkg("linux-cachyos-eac-nvidia-open", source = pacman()),
    pkg("linux-cachyos-nvidia-open", source = pacman()),
    pkg("nvidia-utils", source = pacman(), services = POWERD),
    pkg("lib32-nvidia-utils", source = pacman()),
    pkg("nvidia-settings", source = pacman()),
]

NVIDIA = [
    lambda host: NVIDIA_CACHYOS if host.distro == "cachyos" else NVIDIA_TUMBLEWEED,
    # nvidia-powerd is what lifts the GPU from its 50 W base to 115 W (Dynamic Boost). After a
    # burst of driver errors it exits 0, and the vendor unit then hit its start limit and stayed
    # down, leaving games at half power until the next boot.
    file("/etc/systemd/system/nvidia-powerd.service.d/restart.conf", content = """[Unit]
StartLimitIntervalSec=0

[Service]
Restart=always
RestartSec=5
"""),
    # Flip stamps and events come from this kernel thread; see the script. Not left active, so
    # the udev rule (rootfs) can run it again when nvidia_modeset is reloaded.
    oneshot(
        "nvidia-modeset-rt",
        LIBEXEC + "/nvidia-modeset-rt",
        "Run nvidia-modeset/kthread_q at SCHED_FIFO 2",
        remain = False,
        unit = {"After": "systemd-modules-load.service", "Before": "greetd.service"},
    ),
    # The ASUS MUX routes the internal panel through the dGPU; the firmware applies it next boot.
    lambda host: oneshot(
        "gpu-mux-dgpu",
        LIBEXEC + "/gpu-mux-dgpu",
        "Route the internal panel through the dGPU (ASUS MUX)",
        remain = False,
        unit = {"After": _asusd(host), "ConditionPathExists": "/sys/devices/platform/asus-nb-wmi/gpu_mux_mode"},
    ),
]

# The unit asusd runs as: Arch's own on CachyOS, the spec's for the store copy elsewhere.
ASUSD = {"cachyos": "asusd.service"}

def _asusd(host):
    return ASUSD.get(host.distro, "fspec-asusd.service")

# CachyOS has asusctl in Arch's extra. Tumbleweed has no package; the release's Arch build needs
# only glibc and libudev. Its udev rule wants asusd.service by that name, so the unit below
# carries the store path instead.
ASUSCTL_STORE = [
    pkg(
        "asusctl",
        version = "6.5.0",
        source = github("OpenGamingCollective/asusctl", asset = "asusctl-*-x86_64.pkg.tar.zst"),
        bins = ["asusd", "asusctl"],
        etc = {"dbus-1/system.d/asusd.conf": "usr/share/dbus-1/system.d/asusd.conf"},
    ),
    # asusd reads its keyboard table only from here; the pacman package installs it there itself.
    file("/usr/share/asusd/aura_support.ron", mode = "link", target = "/opt/fspec/current/pkgs/asusctl/usr/share/asusd/aura_support.ron"),
    service(
        "asusd",
        exec = STORE + "/asusd",
        restart = "on_failure",
        description = "ASUS Notebook Control",
        env = {"IS_SERVICE": "1"},
        systemd = {
            "Type": "dbus",
            "BusName": "xyz.ljones.Asusd",
            "ExecStartPre": "/usr/bin/sleep 1",
            "RestartSec": 1,
            "TimeoutSec": 10,
            "ConfigurationDirectory": "asusd",
            "unit": {"After": ["nvidia-powerd.service", "systemd-udevd.service"], "StartLimitIntervalSec": 500, "StartLimitBurst": 5, "ConditionPathExists": STORE + "/asusd"},
        },
    ),
]

ASUS = [
    lambda host: [pkg("asusctl", source = pacman(), services = [service("asusd")])] if host.distro == "cachyos" else ASUSCTL_STORE,
    lambda host: oneshot(
        "asus-aura",
        LIBEXEC + "/asus-aura",
        "80% charge limit",
        unit = {"After": _asusd(host), "Requires": _asusd(host)},
    ),
]

# Driven remotely: a deactivated Wi-Fi once left it off the tailnet for 50 minutes.
NETWORK = [
    service("systemd-resolved"),
    file("/etc/resolv.conf", mode = "link", target = "/run/systemd/resolve/stub-resolv.conf"),
    timer("wifi-reconnect", exec = LIBEXEC + "/wifi-reconnect", schedule = "*/2 * * * *"),
]

WEBCAM = [
    service(
        "webcam-refresh",
        exec = LIBEXEC + "/webcam-refresh",
        user = True,
        restart = "always",
        description = "Restart the webcam after each use, so its autofocus does not stay hung",
        systemd = {"RestartSec": 3, "install": {"WantedBy": "default.target"}},
    ),
]

HARDWARE = NVIDIA + ASUS + NETWORK + WEBCAM
