#!/bin/bash
# Reverse sync only known runtime files. Never delete repository modules.
set -euo pipefail
cd "$(dirname "$0")/hammerspoon"
source_dir="${HOME:?}/.hammerspoon"
[[ -f "$source_dir/init.lua" ]] || { echo "Missing local init.lua" >&2; exit 1; }
if [[ -n "$(git status --porcelain -- init.lua modules)" ]]; then
    echo "Commit or stash runtime changes before importing." >&2
    exit 1
fi
git ls-files -z -- init.lua modules | while IFS= read -r -d '' file; do
    if [[ -f "$source_dir/$file" && ! -L "$source_dir/$file" ]]; then
        cp "$source_dir/$file" "$file"
    fi
done
git diff
git status
