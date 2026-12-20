#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset XDG_CONFIG_HOME
export HOME
HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
./install.sh
profile="$HOME/.config/karabiner/karabiner.json"
cmp karabiner/karabiner.json "$profile"
echo old-profile > "$profile"
mkdir "$HOME/.config/karabiner/assets"
target="$HOME/.hammerspoon"
diff -r hammerspoon/modules "$target/modules"
cmp hammerspoon/init.lua "$target/init.lua"
echo old > "$target/.hidden"
./install.sh
backups=("$HOME"/.macos-settings.backup.*)
[[ ${#backups[@]} == 1 ]]
[[ ${backups[0]##*/} =~ ^\.macos-settings\.backup\.[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}-[0-9]{2}-[0-9]{2}\.[[:alnum:]]{8}$ ]]
grep -qx old "${backups[0]}/config/.hidden"
grep -qx old-profile "${backups[0]}/karabiner.json"
cmp karabiner/karabiner.json "$profile"
[[ -d "$HOME/.config/karabiner/assets" && ! -e "$target/.hidden" ]]
mv "$target" "$HOME/new"
mv "${backups[0]}/config" "$target"
grep -qx old "$target/.hidden"
mv "$profile" "$HOME/profile"
ln -s "$HOME/profile" "$profile"
if ./install.sh; then exit 1; fi
grep -qx old "$target/.hidden"
rm "$profile"
mv "$HOME/profile" "$profile"

# Simulate a failed final rename after the Hammerspoon swap.
mkdir "$HOME/bin"
cat > "$HOME/bin/mv" <<'SH'
#!/bin/bash
if [[ "$1" == -f && "$3" == */karabiner.json ]]; then exit 1; fi
exec /bin/mv "$@"
SH
chmod +x "$HOME/bin/mv"
echo keep > "$profile"
if PATH="$HOME/bin:$PATH" ./install.sh; then exit 1; fi
grep -qx keep "$profile"
grep -qx old "$target/.hidden"
mv "$target" "$HOME/restored"
ln -s "$HOME/new" "$target"
if ./install.sh; then exit 1; fi
[[ -L "$target" ]]
rm "$target"
export XDG_CONFIG_HOME="$HOME/custom config"
./install.sh
cmp karabiner/karabiner.json "$XDG_CONFIG_HOME/karabiner/karabiner.json"
grep -qx keep "$profile"
echo "install tests passed"
