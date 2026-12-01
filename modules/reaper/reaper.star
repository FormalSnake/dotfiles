load("//lib/launchd.star", "home_of", "poll")
load("//lib/paths.star", "STORE")

def reaper(host):
    """The macbook's memory guard (Linux hosts have systemd-oomd) and the agent reaper."""
    if not host.platform.is_darwin:
        return []
    home = home_of(host)
    return [
        file("~/.local/bin/reaper.sh", src = "modules/reaper/reaper", perms = "0755"),
        poll("reaper", "/bin/bash " + home + "/.local/bin/reaper.sh", 60, home = home),
        # What finished agent sessions left running or checked out. It acts only on things whose
        # session is over; what it cannot read it reports and keeps. One per person, inside their
        # own session: macOS refuses a root job's Apple events, so only this can close a tab.
        poll("agent-reaper", STORE + "/meshtop reap --apply", 900, home = home),
    ]
