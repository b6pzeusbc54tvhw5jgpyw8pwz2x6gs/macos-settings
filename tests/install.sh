#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset XDG_CONFIG_HOME
export HOME
HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
# HOME alone does not isolate cfprefsd. Redirect defaults to a temporary plist.
mkdir "$HOME/bin"
cat > "$HOME/bin/defaults" <<'SH'
#!/bin/bash
set -eu
[[ "$2" == com.apple.symbolichotkeys ]]
exec /usr/bin/defaults "$1" "$HOME/test-hotkeys" "${@:3}"
SH
chmod +x "$HOME/bin/defaults"
export PATH="$HOME/bin:$PATH"
# Never refresh the real login session during installation tests.
export MACOS_SETTINGS_ACTIVATE="$HOME/bin/activateSettings"
cat > "$MACOS_SETTINGS_ACTIVATE" <<'SH'
#!/bin/bash
echo "$@" >> "$HOME/activations"
exit "${ACTIVATE_STATUS:-0}"
SH
chmod +x "$MACOS_SETTINGS_ACTIVATE"
prefs="$HOME/test-hotkeys.plist"
domain=com.apple.symbolichotkeys
defaults write "$domain" AppleSymbolicHotKeys '<dict><key>60</key><dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>131072</integer></array></dict></dict></dict>'
./install.sh > "$HOME/output" 2>&1
if grep -qi "log out" "$HOME/output"; then exit 1; fi
[[ $(cat "$HOME/activations") == "-u" ]]
first=("$HOME"/.macos-settings.backup.*)
[[ $(plutil -extract AppleSymbolicHotKeys.61.value.parameters.2 raw "$prefs") == 131072 ]]
[[ $(plutil -extract AppleSymbolicHotKeys.60.enabled raw "$prefs") == false ]]
defaults write "$domain" AppleSymbolicHotKeys -dict-add 99 '<dict><key>enabled</key><true/></dict>'
./install.sh --restore-input-source "${first[0]}" > "$HOME/output" 2>&1
if grep -qi "log out" "$HOME/output"; then exit 1; fi
[[ $(grep -cx -- "-u" "$HOME/activations") == 2 ]]
[[ $(plutil -extract AppleSymbolicHotKeys.60.enabled raw "$prefs") == true ]]
[[ $(plutil -extract AppleSymbolicHotKeys.99.enabled raw "$prefs") == true ]]
if plutil -extract AppleSymbolicHotKeys.61 xml1 -o - "$prefs" >/dev/null 2>&1; then exit 1; fi
mv "${first[0]}" "$HOME/first"
defaults write "$domain" AppleSymbolicHotKeys -dict-add 61 '<dict><key>enabled</key><false/></dict>'
profile="$HOME/.config/karabiner/karabiner.json"
cmp karabiner/karabiner.json "$profile"
echo old-profile > "$profile"
mkdir "$HOME/.config/karabiner/assets"
target="$HOME/.hammerspoon"
diff -r hammerspoon/modules "$target/modules"
cmp hammerspoon/init.lua "$target/init.lua"
echo old > "$target/.hidden"
ACTIVATE_STATUS=1 ./install.sh > "$HOME/output" 2>&1
grep -qi "log out" "$HOME/output"
[[ $(plutil -extract AppleSymbolicHotKeys.61.enabled raw "$prefs") == true ]]
backups=("$HOME"/.macos-settings.backup.*)
[[ ${#backups[@]} == 1 ]]
[[ ${backups[0]##*/} =~ ^\.macos-settings\.backup\.[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}-[0-9]{2}-[0-9]{2}\.[[:alnum:]]{8}$ ]]
grep -qx old "${backups[0]}/config/.hidden"
MACOS_SETTINGS_ACTIVATE="$HOME/missing" ./install.sh --restore-input-source "${backups[0]}" > "$HOME/output" 2>&1
grep -qi "log out" "$HOME/output"
[[ $(plutil -extract AppleSymbolicHotKeys.61.enabled raw "$prefs") == false ]]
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
cat > "$HOME/bin/mv" <<'SH'
#!/bin/bash
if [[ "$1" == -f && "$3" == */karabiner.json ]]; then exit 1; fi
exec /bin/mv "$@"
SH
chmod +x "$HOME/bin/mv"
echo keep > "$profile"
if ./install.sh; then exit 1; fi
rm "$HOME/bin/mv"
grep -qx keep "$profile"
[[ $(plutil -extract AppleSymbolicHotKeys.61.enabled raw "$prefs") == false ]]
[[ $(plutil -extract AppleSymbolicHotKeys.60.enabled raw "$prefs") == true ]]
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
calls=$(wc -l < "$HOME/activations")
count=$(find "$HOME" -name input-source.plist | wc -l)
./install.sh
[[ $(find "$HOME" -name input-source.plist | wc -l) -eq $count ]]
[[ $(wc -l < "$HOME/activations") -eq $calls ]]
echo "install tests passed"
