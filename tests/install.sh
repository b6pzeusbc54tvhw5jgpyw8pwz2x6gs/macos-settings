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
backups=("$HOME"/.hammerspoon.backup.*)
[[ ${#backups[@]} == 1 ]]
[[ ${backups[0]##*/} =~ ^\.hammerspoon\.backup\.[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}-[0-9]{2}-[0-9]{2}\.[[:alnum:]]{8}$ ]]
grep -qx old "${backups[0]}/config/.hidden"
[[ ! -e "$target/.hidden" ]]
mv "$target" "$HOME/new"
mv "${backups[0]}/config" "$target"
grep -qx old "$target/.hidden"
mv "$target" "$HOME/restored"
ln -s "$HOME/new" "$target"
if ./install-hammerspoon.sh; then exit 1; fi
[[ -L "$target" ]]
echo "install tests passed"
