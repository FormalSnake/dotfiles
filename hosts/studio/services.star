load("//lib/launchd.star", "HOME", "logs", "path_of")
load("//lib/paths.star", "BREW_PREFIX", "STORE")

BREW = BREW_PREFIX["studio"]
PATH = path_of(HOME, BREW)

T3_TUNNEL_ID = "eb661e38-6dcf-4ef6-8f86-fb843f464201"
T3_TUNNEL = """tunnel: %s
credentials-file: /var/run/fspec/secrets/cloudflared-t3
ingress:
  - hostname: t3.formalsnake.dev
    service: http://127.0.0.1:3773
  - hostname: mesh.formalsnake.dev
    service: http://127.0.0.1:7314
  - service: http_status:404
""" % T3_TUNNEL_ID

def _agent(name, exec, throttle):
    return service(name, exec = exec, user = True, restart = "always", env = {"PATH": PATH}, launchd = logs(name, {"ThrottleInterval": throttle}))

SERVICES = [
    pkg("cloudflared", source = brew()),
    _agent("meshtop-web", STORE + "/meshtop serve --listen 127.0.0.1:7314 --allow-host mesh.formalsnake.dev", 30),
    # t3.formalsnake.dev, so Poke can reach T3's MCP server. Cloudflare Access apps (made by hand,
    # CanaryCoders account) let /mcp, /oauth/mcp and /.well-known through, since T3's OAuth guards
    # them, and put an email login in front of the rest. Approving a client needs the web app on
    # this origin: /connect-agent, after pairing with `t3 pair`.
    # mesh.formalsnake.dev rides the same tunnel. meshtop drops its token for an --allow-host name,
    # so its Access app (email login on the whole host) has to exist before the DNS route does.
    file("~/.cloudflared/t3.yml", content = T3_TUNNEL),
    _agent("cloudflared-t3", BREW + "/bin/cloudflared tunnel --no-autoupdate --config " + HOME + "/.cloudflared/t3.yml run", 10),
]
