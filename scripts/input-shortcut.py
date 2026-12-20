"""Set or restore only the macOS input-source shortcuts touched by install.sh."""
import argparse
import os
import sys
import plistlib
import subprocess
from pathlib import Path

ACTIVATE = os.environ.get(
    "MACOS_SETTINGS_ACTIVATE",
    "/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings",
)
DOMAIN = "com.apple.symbolichotkeys"
KEY = "AppleSymbolicHotKeys"
PREVIOUS, NEXT = "60", "61"
SHIFT_SPACE = [32, 49, 131072]  # space character, virtual key, Shift
TARGET = {"enabled": True, "value": {"type": "standard", "parameters": SHIFT_SPACE}}


def read():
    raw = subprocess.check_output(["defaults", "export", DOMAIN, "-"])
    return plistlib.loads(raw).get(KEY, {})


def write(keys, changed):
    command = ["defaults", "write", DOMAIN, KEY]
    if all(k in keys for k in changed):
        command.append("-dict-add")
        for k in changed:
            command.extend([k, plistlib.dumps(keys[k]).decode()])
    else:
        # defaults cannot delete a nested entry. Merge with the current dictionary.
        command.append(plistlib.dumps(keys).decode())
    subprocess.run(command, check=True)
    actual = read()
    if any(actual.get(k) != keys.get(k) for k in changed):
        raise SystemExit("Could not verify input shortcut settings")

    # This private macOS utility may be missing on other releases.
    # Keep verified preferences even when a new login is needed to apply them.
    try:
        subprocess.run([ACTIVATE, "-u"], check=True, timeout=10)
    except (OSError, subprocess.SubprocessError):
        print("Input shortcut saved. Log out and back in to apply it.", file=sys.stderr)


def install(path):
    keys = read()
    changes = {}
    if keys.get(NEXT) != TARGET:
        changes[NEXT] = TARGET
    old = keys.get(PREVIOUS, {})
    params = old.get("value", {}).get("parameters", [])
    if old.get("enabled") and params[1:] == SHIFT_SPACE[1:]:
        changes[PREVIOUS] = dict(old, enabled=False)
    if not changes:
        return
    saved = {k: keys[k] for k in changes if k in keys}
    with path.open("xb") as file:
        plistlib.dump({"before": saved, "changed": list(changes)}, file)
    print("Backup:", path)
    write({**keys, **changes}, changes)


def restore(path):
    if not path.is_file():
        raise SystemExit(f"No input shortcut backup at {path}")
    backup = plistlib.loads(path.read_bytes())
    keys = read()
    for k in backup["changed"]:
        if k not in (PREVIOUS, NEXT):
            raise SystemExit("Invalid input shortcut backup")
        if k in backup["before"]:
            keys[k] = backup["before"][k]
        else:
            keys.pop(k, None)
    write(keys, backup["changed"])


parser = argparse.ArgumentParser()
parser.add_argument("action", choices=["install", "restore"])
parser.add_argument("backup", type=Path)
args = parser.parse_args()
(install if args.action == "install" else restore)(args.backup)
