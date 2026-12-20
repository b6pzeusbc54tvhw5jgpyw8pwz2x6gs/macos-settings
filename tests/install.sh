#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export HOME
HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
./install-hammerspoon.sh
target="$HOME/.hammerspoon"
diff -r hammerspoon/modules "$target/modules"
cmp hammerspoon/init.lua "$target/init.lua"
echo old > "$target/.hidden"
./install-hammerspoon.sh
grep -qx old "$HOME"/.hammerspoon.backup.*/config/.hidden
[[ ! -e "$target/.hidden" ]]
mv "$target" "$HOME/new"
mv "$HOME"/.hammerspoon.backup.*/config "$target"
grep -qx old "$target/.hidden"
mv "$target" "$HOME/restored"
ln -s "$HOME/new" "$target"
if ./install-hammerspoon.sh; then exit 1; fi
[[ -L "$target" ]]
echo "install tests passed"
