#!/bin/bash
# Install only tracked runtime files, including local edits to those files.
set -euo pipefail
umask 077
cd "$(dirname "$0")/hammerspoon"
target="${HOME:?}/.hammerspoon"
if [[ -L "$target" || ( -e "$target" && ! -d "$target" ) ]]; then
    echo "Refusing symlink or non-directory: $target" >&2
    exit 1
fi
stage=$(mktemp -d "$HOME/.hammerspoon.stage.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/config"
git ls-files -z -- init.lua modules > "$stage/list"
while IFS= read -r -d '' file; do
    [[ -f "$file" && ! -L "$file" ]] || exit 1
    mkdir -p "$stage/config/$(dirname "$file")"
    cp "$file" "$stage/config/$file"
done < "$stage/list"
[[ -s "$stage/config/init.lua" && -s "$stage/config/modules/caps_hyper.lua" ]]

backup=""
if [[ -d "$target" ]]; then
    timestamp=$(date '+%Y-%m-%d_%H-%M-%S')
    backup=$(mktemp -d "$HOME/.hammerspoon.backup.$timestamp.XXXXXXXX")
    mv "$target" "$backup/config"
    echo "Backup: $backup/config"
fi
if ! mv "$stage/config" "$target"; then
    if [[ -n "$backup" ]]; then mv "$backup/config" "$target"; fi
    exit 1
fi
echo "Installed: $target"
