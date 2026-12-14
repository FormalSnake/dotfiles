# CanaryCode's headless browser runs Chrome's sandbox in a user namespace, which Ubuntu 23.10+ lets
# only a binary an AppArmor profile names make. This is what `t3 browser setup` writes as root
# (apps/server/src/preview/PreviewBrowserHost.ts in CanaryCode), for every account here, since sudo
# on these hosts runs fspec alone. The profile grants userns to that one binary, as Ubuntu's own
# /etc/apparmor.d/chrome does for Chrome. Its path differs on purpose from the `/**/` that setup
# writes: only the base dirs CanaryCode installs it under in a home, ~/.canarycode-app (and its
# dev/), ~/.t3 before the move, and a worktree's .canarycode or .t3. Setup reloads a profile it
# finds as it is, so it never puts its own text back.
HOSTS = ["skaibox"]

PROFILE = "/etc/apparmor.d/t3-chrome-headless-shell"

PROFILE_TEXT = """# Owned by fspec (modules/linux/browser.star): lets CanaryCode's headless browser use Chrome's sandbox.
abi <abi/4.0>,
include <tunables/global>

profile t3-chrome-headless-shell /home/*/{.canarycode-app,.canarycode-app/dev,.t3,**/.canarycode,**/.t3}/tools/chrome-headless-shell/*/*/chrome-headless-shell flags=(unconfined) {
  userns,

  include if exists <local/t3-chrome-headless-shell>
}
"""

# apparmor.service loads the profile at boot; this loads it into the running kernel whenever the
# file changes.
RELOAD_PATH = """[Unit]
Description=Load the CanaryCode browser's AppArmor profile when it changes

[Path]
PathChanged=%s
Unit=fspec-apparmor-t3-chrome.service

[Install]
WantedBy=paths.target
""" % PROFILE

def browser_sandbox(host):
    if host.name not in HOSTS:
        return []
    return [
        file(PROFILE, content = PROFILE_TEXT),
        service(
            "apparmor-t3-chrome",
            exec = "/usr/sbin/apparmor_parser -r " + PROFILE,
            description = "Load the CanaryCode browser's AppArmor profile",
            systemd = {"Type": "oneshot", "unit": {"After": "apparmor.service"}},
        ),
        file("/etc/systemd/system/fspec-apparmor-t3-chrome.path", content = RELOAD_PATH),
        service("fspec-apparmor-t3-chrome.path"),
    ]
