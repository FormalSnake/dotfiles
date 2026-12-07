load("//lib/paths.star", "home_of")
load("//modules/home/claude_settings.star", "SETTINGS")

# What the second profile, ~/.claude-pulse, shares with the first; it signs in separately.
ROLES = {
    "g815": "a dev client and, while it runs Linux, the fast builder, Linux tester and GPU host. It runs a T3 Code server too, but the dev server where agents, simulators and day-to-day dev work run is the studio",
    "mbp14": "the laptop the user sits at, which the user calls the macbook: a dev client. Its screen is the user's. Agent runs, simulators and builds belong on the studio, or on the g815 for a fast build while it is up",
    "studio": "the shared dev server: agents, simulators, builds and all other dev work run here. It is Kai's Mac: leave /Users/kdesutter, /opt/homebrew and /usr/local/bin working as they are, and install only through the spec (its Homebrew is /opt/fspec-brew)",
}

PULSE = ["CLAUDE.md", "AGENTS.md", "settings.json", "agents", "commands", "hooks", "rules", "skills", "plugins"]

def claude(host):
    shell = "/bin/zsh" if host.platform.is_darwin else "/usr/bin/bash"
    return [
        file("~/.claude/settings.json", content = dict(SETTINGS, env = {"SHELL": shell}), format = "json"),
        file("~/.claude/rules/host.md", content = _host_rule(host)),
        file("~/.pi/agent/CLAUDE.md", mode = "link", target = "~/.claude/CLAUDE.md"),
        # Seeded with only the trust flag, since patch keys split on dots and the path has one.
        file(
            "~/.claude-pulse/.claude.json",
            mode = "seed",
            perms = "0600",
            content = '{"mcpServers": {}, "projects": {"%s/.config/formalspec": {"hasTrustDialogAccepted": true}}}\n' % home_of(host),
        ),
    ] + [file("~/.claude-pulse/" + p, mode = "link", target = "~/.claude/" + p) for p in PULSE]

def _host_rule(host):
    role = ROLES.get(host.name)
    if role:
        return "YOU ARE ON THIS HOST: %s, %s.\n" % (host.name, role)
    return "YOU ARE ON THIS HOST: %s\n" % host.name
