"""Check the enabled profile and its division of work with Hammerspoon."""
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
config = json.loads((root / "karabiner/karabiner.json").read_text())
profile, = [p for p in config["profiles"] if p.get("selected")]
items = [m for r in profile["complex_modifications"]["rules"] for m in r["manipulators"]]
fn = {m["from"]["key_code"]: m for m in items if m["from"].get("modifiers", {}).get("mandatory") == ["fn"]}
fallback, = [m for m in items if "any" in m["from"]]
keys = {m["from"]["key_code"]: m for m in items if m not in fn.values() and m != fallback}
assert len(keys) + len(fn) + 1 == len(items) == 30


def output(key):
    action, = keys[key]["to"]
    return action


hyper = output("caps_lock")
assert {hyper["key_code"], *hyper["modifiers"]} == {
    "left_command", "left_control", "left_option", "left_shift"
}
layer = output("tab")["set_variable"]
assert layer["value"] == 1 and layer["key_up_value"] == 0
assert keys["tab"]["from"] == {"key_code": "tab"}
assert keys["tab"]["to_if_alone"] == [{"key_code": "tab"}]
# 0 = idle, 1 = Tab pending, 2 = first chord handled until Tab key-up.
used = {"set_variable": {"name": layer["name"], "value": 2}}
assert fallback["from"] == {"any": "key_code", "modifiers": {"optional": ["any"]}}
assert fallback["conditions"] == [{"type": "variable_if", "name": layer["name"], "value": 1}]
assert fallback["to"] == [used, {"key_code": "tab"}, {"from_event": True}]
for digit, key in enumerate(["n", "m", "comma", "period", "j", "k", "l", "u", "i", "o"]):
    assert items.index(keys[key]) < items.index(fallback)
    assert keys[key]["conditions"] == [{"type": "variable_unless", "name": layer["name"], "value": 0}]
    assert keys[key]["to"] == [used, {"key_code": str(digit)}]
for key, direction in zip("hjkl", ["left", "down", "up", "right"]):
    assert fn[key]["to"] == [{"key_code": direction + "_arrow"}]
    assert fn[key]["from"]["modifiers"]["optional"] == ["any"]
assert keys["spacebar"]["from"]["modifiers"] == {"mandatory": ["shift"]}
assert output("spacebar") == {"key_code": "spacebar", "modifiers": ["left_control", "left_option"], "repeat": False}
for n in range(1, 13):
    key = f"f{n}"
    assert keys[key]["conditions"] == [{
        "type": "frontmost_application_if", "bundle_identifiers": [r"^com\.blizzard\.worldofwarcraft$"]
    }]
    assert output(key) == {"key_code": key, "modifiers": ["fn"]}

active = "\n".join(line.split("--")[0] for line in (root / "hammerspoon/init.lua").read_text().splitlines())
for name in ("caps_hyper", "tab_numpad", "fn_vim_arrows", "worldofwarcraft"):
    assert "modules." + name not in active
assert "modules.switch_to_abc_on_iterm2" in active
assert "modules.switch_inputsource_to_ABC_when_enter_vim_normal_mode" in active
print("Karabiner profile tests passed")
