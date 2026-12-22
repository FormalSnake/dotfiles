load("//lib/paths.star", "LIBEXEC", "STORE")
load("//lib/units.star", "gui")
load("//modules/linux/store.star", "sh", "usr_bin")

# 1Password from the vendor's tarball, for Arch, with what its after-install.sh does as root. The app
# answers its browser helper and `op` only when they run with these groups, which nobody joins. The
# ids are set because 1Password wants them over 1000 and systemd-sysusers would pick lower ones.
GROUPS = """g onepassword 31001
g onepassword-cli 31002
"""

BUILD = """set -e
cp -a "$FSPEC_SRC"/*/. "$FSPEC_OUT/"
cd "$FSPEC_OUT"
sed -i "s|^Exec=/opt/1Password/1password|Exec=/usr/bin/1password|" resources/com.onepassword.OnePassword.desktop
"""

SETUP = LIBEXEC + "/onepassword-setup"

# /opt/fspec, not the `current` link in it: a new generation is a rename over the link.
SETUP_PATH = """[Unit]
Description=Give a new generation's 1Password its groups

[Path]
PathChanged=/opt/fspec
Unit=fspec-onepassword-setup.service

[Install]
WantedBy=paths.target
"""

EXTENSION = "chrome-extension://aeblfdkhhhdcdjpifhhbdiojplfjncoa/"

def onepassword(host):
    arch, short = ("aarch64", "arm64") if host.platform.arch == "aarch64" else ("x86_64", "x64")
    return [
        file("/etc/sysusers.d/onepassword.conf", content = GROUPS),
        file(SETUP, src = "modules/linux/onepassword-setup", perms = "0755"),
        service(
            "onepassword-setup",
            exec = SETUP,
            description = "Give 1Password's helpers their groups",
            systemd = {"Type": "oneshot"},
        ),
        file("/etc/systemd/system/fspec-onepassword-setup.path", content = SETUP_PATH),
        service("fspec-onepassword-setup.path"),
        pkg(
            "1password",
            source = url("https://downloads.1password.com/linux/tar/stable/%s/1password-8.12.48.%s.tar.gz" % (arch, short)),
            build = sh(BUILD),
            bins = ["1password", "1Password-BrowserSupport"],
            share = dict([("applications/com.onepassword.OnePassword.desktop", "resources/com.onepassword.OnePassword.desktop")] + [
                ("icons/hicolor/%s/apps/1password.png" % s, "resources/icons/hicolor/%s/apps/1password.png" % s)
                for s in ["32x32", "64x64", "256x256", "512x512"]
            ]),
        ),
        usr_bin("1password"),
        # Unlocking with the login password, for the app, `op` and the ssh agent.
        file("/etc/polkit-1/actions/com.1password.1Password.policy", src = "modules/linux/onepassword.policy"),
        # 1Password knows neither Helium nor its folder. The first file has it trust the browser, the
        # second tells Helium's extension where the app's helper is.
        file("/etc/1password/custom_allowed_browsers", content = "helium\n"),
        file("~/.config/net.imput.helium/NativeMessagingHosts/com.1password.1password.json", content = {
            "name": "com.1password.1password",
            "description": "1Password BrowserSupport",
            "path": STORE + "/1Password-BrowserSupport",
            "type": "stdio",
            "allowed_origins": [EXTENSION],
        }),
    ]

def onepassword_cli(host):
    deb = "arm64" if host.platform.arch == "aarch64" else "amd64"
    return [pkg(
        "1password-cli",
        source = url("https://cache.agilebits.com/dist/1P/op2/pkg/v2.42.0/op_linux_%s_v2.42.0.zip" % deb),
        bins = ["op"],
    )]

ONEPASSWORD_TRAY = gui("1password", "/usr/bin/1password --silent", "1Password (tray)", restart = "on_failure", needs = "/usr/bin/1password", RestartSec = 2)
