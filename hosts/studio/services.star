load("//lib/launchd.star", "HOME", "logs", "path_of")
load("//lib/paths.star", "BREW_PREFIX", "STORE")
load("//modules/t3code/t3code.star", "POKE_ME")

BREW = BREW_PREFIX["studio"]
PATH = path_of(HOME, BREW)

T3_TUNNEL_ID = "eb661e38-6dcf-4ef6-8f86-fb843f464201"
T3_TUNNEL = """tunnel: %s
credentials-file: /var/run/fspec/secrets/cloudflared-t3
ingress:
  - hostname: t3.formalsnake.dev
    service: http://127.0.0.1:13775
  - hostname: mesh.formalsnake.dev
    service: http://127.0.0.1:7314
  - service: http_status:404
""" % T3_TUNNEL_ID

# Kyan's own tailscaled, in userspace mode: no utun, routes or DNS change for the other accounts.
# Outbound to the tailnet goes through its SOCKS5 proxy (the 100.* Match in home/.ssh/config).
TAILSCALE = HOME + "/.local/share/tailscale"
TAILSCALED = "%s/bin/tailscaled --tun=userspace-networking --statedir=%s --socket=%s/tailscaled.sock --port=0 --socks5-server=127.0.0.1:1055" % (BREW, TAILSCALE, TAILSCALE)

# KangaPlanner's test Postgres (scripts/with-test-db.sh), the server its .env names:
# postgres://kanga:kanga@localhost:5442. Loopback only, and durability is off: it holds nothing
# but test databases, which are rebuilt on every run. postgresql@17 is keg-only, so its commands
# are linked by hand.
PG = BREW + "/opt/postgresql@17/bin"
PG_DATA = HOME + "/.local/share/kanga-test-postgres"
PG_RUN = """#!/bin/sh
set -e
# Under launchd there is no locale, and the postmaster then refuses to start on macOS.
export LC_ALL=en_US.UTF-8
if [ ! -s "%s/PG_VERSION" ]; then
  pw=$(mktemp)
  printf 'kanga\\n' > "$pw"
  %s/initdb -D "%s" -U kanga --pwfile="$pw" --auth-host=scram-sha-256 --auth-local=trust -E UTF8 --locale=en_US.UTF-8
  rm -f "$pw"
  echo "CREATE DATABASE kangaplanner;" | %s/postgres --single -D "%s" postgres
fi
exec %s/postgres -D "%s" -p 5442 -c listen_addresses=localhost -c max_connections=200 -c fsync=off -c synchronous_commit=off -c full_page_writes=off
""" % (PG_DATA, PG, PG_DATA, PG, PG_DATA, PG, PG_DATA)

def _agent(name, exec, throttle):
    return service(name, exec = exec, user = True, restart = "always", env = {"PATH": PATH}, launchd = logs(name, {"ThrottleInterval": throttle}))

SERVICES = [
    pkg("postgresql@17", source = brew()),
] + [
    file("~/.local/bin/" + b, mode = "link", target = PG + "/" + b)
    for b in ["psql", "pg_dump", "pg_restore", "pg_isready"]
] + [
    file("~/.local/bin/kanga-test-postgres", content = PG_RUN, perms = "0755"),
    _agent("kanga-test-postgres", HOME + "/.local/bin/kanga-test-postgres", 10),
    pkg("cloudflared", source = brew()),
    pkg("tailscale", source = brew()),
    _agent("tailscaled", TAILSCALED, 10),
    file("~/.local/bin/tailscale", content = '#!/bin/sh\nexec %s/bin/tailscale --socket=%s/tailscaled.sock "$@"\n' % (BREW, TAILSCALE), perms = "0755"),
    # CanaryCode links to plain http only on loopback or a tailnet, and this server has no route to
    # the skaibox's: the tailnet is behind the SOCKS5 proxy and launchd agents get no LAN access.
    # The skaibox's server (3775) is linked here as http://127.0.0.1:13775, and t3.formalsnake.dev
    # reaches it through the same forward.
    _agent("skaibox-t3", "/usr/bin/ssh -NT -o BatchMode=yes -o IdentityAgent=none -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -L 127.0.0.1:13775:127.0.0.1:3775 skaibox", 30),
    _agent("meshtop-web", STORE + "/meshtop serve --listen 127.0.0.1:7314 --allow-host mesh.formalsnake.dev", 30),
    # t3.formalsnake.dev, so Poke can reach the MCP server of the skaibox, where threads run.
    # Cloudflare Access apps (made by hand, CanaryCoders account) let /mcp, /oauth/mcp and
    # /.well-known through, since T3's OAuth guards them, and put an email login in front of the
    # rest. Approving a client needs the web app on this origin: /connect-agent, after pairing
    # with `t3 pair` on the skaibox.
    # mesh.formalsnake.dev rides the same tunnel. meshtop drops its token for an --allow-host name,
    # so its Access app (email login on the whole host) has to exist before the DNS route does.
    file("~/.cloudflared/t3.yml", content = T3_TUNNEL),
    _agent("cloudflared-t3", BREW + "/bin/cloudflared tunnel --no-autoupdate --config " + HOME + "/.cloudflared/t3.yml run", 10),
    POKE_ME,
]
