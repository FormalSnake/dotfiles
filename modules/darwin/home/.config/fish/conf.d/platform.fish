# SSH commands are noninteractive, so Homebrew's paths are static here instead of `brew shellenv`
# per command. config.fish moves the user and store tools back in front.
fish_add_path --path --append /opt/homebrew/bin /opt/homebrew/sbin

status is-interactive; or exit

/opt/homebrew/bin/brew shellenv | source
test -f ~/.orbstack/shell/init2.fish; and source ~/.orbstack/shell/init2.fish

if test (defaults read -g AppleInterfaceStyle 2>/dev/null) = Dark
    fish_config theme choose "Flexoki Dark"
else
    fish_config theme choose "Flexoki Light"
end
