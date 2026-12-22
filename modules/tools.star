load("//lib/paths.star", "BREW_PREFIX", "STORE", "brew_of")
load("//modules/linux/store.star", "sh", "usr_bin")

# The tools every host has, each declared once. Where the platforms get one differently, on(linux,
# darwin) picks: Homebrew on a Mac, the distro, flatpak and pinned releases on Linux.

# From the system package manager. A dict names a package that differs.
CLI = [
    "fish", "tmux", "mosh", "bat", "btop", "lsd", "fd", "fzf", "ripgrep", "zoxide", "yazi", "fastfetch",
    "direnv", "just", "jq", "wget", "chafa", "git", "git-lfs", "gh", "lazygit", "neovim", "bun",
    "ghostscript", "gopls",
    # A Mac's comes with the Tailscale app (hosts/mbp14/host.star).
    {"linux": "tailscale", "darwin": []},
    # The store pulls CI builds with it.
    "oras",
    {"linux": "ImageMagick", "darwin": "imagemagick"},
    {"linux": "lua54", "darwin": "lua"},
    {"linux": ["nodejs24", "npm24"], "darwin": "node@24"},
]

def cli(platform):
    out = []
    for n in CLI:
        n = n[platform] if type(n) == "dict" else n
        out += n if type(n) == "list" else [n]
    return out

NORDVPN = "/opt/fspec/current/pkgs/nordvpn"

# The .deb's units, not links into the store: the first apply enables them before current/ points
# at the generation that holds the package. The daemon needs its libraries in /usr/lib/nordvpn
# and carries no rpath to them.
NORDVPN_UNITS = {
    "nordvpnd-killswitch.service": """[Unit]
Description=Nordvpn Daemon launched in killswitch mode
Before=network-pre.target nordvpnd.service

[Service]
Type=oneshot
RemainAfterExit=yes
Environment=LD_LIBRARY_PATH=/usr/lib/nordvpn
ExecStart=/usr/sbin/nordvpnd --killswitch-mode
""",
    "nordvpnd.service": """[Unit]
Description=NordVPN Daemon
Requires=nordvpnd.socket
Wants=nordvpnd-killswitch.service network-online.target
After=nordvpnd-killswitch.service network-online.target

[Service]
Environment=LD_LIBRARY_PATH=/usr/lib/nordvpn
ExecStart=/usr/sbin/nordvpnd
NonBlocking=true
KillMode=process
Restart=always
RestartSec=5
RestartKillSignal=SIGUSR1
RuntimeDirectory=nordvpn
RuntimeDirectoryMode=0750
Group=nordvpn
RuntimeDirectoryPreserve=yes

[Install]
WantedBy=default.target
""",
    "nordvpnd.socket": """[Unit]
Description=NordVPN Daemon Socket
BindsTo=nordvpnd.service

[Socket]
ListenStream=/run/nordvpn/nordvpnd.sock
SocketGroup=nordvpn
SocketMode=0660
DirectoryMode=0750
RemoveOnStop=true

[Install]
WantedBy=sockets.target
""",
}

# What Tumbleweed installs from the vendors' repos. On Arch and CachyOS only the AUR packages them,
# so they come from the vendors' own builds, linked where the units and the callers look for them.
def arch_vendor(host):
    arm = host.platform.arch == "aarch64"
    deb = "arm64" if arm else "amd64"
    return {
        "1password": [
            pkg(
                "1password",
                source = url("https://downloads.1password.com/linux/tar/stable/%s/1password-8.12.48.%s.tar.gz" % (("aarch64", "arm64") if arm else ("x86_64", "x64"))),
                build = sh('cp -a "$FSPEC_SRC"/*/. "$FSPEC_OUT/" && sed -i "s|^Exec=/opt/1Password/1password|Exec=/usr/bin/1password|" "$FSPEC_OUT/resources/com.onepassword.OnePassword.desktop"'),
                bins = ["1password"],
                share = dict([("applications/com.onepassword.OnePassword.desktop", "resources/com.onepassword.OnePassword.desktop")] + [
                    ("icons/hicolor/%s/apps/1password.png" % s, "resources/icons/hicolor/%s/apps/1password.png" % s)
                    for s in ["32x32", "64x64", "256x256", "512x512"]
                ]),
            ),
            usr_bin("1password"),
        ],
        "1password-cli": [
            pkg("1password-cli", source = url("https://cache.agilebits.com/dist/1P/op2/pkg/v2.42.0/op_linux_%s_v2.42.0.zip" % deb), bins = ["op"]),
        ],
        # The .deb's daemon, units and data name /usr/sbin, /usr/lib/nordvpn and /var/lib/nordvpn.
        "nordvpn": [
            pkg(
                "nordvpn",
                source = url("https://repo.nordvpn.com/deb/nordvpn/debian/pool/main/n/nordvpn/nordvpn_6.1.1_amd64.deb"),
                build = sh('cd "$FSPEC_SRC" && bsdtar -xf ./*.deb "data.tar.*" && bsdtar -xf data.tar.* -C "$FSPEC_OUT" && mkdir -p "$FSPEC_OUT/bin" && ln -s ../usr/bin/nordvpn "$FSPEC_OUT/bin/nordvpn"'),
                services = [service("nordvpnd.socket"), service("nordvpnd"), service("nordvpnd-killswitch")],
            ),
            usr_bin("nordvpn"),
            file("/usr/bin/nordvpnd", mode = "link", target = NORDVPN + "/usr/sbin/nordvpnd"),
            file("/usr/lib/nordvpn", mode = "link", target = NORDVPN + "/usr/lib/nordvpn"),
            file("/etc/sysusers.d/nordvpn.conf", content = "g nordvpn -\n"),
            file("/etc/tmpfiles.d/nordvpn.conf", content = "\n".join([
                "d /run/nordvpn 0770 root nordvpn",
                "d /var/lib/nordvpn 0750 root nordvpn",
                "C /var/lib/nordvpn/data - - - - " + NORDVPN + "/var/lib/nordvpn/data",
                "",
            ])),
        ] + [
            file("/etc/systemd/system/" + u, content = text)
            for u, text in NORDVPN_UNITS.items()
        ],
        "oras": [pkg("oras", version = "1.4.0", source = github("oras-project/oras", asset = "oras_*_linux_%s.tar.gz" % deb))],
    }

def agent_clis(host):
    """The agent CLIs, the same pins on every host that runs agents."""
    arm_linux = host.platform.is_linux and host.platform.arch == "aarch64"

    def on(linux, darwin):
        return darwin if host.platform.is_darwin else linux

    claude = on("linux-arm64" if arm_linux else "linux-x64", "darwin-arm64")

    # Its server is not released for ARM Linux, where the desktop app is a client only.
    server = [] if arm_linux else [
        # CanaryCode, our fork of T3 Code. The server tarball and its binary are still named t3.
        pkg("t3", version = "0.1.1542", source = github("CanaryCoders/CanaryCode-internal", asset = on("t3-*-linux-x64.tar.gz", "t3-*-darwin-arm64.tar.gz"))),
    ]
    return server + [
        # A coding agent for the open-weight models behind CanaryLLM (CANARYLLM_API_KEY). Its command
        # is canarycode-cli: `canarycode` is the launcher the CanaryCode desktop app installs. Its
        # data kept the old name.
        pkg(
            "canarycode-cli",
            version = "0.8.0",
            source = github("CanaryCoders/CanaryCodeCli", asset = on("canarycode-cli-linux-x64.tar.gz", "canarycode-cli-darwin-arm64.tar.gz")),
            data = ["~/.config/canarycode", "~/.local/share/canarycode", "~/.local/state/canarycode", "~/.cache/canarycode"],
        ),
        # The platform tarball holds the real binary; the main package's bin is a postinstall stub.
        pkg(
            "claude",
            source = url("https://registry.npmjs.org/@anthropic-ai/claude-code-%s/-/claude-code-%s-2.1.337.tgz" % (claude, claude)),
            mode = "pinned",
        ),
        # CanaryCode's Codex provider refuses a codex older than 0.159.0.
        pkg("codex", version = "v0.177.4", source = aqua("openai/codex")),
    ]

def tools(host):
    mac = host.platform.is_darwin
    vendor = arch_vendor(host) if host.distro in ["arch", "cachyos"] else None

    def on(linux, darwin):
        return darwin if mac else linux

    def brew_or(name, linux, cask = False):
        return pkg(name, source = brew(cask = cask)) if mac else linux

    # The Studio is reached over ssh with the agent forwarded, and its /Applications is shared.
    apps = ([] if host.name == "studio" else [
        # The CLI's %post runs groupadd, so it installs after shadow.
        brew_or("1password", vendor["1password"] if vendor else pkg("1password", source = zypper(repo = "1password")), cask = True),
    ]) + [
        brew_or("1password-cli", vendor["1password-cli"] if vendor else pkg("1password-cli", source = zypper(repo = "1password")), cask = True),
        # Computer use for agents, through each OS's accessibility tree.
        pkg("agent-desktop", version = "1.1.0", source = npm("agent-desktop")),
        brew_or("uv", pkg("uv", version = "0.13.6", source = aqua("astral-sh/uv"))),
        brew_or("lazydocker", pkg("lazydocker", version = "0.25.2", source = aqua("jesseduffield/lazydocker"))),
    ] + ([
        # Streams and drives the iOS Simulator from the shell; it needs Xcode's simctl.
        pkg("serve-sim", version = "0.1.49", source = npm("serve-sim")),
    ] if mac else [])

    # The language servers and formatters nvim calls.
    nvim = [
        brew_or("lua-language-server", pkg("lua-language-server", version = "3.19.2", source = aqua("LuaLS/lua-language-server"))),
        brew_or("tree-sitter-cli", pkg("tree-sitter", version = "0.27.1", source = aqua("tree-sitter/tree-sitter"))),
        brew_or("taplo", pkg("taplo", version = "0.10.0", source = aqua("tamasfe/taplo"))),
        brew_or("rust-analyzer", pkg("rust-analyzer", version = "2026-09-28", source = aqua("rust-lang/rust-analyzer"))),
        brew_or("marksman", pkg("marksman", version = "2026-02-08", source = aqua("artempyanykh/marksman"))),
        brew_or("nixfmt", pkg("nixfmt", version = "1.5.0", source = github("NixOS/nixfmt", asset = "nixfmt"))),
        brew_or("vtsls", pkg("vtsls", version = "0.3.0", source = npm("@vtsls/language-server"))),
        brew_or("tailwindcss-language-server", pkg("tailwindcss-language-server", version = "0.16.0", source = npm("@tailwindcss/language-server"))),
        brew_or("yaml-language-server", pkg("yaml-language-server", version = "1.24.0", source = npm("yaml-language-server"))),
        brew_or("dockerfile-language-server", pkg("docker-langserver", version = "0.15.0", source = npm("dockerfile-language-server-nodejs"))),
        brew_or("vscode-langservers-extracted", pkg("vscode-langservers-extracted", version = "4.10.0", source = npm("vscode-langservers-extracted"))),
        # astro-ls's SDK fallback; 7.x dropped tsserverlibrary.js.
        pkg("typescript", version = "5.9.3", source = npm("typescript")),
        pkg("astro-ls", version = "2.16.10", source = npm("@astrojs/language-server")),
        pkg("docker-compose-langserver", version = "0.2.0", source = npm("@microsoft/compose-language-service")),
    ]

    store = agent_clis(host) + [
        pkg("fut", version = "0.24", source = on(github("mikker/fut"), github("mikker/fut", asset = "fut-macos-arm64.tar.gz"))),
        pkg("fast", source = git("https://github.com/maaslalani/fast", rev = "26d8fc9c189ba748c68f8930af11dee5c2467f7e", **on({}, {"deps": ["go"]}))),
        pkg("fetch", source = git("https://github.com/areofyl/fetch", rev = "7b19d22c2d8e4b7b2295cc625c9fdf87adcabbcd")),
        pkg(
            "clipssh",
            source = git("https://github.com/samuellawrentz/clipssh", rev = "c7f4e8ddcf102302c6375ba51534c7505ddc2616"),
            build = ["sh", "-c", on(
                "install -Dm755 $FSPEC_SRC/clipssh $FSPEC_OUT/bin/clipssh",
                "mkdir -p $FSPEC_OUT/bin && install -m755 $FSPEC_SRC/clipssh $FSPEC_OUT/bin/clipssh",
            )],
            bins = ["clipssh"],
        ),
        # Its releases ship Linux binaries only, so a Mac builds it.
        on(
            pkg("tmux-agent-sidebar", version = "0.13.0", source = github("hiroppy/tmux-agent-sidebar", asset = "tmux-agent-sidebar-linux-*")),
            pkg("tmux-agent-sidebar", source = git("https://github.com/hiroppy/tmux-agent-sidebar", rev = "2cff1cb955363394f8dd9c52d040d027536cfbd8")),
        ),
    ]

    # The pnpm a repo pins in packageManager. Tools that run the first pnpm on PATH (vite-plus's vp)
    # would otherwise find the studio's /usr/local/bin/pnpm, which is its owner's and predates catalogs.
    node = brew_of(host) + "/opt/node@24/bin" if mac else "/usr/bin"
    store.append(file("~/.local/bin/pnpm", content = '#!/bin/sh\nexec %s/node %s/corepack pnpm "$@"\n' % (node, node), perms = "0755"))

    # A Mac runs the Tailscale app instead.
    linux_only = [] if mac else [
        service("tailscaled"),
    ] + ([] if host.platform.arch == "aarch64" else [
        # The one ARM Linux host is the laptop, which has no NordVPN on macOS either. Parsec is x86 only.
        vendor["nordvpn"] if vendor else pkg(
            "nordvpn",
            source = zypper(repo = "nordvpn"),
            services = [service("nordvpnd.socket"), service("nordvpnd"), service("nordvpnd-killswitch")],
        ),
        pkg("parsec", source = flatpak("com.parsecgaming.parsec")),
    ]) + (vendor["oras"] if vendor else [])

    # Outside /opt/homebrew a formula whose bottle cannot be relocated compiles, and bun's build
    # is llvm and rust: its own release there.
    upstream = ["bun"] if host.name in BREW_PREFIX else []
    if upstream:
        store.append(pkg("bun", version = "bun-v1.4.5", source = github("oven-sh/bun", asset = "bun-darwin-aarch64.zip"), bins = ["bun"]))
        # The release holds bun alone; bunx is the same binary under another name.
        store.append(file("~/.local/bin/bunx", mode = "link", target = STORE + "/bun"))
    system = [pkg(n, source = brew()) for n in cli("darwin") if n not in upstream] if mac else []
    return system + apps + linux_only + nvim + store
