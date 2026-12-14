load("//lib/paths.star", "LIBEXEC", "USER")
load("//members.star", "FORMER", "MEMBERS")

SCRIPT = LIBEXEC + "/fspec-ard-access"

# Remote Management lists who Screen Sharing lets in. Turning it on stays a choice made on the Mac
# itself, in System Settings, Sharing: the daemon only keeps the list, every person's account on
# this Mac and none of the former members', and runs again when Remote Management is switched on
# or the script changes.
def remote_management(host):
    people = [USER] + [n for n, m in MEMBERS.items() if host.name in m["hosts"]]
    former = sorted([n for n, hosts in FORMER.items() if host.name in hosts])
    return [
        file(SCRIPT, src = "modules/darwin/ard-access", perms = "0755"),
        service(
            "ard-access",
            exec = " ".join([SCRIPT] + people + ["--"] + former),
            launchd = {
                "WatchPaths": [SCRIPT, "/Library/Application Support/Apple/Remote Desktop/RemoteManagement.launchd"],
                "StandardOutPath": "/var/log/fspec-ard-access.log",
                "StandardErrorPath": "/var/log/fspec-ard-access.log",
            },
        ),
    ]
