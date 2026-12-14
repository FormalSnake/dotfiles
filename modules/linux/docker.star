load("//lib/paths.star", "STORE")
load("//modules/linux/store.star", "sh")

# Every account the spec manages on these hosts runs a rootless Docker daemon of its own, as
# itself, so a container escape lands in that account and not in root. kdesutter's root daemon
# (docker.service, /var/run/docker.sock) is his and stays as it is. dockerd-rootless.sh and
# rootlesskit come from his apt Docker; /etc/apparmor.d/rootlesskit lets the one at
# /usr/bin/rootlesskit make user namespaces, so the daemon runs that one.
HOSTS = ["skaibox"]

# rootlesskit maps the account's /etc/subuid and /etc/subgid ranges through these, which have to
# be setuid root. Ubuntu's own build, the same shadow as the installed passwd, taken from the .deb
# without apt. The build runs as root, so the store copies are root's. apt never updates them: an
# owner bumps the url to the new uidmap_*.deb when an Ubuntu security notice for shadow lands, which
# is when `apt-cache policy uidmap` offers a newer candidate than this pin. Building the new pin
# takes the setuid bit off every older copy still in the store for a rollback.
UIDMAP_BUILD = """set -e
dpkg-deb -x "$FSPEC_SRC"/uidmap_*.deb "$FSPEC_SRC/deb"
install -m 4755 "$FSPEC_SRC/deb/usr/bin/newuidmap" "$FSPEC_SRC/deb/usr/bin/newgidmap" "$FSPEC_OUT/"
for old in /opt/fspec/store/*-uidmap-*/newuidmap /opt/fspec/store/*-uidmap-*/newgidmap; do
    case "$old" in "$FSPEC_OUT"/*) ;; *) if [ -f "$old" ]; then chmod u-s,g-s "$old"; fi ;; esac
done
"""

HELPERS = [
    pkg(
        "uidmap",
        source = url("https://launchpad.net/ubuntu/+archive/primary/+files/uidmap_4.17.4-2ubuntu3.1_amd64.deb"),
        build = sh(UIDMAP_BUILD),
        bins = ["newuidmap", "newgidmap"],
    ),
    # The containers' network. dockerd-rootless.sh picks it when it is on PATH.
    pkg("slirp4netns", version = "v1.3.8", source = github("rootless-containers/slirp4netns", asset = "slirp4netns-x86_64"), bins = ["slirp4netns"]),
]

FISH = "set -gx DOCKER_HOST unix://$XDG_RUNTIME_DIR/docker.sock\n"
SH = 'export DOCKER_HOST="unix://$XDG_RUNTIME_DIR/docker.sock"\n'

def docker_env(host, fish):
    """The login profile line that points the docker CLI at the account's own daemon."""
    if host.name not in HOSTS:
        return ""
    return FISH if fish else SH

def rootless_docker(host):
    """The account's own daemon, the unit dockerd-rootless-setuptool.sh would write. Its data is
    in ~/.local/share/docker."""
    if host.name not in HOSTS:
        return []
    return [
        service(
            "docker",
            exec = "/usr/bin/dockerd-rootless.sh",
            user = True,
            restart = "always",
            description = "Docker, rootless",
            env = {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin:" + STORE},
            systemd = {
                "unit": {"Requires": "dbus.socket", "StartLimitBurst": 3, "StartLimitIntervalSec": "60s"},
                "Type": "notify",
                "NotifyAccess": "all",
                "ExecReload": "/bin/kill -s HUP $MAINPID",
                "TimeoutSec": 0,
                "RestartSec": 2,
                "LimitNOFILE": "infinity",
                "LimitNPROC": "infinity",
                "LimitCORE": "infinity",
                "TasksMax": "infinity",
                "Delegate": "yes",
                "KillMode": "mixed",
            },
        ),
        # The user manager's environment, so the CanaryCode server's agents reach the same daemon.
        # Read when the manager starts or reloads; a running service sees it after its restart.
        file("~/.config/environment.d/50-docker.conf", content = "DOCKER_HOST=unix://${XDG_RUNTIME_DIR}/docker.sock\n"),
    ]

def docker(host):
    """The host's part: the helpers for every account, and the first user's daemon (fish)."""
    if host.name not in HOSTS:
        return []
    return HELPERS + rootless_docker(host) + [file("~/.config/fish/conf.d/fspec-docker.fish", content = FISH)]
