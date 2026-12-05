load("//lib/paths.star", "brew_of")
load("//lib/tree.star", "tree")
load("//modules/home/apps.star", "FLATPAKS", "TOOLS")
load("//modules/home/claude.star", "claude")
load("//modules/home/discord.star", "DISCORD")
load("//modules/home/hidden_apps.star", "HIDDEN_APPS")
load("//modules/home/services.star", "SERVICES")
load("//modules/home/sunbird.star", "sunbird")
load("//modules/t3code/t3code.star", "t3code")

# Where macOS keeps what Linux keeps in ~/.config.
DARWIN_PATHS = {
    ".config/go/env": "Library/Application Support/go/env",
    ".config/lazydocker/config.yml": "Library/Application Support/jesseduffield/lazydocker/config.yml",
}

def home(linked = []):
    """Every host's home: home/, the platform's layer, then hosts/<name>/home/.

    `linked` names repo paths that link into the checkout instead, so an edit lands in the repo.
    """
    def module(host):
        linux = host.platform.is_linux
        roots = ["home/", "modules/linux/home/" if linux else "modules/darwin/home/", "hosts/%s/home/" % host.name]
        dests = {src: _dest(roots, src) for src in linked}
        files = tree(roots, dest = "~/", skip = dests.values(), rename = {} if linux else DARWIN_PATHS)
        files += [file("~/" + d, src = src, mode = "link") for src, d in dests.items()]
        files += claude(host) + t3code(host) + sunbird(host)
        if not linux:
            # gh by its full path: git runs a helper without the shell's PATH.
            gh = '\thelper = ""\n\thelper = "%s/bin/gh auth git-credential"\n' % brew_of(host)
            files.append(file("~/.config/git/gh", content = "".join(['[credential "https://%s"]\n%s' % (h, gh) for h in ["gist.github.com", "github.com"]])))
        if linux:
            files += SERVICES + HIDDEN_APPS + FLATPAKS + DISCORD + TOOLS
        return files
    return module

def _dest(roots, src):
    for root in roots:
        if src.startswith(root):
            return src.removeprefix(root)
    fail("linked path %s is in none of %s" % (src, roots))
