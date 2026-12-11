#!/bin/sh
# The production servers are not fspec hosts, so meshtop gets there by copy: the skaibox's
# current build (same x86_64-linux package, needs glibc 2.39) into the login account's
# ~/.local/bin. Run from a machine that reaches all three, again after a meshtop bump.
set -eu
for host in superintelligence vm-canarycoders; do
    ssh skaibox 'cat /opt/fspec/current/bin/meshtop' |
        ssh "$host" 'mkdir -p ~/.local/bin && cat > ~/.local/bin/meshtop.new && chmod 755 ~/.local/bin/meshtop.new && mv ~/.local/bin/meshtop.new ~/.local/bin/meshtop && ~/.local/bin/meshtop --version'
done
