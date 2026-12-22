load("//lib/launchd.star", "path_of", "poll")
load("//lib/paths.star", "STORE", "brew_of", "home_of")

# Skills, host roles and the shared memory view, from the agent-config registry, pulled every
# hour. A checkout that has fallen behind leaves a host with an old list of hosts and roles, and
# without one meshtop does not know which ssh alias reaches a dual-boot host in each OS.
DIR = "$HOME/Developer/ecosystem/agent-config"
RUN = "test -d %s/.git || git clone -q https://github.com/FormalSnake/agent-config %s; exec %s/meshtop skills update" % (DIR, DIR, STORE)

def agent_config(host):
    # meshtop skips a skills directory that does not exist.
    keep = file("~/.claude/skills/.keep", mode = "seed", content = "")
    if host.platform.is_darwin:
        home = home_of(host)
        return [keep, poll("agent-config", "/bin/sh -c '%s'" % RUN, 3600, env = {"PATH": path_of(home, brew_of(host))}, home = home)]
    return [keep, timer(
        "agent-config",
        exec = "/usr/bin/sh -c 'export PATH=%s:/usr/bin:/bin; %s'" % (STORE, RUN),
        schedule = "17 * * * *",
        user = True,
    )]
