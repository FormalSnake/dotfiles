# A login zsh (an agent's `zsh -lc`) runs path_helper, which puts /usr/local/bin first. Same
# order as fish's: the user's and the store's tools in front, Homebrew after.
brew=/opt/homebrew
[ -x /opt/fspec-brew/bin/brew ] && brew=/opt/fspec-brew
export PATH="$HOME/.local/bin:/opt/fspec/current/bin:$PATH:$brew/bin:$brew/sbin:$brew/opt/node@24/bin"
