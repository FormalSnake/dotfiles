# Who each secret is encrypted to, agenix's secrets.nix. After changing a recipient run
# `fspec secret rekey`; `fspec secret edit <name>` creates or changes one.

kyan = "age1fg5dvcv49wmf6dz4zdan6yyvqfc6wangmlc0ff3rfwwuphy2fsfsk3hufv"

# The skaibox has no age key of Kyan's, so the secrets it needs are also encrypted to its host key.
skaibox = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPvwMl+zLj63192BBfbUKWL/lyzFkP+RiAitt/Pf5zKl"

# The laptop's Linux disk is not encrypted, so it holds no copy of the age key above: a rekey without
# this recipient is all it takes to shut it out.
mbp14_linux = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL2jii/dolqcQaaJuBXG4aUpBywP/dKC58zxm03Y/8ZY"

# Exported by fish under these names (modules/secrets.star writes the conf.d file).
ENV = {
    "openai": "OPENAI_API_KEY",
    "gemini": "GEMINI_API_KEY",
    "deepseek": "DEEPSEEK_API_KEY",
    "canaryllm": "CANARYLLM_API_KEY",
    # CanaryCode's own CanaryLLM key, limited at the gateway to the providers it may run. Only
    # CanaryCode reads it; everything else keeps CANARYLLM_API_KEY.
    "canarycode-canaryllm": "CANARYCODE_CANARYLLM_API_KEY",
    "nucleo-license": "NUCLEO_LICENSE_KEY",
    "npm-github-token": "NPM_GITHUB_TOKEN",
    "npm-registry-token": "NPM_REGISTRY_TOKEN",
    "wstunnel-path-prefix": "WSTUNNEL_PATH_PREFIX",
    "wstunnel-endpoint": "WSTUNNEL_ENDPOINT",
}

# Read from their files only. anthropic stays out of the shell: Claude Code prefers an
# ANTHROPIC_API_KEY over the claude.ai login and bills the API.
# canarycode-ios-signing is a base64 tar.gz of ~/.claude/secrets/canarycode-ios-signing.
FILES = ["anthropic", "lastfm-api-key", "cloudflared-t3", "poke-api-key", "router-admin", "login-password", "canarycode-ios-signing", "kangaplanner-api-token", "bluebubbles", "petrel", "cloudflared-members"]

# canarycode-policy is T3 Code's managed policy file, a secret for the release token in its feed
# URL (modules/t3code).
secrets = {"secrets/%s.age" % n: [kyan, mbp14_linux] for n in list(ENV) + FILES + ["canarycode-policy"] if n not in ["cloudflared-t3", "poke-api-key", "bluebubbles", "petrel", "cloudflared-members"]}
secrets["secrets/cloudflared-t3.age"] = [kyan]
# The skaibox reads it for its agents' Messages MCP server.
secrets["secrets/bluebubbles.age"] = [kyan, skaibox]
secrets["secrets/petrel.age"] = [kyan, skaibox]
secrets["secrets/canarycode-canaryllm.age"] = [kyan, skaibox, mbp14_linux]
secrets["secrets/kangaplanner-api-token.age"] = [kyan, skaibox, mbp14_linux]
secrets["secrets/poke-api-key.age"] = [kyan, skaibox]
# The password a member's account starts with on the shared hosts (modules/enroll). Root reads it.
secrets["secrets/member-password.age"] = [kyan, skaibox]
# The credentials of the tunnel that carries each member's skaibox server (hosts/skaibox).
secrets["secrets/cloudflared-members.age"] = [kyan, skaibox]
