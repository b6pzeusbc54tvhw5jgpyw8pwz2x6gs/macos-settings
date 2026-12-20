#!/bin/bash
# Install the Hammerspoon runtime and the Karabiner-Elements profile together.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
if [[ $# == 2 && $1 == --restore-input-source ]]; then
    exec python3 scripts/input-shortcut.py restore "$2/input-source.plist"
elif [[ $# != 0 ]]; then
    echo "Usage: ./install.sh [--restore-input-source BACKUP_DIRECTORY]" >&2
    exit 1
fi
target="${HOME:?}/.hammerspoon"
kdir="${XDG_CONFIG_HOME:-$HOME/.config}/karabiner"
profile="$kdir/karabiner.json"
if [[ -L "$target" || ( -e "$target" && ! -d "$target" ) ]]; then
    echo "Refusing symlink or non-directory: $target" >&2
    exit 1
fi
if [[ "$kdir" != /* || "$kdir" == "$target/"* || -L "$kdir" ||
      -L "$profile" || ( -e "$profile" && ! -f "$profile" ) ]]; then
    echo "Refusing unsafe Karabiner destination: $profile" >&2
    exit 1
fi

stage=$(mktemp -d "$HOME/.hammerspoon.stage.XXXXXXXX")
pending=""
shortcut=""
cleanup() {
    if [[ -n "$pending" ]]; then rm -f "$pending"; fi
    rm -rf "$stage"
    if [[ -n "$shortcut" && -f "$shortcut" ]]; then
        python3 scripts/input-shortcut.py restore "$shortcut"
    fi
}
trap cleanup EXIT
mkdir "$stage/config"
git -C hammerspoon ls-files -z -- init.lua modules > "$stage/list"
while IFS= read -r -d '' file; do
    [[ -f "hammerspoon/$file" && ! -L "hammerspoon/$file" ]] || exit 1
    mkdir -p "$stage/config/$(dirname "$file")"
    cp "hammerspoon/$file" "$stage/config/$file"
done < "$stage/list"
[[ -s "$stage/config/init.lua" && -s "$stage/config/modules/windowfilter_guard.lua" ]]

# Only replace the JSON file. Keep assets and any device-specific files in place.
mkdir -p "$kdir"
pending=$(mktemp "$kdir/.karabiner.stage.XXXXXXXX")
cp karabiner/karabiner.json "$pending"
plutil -extract profiles.0.complex_modifications.rules json -o "$stage/rules.json" "$pending"
cli="/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
if [[ ! -x "$cli" ]]; then
    cli="/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"
fi
if [[ -x "$cli" ]]; then
    { printf '{"title":"macos-settings","rules":'; cat "$stage/rules.json"; echo '}'; } > "$stage/check.json"
    "$cli" --lint-complex-modifications "$stage/check.json"
fi

timestamp=$(date '+%Y-%m-%d_%H-%M-%S')
backup=$(mktemp -d "$HOME/.macos-settings.backup.$timestamp.XXXXXXXX")
if [[ -f "$profile" ]]; then
    cp -p "$profile" "$backup/karabiner.json"
    echo "Backup: $backup/karabiner.json"
fi
shortcut="$backup/input-source.plist"
python3 scripts/input-shortcut.py install "$shortcut"
if [[ -d "$target" ]]; then
    mv "$target" "$backup/config"
    echo "Backup: $backup/config"
fi

if ! mv "$stage/config" "$target"; then
    if [[ -n "$backup" && -d "$backup/config" ]]; then mv "$backup/config" "$target"; fi
    exit 1
fi
if ! mv -f "$pending" "$profile"; then
    mv "$target" "$stage/config"
    if [[ -n "$backup" && -d "$backup/config" ]]; then mv "$backup/config" "$target"; fi
    exit 1
fi
pending=""
if [[ -f "$shortcut" ]]; then
    echo "Shift + Space: log out and back in to apply the input shortcut."
fi
shortcut=""
echo "Installed: $target"
echo "Installed: $profile"
