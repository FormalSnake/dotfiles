load("//lib/paths.star", "STORE")
load("//lib/units.star", "gui")
load("//modules/linux/store.star", "sh", "usr_bin")

# 1Password from the vendor's tarball, for Arch, with what its after-install.sh does as root. The app
# answers its browser helper and `op` only when they run with these groups, which nobody joins.
GROUPS = """g onepassword 31001
g onepassword-cli 31002
"""

BUILD = """set -e
cp -a "$FSPEC_SRC"/*/. "$FSPEC_OUT/"
cd "$FSPEC_OUT"
sed -i "s|^Exec=/opt/1Password/1password|Exec=/usr/bin/1password|" resources/com.onepassword.OnePassword.desktop
chown root:root chrome-sandbox
chmod 4755 chrome-sandbox
chown root:31001 1Password-BrowserSupport
chmod 2755 1Password-BrowserSupport
"""

CLI_BUILD = """set -e
install -o root -g 31002 -m 2755 "$FSPEC_SRC/op" "$FSPEC_OUT/op"
"""

EXTENSION = "chrome-extension://aeblfdkhhhdcdjpifhhbdiojplfjncoa/"

def onepassword(host):
    arch, short = ("aarch64", "arm64") if host.platform.arch == "aarch64" else ("x86_64", "x64")
    return [
        file("/etc/sysusers.d/onepassword.conf", content = GROUPS),
        service(
            "onepassword-groups",
            exec = "/usr/bin/systemd-sysusers /etc/sysusers.d/onepassword.conf",
            description = "Create 1Password's groups",
            systemd = {"Type": "oneshot", "RemainAfterExit": True},
        ),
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
        build = sh(CLI_BUILD),
        bins = ["op"],
    )]

ONEPASSWORD_TRAY = gui("1password", "/usr/bin/1password --silent", "1Password (tray)", restart = "on_failure", needs = "/usr/bin/1password", RestartSec = 2)
