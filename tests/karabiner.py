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
# 0 = idle, 1 = Tab pending, 2 = numeric chord active until Tab key-up.
used = {"set_variable": {"name": layer["name"], "value": 2}}
assert fallback["from"] == {"any": "key_code", "modifiers": {"optional": ["any"]}}
assert fallback["conditions"] == [{"type": "variable_if", "name": layer["name"], "value": 1}]
reset = {"set_variable": {"name": layer["name"], "value": 0}}
assert items[-1] == fallback
assert fallback["to"] == [reset, {"key_code": "tab"}, {"from_event": True}]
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
    assert keys[key]["to"] == [
        {"key_code": "tab", "conditions": fallback["conditions"]},
        {**reset, "conditions": fallback["conditions"]},
        {"key_code": key, "modifiers": ["fn"]},
    ]


def while_tab_held(*presses, wow=False):
    """Evaluate ordered key-down actions for unmodified keys during one Tab hold."""
    state = layer["value"]
    sent = []

    def matches(c):
        if c["type"] == "frontmost_application_if":
            return wow
        return (state == c["value"]) == (c["type"] == "variable_if")

    for key in presses:
        for m in items:
            src = m["from"]
            if src.get("modifiers", {}).get("mandatory") or src.get("key_code", key) != key:
                continue
            if not all(map(matches, m.get("conditions", []))):
                continue
            for action in m["to"]:
                if not all(map(matches, action.get("conditions", []))):
                    continue
                if "set_variable" in action:
                    state = action["set_variable"]["value"]
                else:
                    sent.append("+".join(action.get("modifiers", []) + [action.get("key_code", key)]))
            break
        else:
            sent.append(key)
    return sent


assert while_tab_held("a", "n") == ["tab", "a", "n"]
assert while_tab_held("n", "m", "a") == ["0", "1", "a"]
assert while_tab_held("f1", "n", wow=True) == ["tab", "fn+f1", "n"]
assert while_tab_held("n", "f1", wow=True) == ["0", "fn+f1"]
assert while_tab_held("f1") == ["tab", "f1"]

active = "\n".join(line.split("--")[0] for line in (root / "hammerspoon/init.lua").read_text().splitlines())
for name in ("caps_hyper", "tab_numpad", "fn_vim_arrows", "worldofwarcraft"):
    assert "modules." + name not in active
assert "modules.switch_to_abc_on_iterm2" in active
assert "modules.switch_inputsource_to_ABC_when_enter_vim_normal_mode" in active
print("Karabiner profile tests passed")
