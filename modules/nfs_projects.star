load("//lib/paths.star", "USER")

# Repos that live on the g815, where the GPU and the game windows are, and that agents on the
# macbook edit in place. The g815 exports each over NFS to the macbook's Tailscale address
# (tailscale0 is a trusted firewalld zone); the macbook's automounter mounts it at the same
# ~/Developer path on first use. NFSv3: the macOS client speaks only 4.0, which Tumbleweed's
# nfsd leaves off. soft: when the g815 is off or in Windows, file calls fail after a few seconds
# instead of hanging.

PROJECTS = ["no-claims"]
NFS_SERVER = {"opensuse-tumbleweed": ("nfs-kernel-server", zypper()), "cachyos": ("nfs-utils", pacman())}
G815 = "100.114.32.78"
MACBOOK = "100.75.60.102"

# macOS's own /etc/auto_master, plus the direct map. Direct-map paths must name the Data volume.
AUTO_MASTER = """#
# Automounter master map
#
+auto_master		# Use directory service
#/net			-hosts		-nobrowse,hidefromfinder,nosuid
/home			auto_home	-nobrowse,hidefromfinder
/Network/Servers	-fstab
/-			-static
/-			auto_projects	-nobrowse,hidefromfinder
"""

def nfs_projects(host):
    if host.name == "g815":
        # All writes land as the user, whatever uid the macbook sends.
        opts = "rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=100"
        server, source = NFS_SERVER[host.distro]
        return [
            pkg(server, source = source, services = [service("nfs-server")]),
            file("/etc/exports.d/projects.exports", content = "".join([
                "/home/%s/Developer/%s %s(%s)\n" % (USER, p, MACBOOK, opts)
                for p in PROJECTS
            ])),
        ]
    if host.name == "macbook":
        return [
            file("/etc/auto_master", content = AUTO_MASTER),
            file("/etc/auto_projects", content = "".join([
                "/System/Volumes/Data/Users/%s/Developer/%s -fstype=nfs,vers=3,tcp,resvport,soft,intr,timeo=20,retrans=2,noatime,locallocks %s:/home/%s/Developer/%s\n" % (USER, p, G815, USER, p)
                for p in PROJECTS
            ])),
            # Files on the mount are owned by the g815's uid, which git refuses without this.
            file("~/.config/git/nfs-projects", content = "".join([
                "[safe]\n"] + ["\tdirectory = /Users/%s/Developer/%s\n" % (USER, p) for p in PROJECTS])),
            service("automount-reload", exec = "/usr/sbin/automount -c", launchd = {
                "KeepAlive": False,
                "WatchPaths": ["/etc/auto_master", "/etc/auto_projects"],
            }),
        ]
    return []
