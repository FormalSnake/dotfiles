load("//lib/paths.star", "STORE", "USER")

# A Mac's launchd shorthands, the counterpart of units.star.

HOME = "/Users/" + USER
BIN = HOME + "/.local/bin"
BREW = "/opt/homebrew/bin"
LOGS = HOME + "/Library/Logs"
PATH = ":".join([BIN, STORE, BREW, "/opt/homebrew/opt/node@24/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"])

def home_of(host):
    """The home of the account a module is applied for: the user whose modules these are, else Kyan."""
    user = getattr(host, "user", None)
    return HOME if user == None else user.home

def path_of(home, brew = "/opt/homebrew"):
    return ":".join([home + "/.local/bin", STORE, brew + "/bin", brew + "/opt/node@24/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"])

def logs(name, extra = {}, home = HOME):
    log = home + "/Library/Logs/" + name + ".log"
    d = {"StandardOutPath": log, "StandardErrorPath": log}
    d.update(extra)
    return d

def agent(name, exec, env = None, log = None, home = HOME, **launchd):
    """A user agent kept alive, logging to ~/Library/Logs."""
    env = {"PATH": path_of(home)} if env == None else env
    return service(name, exec = exec, user = True, restart = "always", env = env, launchd = logs(log or name, launchd, home))

def poll(name, exec, interval, env = None, home = HOME, **launchd):
    env = {"PATH": path_of(home)} if env == None else env
    return service(name, exec = exec, user = True, env = env, launchd = logs(name, dict({"StartInterval": interval}, **launchd), home))
