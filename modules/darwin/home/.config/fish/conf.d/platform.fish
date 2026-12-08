# SSH commands are noninteractive, so Homebrew's paths are static here instead of `brew shellenv`
# per command. config.fish moves the user and store tools back in front.
# /opt/fspec-brew is the spec's own Homebrew on a Mac whose /opt/homebrew is someone else's.
set -l brew /opt/homebrew
test -x /opt/fspec-brew/bin/brew; and set brew /opt/fspec-brew
# node@24 is keg-only, and an apply over ssh looks for npm on this PATH.
fish_add_path --path --append $brew/bin $brew/sbin $brew/opt/node@24/bin

status is-interactive; or exit

$brew/bin/brew shellenv | source
test -f ~/.orbstack/shell/init2.fish; and source ~/.orbstack/shell/init2.fish

if defaults read -g AppleInterfaceStyle 2>/dev/null | string match -q Dark
    fish_config theme choose "Flexoki Dark"
else
    fish_config theme choose "Flexoki Light"
end
