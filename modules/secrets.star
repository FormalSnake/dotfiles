load("//secrets.star", "ENV", "FILES")

# Hosts a secret is limited to unless a host names it in `only`; the rest go everywhere.
ONLY = {"cloudflared-members": ["skaibox"], "cloudflared-t3": ["studio"], "poke-api-key": ["studio"], "bluebubbles": ["studio", "skaibox"], "petrel": ["skaibox"]}

def secrets(dir, owner, identities, host = None, only = None):
    """Every secret in secrets.star that `host` gets decrypted into `dir` (or those in `only`), and
    a fish conf.d file exporting ENV."""
    names = [n for n in list(ENV) + FILES if (n in only if only else host in ONLY.get(n, [host]))]
    out = [
        secret(dir + "/" + n, src = "secrets/%s.age" % n, owner = owner, identities = identities)
        for n in names
    ]
    exports = ["test -r %s/%s; and set -gx %s (cat %s/%s)" % (dir, n, var, dir, n) for n, var in ENV.items() if n in names]
    out.append(file("~/.config/fish/conf.d/fspec-secrets.fish", content = "\n".join(exports) + "\n"))
    return out

def canarycode_key(dir, account, group, identities):
    """CanaryCode's CanaryLLM key for another account's server, and the sh (or fish) line that
    exports it from that account's login profile, where the server looks for it."""
    path = "%s/canarycode-canaryllm-%s" % (dir, account)
    var = ENV["canarycode-canaryllm"]
    return struct(
        secret = secret(path, src = "secrets/canarycode-canaryllm.age", owner = account + ":" + group, identities = identities),
        export = '[ -r %s ] && export %s="$(cat %s)"\n' % (path, var, path),
        fish = "test -r %s; and set -gx %s (cat %s)\n" % (path, var, path),
    )
