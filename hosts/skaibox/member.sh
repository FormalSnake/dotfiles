#!/bin/sh
# A new account's first user-scope apply, run by an owner after the apply that created it:
# `sudo sh member.sh <name>`. On Linux root does not apply other people's modules, and the
# account's ssh key is in them, so until this runs nobody can log in as it. Later applies are
# the person's own `fspec apply --scope user`.
set -eu
u=$1
owner=${SUDO_USER:?run with sudo}
# The spec the owner's last apply shipped; the account cannot read the owner's home.
src=$(ls -dt "/home/$owner/.cache/fspec/spec"/*/ | head -1)
d=$(mktemp -d /tmp/fspec-member.XXXXXX)
trap 'rm -rf "$d"' EXIT
cp -a "$src". "$d"/
chmod -R a+rX "$d"
# Its user services run with nobody logged in, from now and not only from the next boot.
loginctl enable-linger "$u"
cd /tmp
sudo -u "$u" -H env PATH=/usr/local/bin:/usr/bin:/bin XDG_RUNTIME_DIR="/run/user/$(id -u "$u")" \
    /usr/local/bin/fspec --spec "$d/spec.star" apply --scope user --local --host skaibox
