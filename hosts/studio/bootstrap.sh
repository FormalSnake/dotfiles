#!/bin/sh
# One-time root setup on the studio, run with `sudo sh bootstrap.sh`: the sudoers rule fspec
# applies through, the brew account and its Homebrew. Everything after it is `fspec apply`.
set -eu
# 10-fspec beside this script is SUDOERS from host.star:
#   fspec eval --host studio | jq -j '.resources[] | select(.path=="/etc/sudoers.d/10-fspec") | .content'
here=$(dirname "$0")
visudo -cf "$here/10-fspec"
install -m 0440 -o root -g wheel "$here/10-fspec" /etc/sudoers.d/10-fspec
if ! id brew >/dev/null 2>&1; then
    openssl rand -base64 30 | sysadminctl -addUser brew -fullName Homebrew -password - -admin
fi
# Off the login window, without touching the HiddenUsersList already set there.
dscl . create /Users/brew IsHidden 1
id brew
mkdir -p /opt/fspec-brew
chown brew /opt/fspec-brew
if [ ! -x /opt/fspec-brew/bin/brew ]; then
    sudo -u brew -H /usr/bin/git clone -q https://github.com/Homebrew/brew /opt/fspec-brew
fi
ls -ld /opt/fspec-brew /opt/fspec-brew/bin/brew /etc/sudoers.d/10-fspec
echo BOOTSTRAP OK
