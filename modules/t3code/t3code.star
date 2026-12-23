load("//lib/launchd.star", "logs", "path_of")
load("//lib/paths.star", "BIN", "STORE", "brew_of", "home_of")
load("//modules/tailscale.star", "serve")

# The desktop app always starts its own backend and refuses a data directory a server owns, so on
# Linux its launcher gives it ~/.t3-desktop. A Mac starts it from the Dock with no environment, so
# there it keeps ~/.t3, which is free on a Mac that runs no server. It reaches every server over
# ssh. saved-environments.json is read once, while there is no connection-catalog.json, to migrate
# into that encrypted catalog, and the app never writes it: a desktop picks up a changed list once
# its catalog is moved aside. Ids are each server's ~/.t3/userdata/environment-id.
SERVERS = {
    "g815": {"alias": "g815", "id": "d0c1975c-343f-40d3-8370-2689724f8040"},
    # Threads run on the skaibox. The studio's server is there for the skaibox to link to, for the
    # simulators, the browser and macOS builds: no desktop lists it as an environment and it has
    # no tailnet port, so it answers on loopback only.
    "studio": {"alias": "studio", "id": "76f395b8-7420-45e8-928e-c43b0dae0de0", "environment": False, "serve": False},
    # 3773 there is kdesutter's own server. Its tailscale is Kyan's userspace one, reached through
    # the wrapper in ~/.local/bin. Nobody sits at it, so no desktop app. It answers on the office
    # LAN so the iPhone app can pair.
    "skaibox": {"alias": "skaibox", "id": "e43c2bc5-8735-4fe3-b3d4-4e88b2844d33", "port": 3775, "tailscale": BIN + "/tailscale", "headless": True, "lan": True},
}

def _port(s):
    return s.get("port", 3773)

# The backend a Mac desktop that runs no server starts for itself. Its id is seeded so it stays
# the same across reinstalls. A client only: no other desktop lists it as an environment.
DESKTOP_BACKENDS = {
    "macbook": {"alias": "mbp14", "host": "mbp14", "id": "1347e1d0-70e8-4b39-8a6a-e7b0f7b14494"},
}

# A Mac's server drives its iOS simulators and devices.
DEVICES = {"enableDeviceSupport": True, "deviceOnboardingCompleted": True, "enableAgentDeviceAccess": True}

# New threads (Poke's, the composer's) go to whichever Claude account has usage left.
# t3-pick-claude owns defaultModelSelection and fallbackModelSelection on the server it runs on.
def pick_claude(host):
    home = home_of(host)
    return [
        file("~/.local/bin/t3-pick-claude.ts", src = "modules/t3code/t3-pick-claude.ts", perms = "0755"),
        timer("t3-pick-claude", exec = "%s/bun %s/.local/bin/t3-pick-claude.ts" % (STORE, home), schedule = "*/10 * * * *", user = True, env = {"PATH": STORE + ":/usr/bin:/bin"}),
    ]

# Threads text the user through Poke when background work lands. Needs the poke-api-key secret.
POKE_ME = file("~/.local/bin/poke-me", src = "modules/t3code/poke-me", perms = "0755")

# The studio as the skaibox server's device host: its simulators and its browser, over ssh.
STUDIO_DEVICES = {"deviceHosts": [{"kind": "ssh", "id": "6fe696fa-4eba-43e1-bda5-8c54bfa5166c", "label": "skaistudio", "target": "studio"}]}

# Messages' MCP server for the skaibox's agents (modules/my_apps.star's messages_mcp).
MESSAGES_MCP = {"mcpServers.messages": {"enabled": True, "transport": {"type": "stdio", "command": BIN + "/messages-mcp-run", "args": [], "env": []}}}

def mac_server(host, home, port, shell, lan = False):
    """A T3 Code server in one account's session. Each account on a shared Mac has its own port."""
    return [
        file("~/Developer/.keep", mode = "seed", content = ""),
        service(
            "t3code",
            exec = "%s/t3 serve %s --port %d %s/Developer" % (STORE, "--lan" if lan else "--host 127.0.0.1", port, home),
            user = True,
            restart = "always",
            env = {"PATH": path_of(home, brew_of(host)), "SHELL": shell},
            launchd = logs("t3code", {"WorkingDirectory": home, "ProcessType": "Interactive"}, home),
        ),
    ]

# Where a desktop app starts new threads: the app spreads them over its environments by these
# weights, and one weight sends them all to that server.
# A desktop only sends threads to a server in its catalog, and a new server is added there by
# hand (Settings, SSH environment). With an id the catalog lacks, threads land on the desktop's
# own backend.
DEFAULT = "skaibox"

# The second Claude account as its own provider, so the model picker switches logins.
def pulse_provider(home):
    return {"driver": "claudeAgent", "displayName": "Claude Pulse", "enabled": True, "usageAccess": "allowed", "config": {"homePath": home + "/.claude-pulse"}}

def _environment(name, s):
    return {
        "environmentId": s["id"],
        "label": name,
        "httpBaseUrl": "http://127.0.0.1:%d" % _port(s),
        "wsBaseUrl": "ws://127.0.0.1:%d" % _port(s),
        "createdAt": "2026-10-25T00:00:00.000Z",
        "lastConnectedAt": None,
        "desktopSsh": {"alias": s["alias"], "hostname": s["alias"], "username": None, "port": None},
    }

# Every server prints its thread state for the Linux hosts' Stream Deck and FormalShell
# badges, which poll it over ssh.
def agents(host):
    if host not in SERVERS:
        return []
    return [file("~/.local/bin/t3-agents", src = "modules/t3code/t3-agents", perms = "0755")]

def t3code(host):
    """The desktop app on every host someone sits at, and the server on each host in SERVERS."""
    mac = host.platform.is_darwin
    home = home_of(host)
    pulse = {"providerInstances.claude-pulse": pulse_provider(home)}
    out = []
    if mac and host.name not in SERVERS:
        # Installed once: the app updates itself from the fork's releases after that, and apply
        # only replaces the bundle when this version moves.
        out.append(pkg("canarycode-desktop", version = "0.1.1546", source = github("CanaryCoders/CanaryCode-internal", asset = "CanaryCode-*-arm64.dmg"), apps = ["CanaryCode (Beta).app"]))
    if not SERVERS.get(host.name, {}).get("headless") and (not mac or host.name not in SERVERS):
        if not mac:
            # The first copy of the desktop app. The launcher runs it from a copy in the home
            # directory, where the app can update itself.
            out += [
                pkg("t3code-desktop", version = "0.1.1546", source = github("CanaryCoders/CanaryCode-internal", asset = "CanaryCode-x86_64.AppImage")),
                file("~/.local/bin/t3code-desktop", src = "modules/t3code/t3code-desktop", perms = "0755"),
            ]
        # CanaryCode's releases are private. The desktop app updates itself, and installs t3 on the
        # hosts it reaches over SSH, from the tokened feed in this policy, which T3 Code reads from
        # a fixed system path as whoever runs it.
        out.append(secret(
            "/Library/Application Support/T3Code/policy.json" if mac else "/etc/t3code/policy.json",
            src = "secrets/canarycode-policy.age",
            owner = "root:wheel" if mac else "root:root",
            perms = "0644",
            identities = ["~/.config/age/keys.txt"] if mac else ["/etc/ssh/ssh_host_ed25519_key", "~/.config/age/keys.txt"],
        ))
        desktop = "~/.t3/userdata/" if mac else "~/.t3-desktop/userdata/"
        environments = {n: s for n, s in SERVERS.items() if s.get("environment", True)}
        backend = [b for b in DESKTOP_BACKENDS.values() if b["host"] == host.name]
        if backend:
            out.append(file(desktop + "environment-id", mode = "seed", content = backend[0]["id"]))
        out += [
            file(desktop + "settings.json", mode = "patch", owns = pulse),
            file(desktop + "client-settings.json", mode = "patch", owns = {
                "loadBalancingEnabled": True,
                "loadBalancingWeights": {SERVERS[DEFAULT]["id"]: 100},
            }),
            file(desktop + "saved-environments.json", perms = "0600", content = {
                "version": 1,
                "records": [_environment(name, s) for name, s in environments.items()],
            }),
        ]
    if host.name in SERVERS:
        server = SERVERS[host.name]
        exec = "%s/t3 serve %s --port %d %s/Developer" % (STORE, "--lan" if server.get("lan") else "--host 127.0.0.1", _port(server), home)
        out += [
            file("~/.t3/userdata/settings.json", mode = "patch", owns = dict(pulse, **DEVICES) if mac else dict(pulse, **(dict(DEVICES, **dict(STUDIO_DEVICES, **MESSAGES_MCP)) if host.name == DEFAULT else {}))),
            file("~/.t3/userdata/environment-id", mode = "seed", content = server["id"]),
        ] + (mac_server(host, home, _port(server), brew_of(host) + "/bin/fish") if mac else [
            file("~/Developer/.keep", mode = "seed", content = ""),
            service(
                "t3code",
                exec = exec,
                user = True,
                restart = "always",
                after = ["network"],
                description = "T3 Code server",
                env = {"PATH": BIN + ":" + STORE + ":" + home + "/.bun/bin:/usr/bin:/bin", "SHELL": "/usr/bin/fish"},
                systemd = {"RestartSec": 5, "WorkingDirectory": home, "unit": {"ConditionPathExists": STORE + "/t3"}},
            ),
        ] + (pick_claude(host) + [POKE_ME] if host.name == DEFAULT else [])) + ([serve("t3code-serve", 8773, "http://127.0.0.1:%d" % _port(server), **({"cli": server["tailscale"]} if "tailscale" in server else {}))] if server.get("serve", True) else [])
    return out + agents(host.name)
