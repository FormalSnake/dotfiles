load("//lib/launchd.star", "BIN", "PATH", "poll")
load("//lib/paths.star", "STORE")

def reaper(host):
    """The macbook's memory guard (Linux hosts have systemd-oomd) and the agent reaper."""
    if not host.platform.is_darwin:
        return []
    return [
        file("~/.local/bin/reaper.sh", src = "modules/reaper/reaper", perms = "0755"),
        poll("reaper", "/bin/bash " + BIN + "/reaper.sh", 60),
        # What finished agent sessions left running or checked out. It acts only on things whose
        # session is over; what it cannot read it reports and keeps.
        poll("agent-reaper", STORE + "/meshtop reap --apply", 900),
    ]
