load("//lib/paths.star", "home_of")
load("//modules/home/claude_settings.star", "SETTINGS")

# What the second profile, ~/.claude-pulse, shares with the first; it signs in separately.
ROLES = {
    "g815": "a dev client and, while it runs Linux, the fast builder, Linux tester and GPU host. It runs a T3 Code server too, but the dev server where agents and day-to-day dev work run is the skaibox, and simulators and macOS app work are on the studio",
    "mbp14": "the laptop the user sits at, which the user calls the macbook, booted into macOS (it also boots Aurora Silicon Linux, as mbp14-linux): a dev client. Its screen is the user's. Agent runs and Linux-only builds belong on the skaibox, or on the g815 while it is up; simulators, macOS app work and other builds belong on the studio",
    "mbp14-linux": "the same laptop as mbp14 booted into Aurora Silicon (Arch Linux ARM, GNOME): a dev client. Its screen is the user's. Agent runs and Linux-only builds belong on the skaibox; simulators, macOS app work and other builds belong on the studio. Kernel, bootloader, Mesa, GNOME and audio come from Aurora's repo: update with a full pacman -Syu only, never replace an -aurora package, and leave ~/.config/pipewire and ~/.config/wireplumber alone (they hold the generated speaker protection)",
    "studio": "the shared Mac Studio, for macOS desktop apps and iOS simulators only: everything else runs on the skaibox. It is Kai's Mac: leave /Users/kdesutter, /opt/homebrew and /usr/local/bin working as they are, and install only through the spec (its Homebrew is /opt/fspec-brew)",
    "skaibox": "the shared Ubuntu dev server: agents, builds and all dev work that needs no Mac run here, each person in an account of their own. It was Kai's server first and still runs his agents, containers and Caddy: leave /home/kdesutter, his root Docker daemon, Caddy and apt as they are (`docker` here reaches your own rootless daemon), and install only through the spec, into /opt/fspec and never with apt. sudo is passwordless for fspec only",
}

# The owner's agents alone: members have neither the role in their registry nor the host-ops skill.
PORTABLE_BUILDS = "One exception for builds: a build, typecheck or test suite that does not need Linux goes to the host `meshtop hosts pick portable-build` names, the studio unless the g815 is up in Linux, so it does not take cores from the others on the skaibox. The steps are in the host-ops skill."

PULSE = ["CLAUDE.md", "settings.json", "hooks", "rules", "skills", "plugins"]

def claude(host):
    shell = "/bin/zsh" if host.platform.is_darwin else "/usr/bin/bash"
    return [
        file("~/.claude/settings.json", content = dict(SETTINGS, env = {"SHELL": shell}), format = "json"),
        file("~/.claude/rules/host.md", content = _host_rule(host)),
        file("~/.codex/AGENTS.md", mode = "seed", src = "home/.claude/rules/language.md"),
        file("~/.pi/agent/AGENTS.md", mode = "link", target = "~/.claude/rules/language.md"),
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
        rule = "YOU ARE ON THIS HOST: %s, %s.\n" % (host.name, role)
        return rule + "\n" + PORTABLE_BUILDS + "\n" if host.name in ["skaibox", "studio"] else rule
    return "YOU ARE ON THIS HOST: %s\n" % host.name
