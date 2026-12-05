#!/bin/sh
# Sunbird.app starts a re-signed copy of Discord Phoenix and refreshes that copy and its loader on
# every start, so the installer only has to run while the app is missing.
set -eu
[ -d /Applications/Sunbird.app ] || [ -d "$HOME/Applications/Sunbird.app" ] && exit 0
curl -fsSL https://assets.sunbird.tools/plugins/sunbird-macos.sh | sh -s -- "/Applications/Discord Phoenix.app"
