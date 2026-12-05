load("//secrets.star", "ENV", "FILES")

def secrets(dir, owner, identities):
    """Every secret in secrets.star decrypted into `dir`, and a fish conf.d file exporting ENV."""
    out = [
        secret(dir + "/" + n, src = "secrets/%s.age" % n, owner = owner, identities = identities)
        for n in list(ENV) + FILES
    ]
    exports = ["test -r %s/%s; and set -gx %s (cat %s/%s)" % (dir, n, var, dir, n) for n, var in ENV.items()]
    out.append(file("~/.config/fish/conf.d/fspec-secrets.fish", content = "\n".join(exports) + "\n"))
    return out
