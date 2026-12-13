load("//lib/launchd.star", "BIN", "poll")

def serve(name, port, target, cli = "/usr/bin/tailscale"):
    """Reasserts a tailscale serve handler every 5 minutes, since a dev session's own `tailscale
    serve` replaces it."""
    def module(host):
        if host.platform.is_darwin:
            return poll(name, BIN + "/tailscale serve --bg --https=%d %s" % (port, target), 300, env = {})
        return timer(name, exec = "%s serve --bg --https=%d %s" % (cli, port, target), schedule = "*/5 * * * *", user = True)
    return module
