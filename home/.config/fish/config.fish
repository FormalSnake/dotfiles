# Only execute this file once per shell.
set -q __fish_kyan_config_sourced; and exit
set -g __fish_kyan_config_sourced 1

# Session variables. Each platform's conf.d/platform.fish adds its own.
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx PAGER less
set -gx LESS -FRX
set -gx LANG en_US.UTF-8
set -gx PORTLESS_TAILSCALE 1

# The user and store tools go in front. --path changes this process only.
fish_add_path --path --move ~/.local/bin ~/.bun/bin ~/.cargo/bin /opt/fspec/current/bin

# Lumen reuses the OpenAI key under a different name
if set -q OPENAI_API_KEY
    set -gx LUMEN_AI_PROVIDER openai
    set -gx LUMEN_API_KEY $OPENAI_API_KEY
    set -gx LUMEN_AI_MODEL gpt-5-mini
end

# Non-secret AI provider settings (formerly in .zprofile).
set -gx OLLAMA_API_BASE "https://ollama.kaiiserni.com"
set -gx AIDER_WEAK_MODEL "gemini/gemini-2.0-flash"

status is-interactive; and begin

    # Aliases
    alias add 'git add'
    alias cat bat
    alias cd z
    alias codex 'codex --dangerously-bypass-approvals-and-sandbox'
    alias commit 'git commit'
    alias commitai 'set commit_message (lumen draft); and git commit -avm "$commit_message"'
    alias find fd
    alias grep rg
    alias la 'lsd -A'
    alias ld lazydocker
    alias lg lazygit
    alias ll 'lsd -l'
    alias lla 'lsd -lA'
    alias llt 'lsd -l --tree'
    alias ls lsd
    alias lt 'lsd --tree'
    alias nah 'git reset --hard && git clean -df'
    alias push 'git push'
    alias top btop
    alias vim nvim
    alias y yazi

    # Before fzf, which binds its keys in the insert mode map too.
    fish_vi_key_bindings

    fzf --fish | source

    # A full-screen program that is interrupted can leave mouse reporting on, and every mouse
    # move then types escape codes into the next command.
    function __mouse_reporting_off --on-event fish_prompt
        printf '\e[?1000l\e[?1002l\e[?1003l\e[?1006l'
    end

    # Over ssh a login page belongs in the browser at the other end: print its URL instead of
    # opening a text browser here.
    set -q SSH_CONNECTION; and set -gx BROWSER echo

    # Disable greeting
    set -g fish_greeting ""

    # Set TERM for Ghostty
    if test "$TERM_PROGRAM" = ghostty
        set -gx TERM xterm-256color
        set -gx SNACKS_GHOSTTY true
    end

    zoxide init fish | source

    set -q CLAUDECODE; or fastfetch

    if not functions -q __direnv_export_eval
        direnv hook fish | source
    end

end
