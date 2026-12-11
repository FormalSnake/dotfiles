#!/bin/sh
# One-time root setup on the skaibox, run with `sudo sh bootstrap.sh`: the sudoers rule fspec
# applies through. Everything after it is `fspec apply`.
set -eu
# 10-fspec beside this script is SUDOERS from host.star:
#   fspec eval --host skaibox | jq -j '.resources[] | select(.path=="/etc/sudoers.d/10-fspec") | .content'
here=$(dirname "$0")
visudo -cf "$here/10-fspec"
install -m 0440 -o root -g root "$here/10-fspec" /etc/sudoers.d/10-fspec
ls -l /etc/sudoers.d/10-fspec
echo BOOTSTRAP OK
