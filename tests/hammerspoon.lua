-- Run from hammerspoon/ with Lua 5.4. No real key events or hidutil writes.
local function pair(from, to)
    return ("{ HIDKeyboardModifierMappingDst = %d; HIDKeyboardModifierMappingSrc = %d; }"):format(to, from)
end
local caps = pair(30064771129, 30064771181)
local other = pair(1, 2)
local raw, writes = "(" .. other .. ")", 0
hs = { execute = function(cmd)
    if cmd:find("--get", 1, true) then return raw, true end
    local json = assert(cmd:match([[%'{"UserKeyMapping":%[(.*)%]}'$]]))
    local entries = {}
    for from, to in json:gmatch('{"HIDKeyboardModifierMappingSrc":(%d+),"HIDKeyboardModifierMappingDst":(%d+)}') do
        table.insert(entries, pair(from, to))
    end
    raw = "(" .. table.concat(entries, ", ") .. ")"
    writes = writes + 1
    return "", true
end }
local mapping = require("modules.caps_mapping")
assert(mapping.apply() and raw == "(" .. other .. ", " .. caps .. ")")
assert(mapping.apply() and writes == 1)
assert(mapping.remove() and raw == "(" .. other .. ")")
for _, invalid in ipairs({"unexpected", "(" .. other .. ", {})", "(" .. pair(30064771129, 3) .. ")",
                          "(" .. pair(3, 30064771181) .. ")"}) do
    raw = invalid
    assert(not mapping.apply() and writes == 2)
end
raw = "(null)"
assert(mapping.apply() and mapping.remove() and raw == "()")

local now, secure, source = 0, false, "com.apple.keylayout.ABC"
local function watcher(callback)
    return {
        callback = callback,
        start = function(self) self.enabled = true return self end,
        stop = function(self) self.enabled = false end,
        isEnabled = function(self) return self.enabled end,
    }
end
hs.eventtap = {
    new = function(_, callback) return watcher(callback) end,
    isSecureInputEnabled = function() return secure end,
    event = {
        types = {keyDown=1, keyUp=2}, properties = {keyboardEventAutorepeat=3},
        rawFlagMasks = {command=1, control=2, alternate=4, shift=8},
    },
}
hs.timer = {absoluteTime=function() return now end, doEvery=hs.eventtap.new}
hs.caffeinate = {watcher={new=watcher}}
hs.keycodes = {map={f18=18, space=49}, currentSourceID=function(id) source=id or source return source end}
local H = require("modules.caps_hyper")
local function key(code, kind, flags, repeated)
    local bits = 16
    local consumed = H.handle({
        getType=function() return kind or 1 end, getKeyCode=function() return code end,
        getProperty=function() return repeated or 0 end, getFlags=function() return flags or {} end,
        rawFlags=function(_, value) bits=value or bits return bits end,
    })
    return consumed and -1 or bits
end
local shift = {shift=true}
assert(key(49,1,shift)==-1 and source=="com.apple.inputmethod.Korean.2SetKorean")
assert(key(49,1,shift,1)==-1 and key(49,2)==-1)
assert(key(49,1,shift)==-1 and source=="com.apple.keylayout.ABC")
assert(key(49,2)==-1 and key(49,1,{shift=true,cmd=true})==16)
assert(key(18)==-1 and key(49,1,shift)==31 and key(0,2)==31)
assert(key(18,2)==-1 and key(0)==16)
key(18)
now=31e9
H.guard.callback()
assert(not H.held and key(18,1,nil,1)==-1 and not H.held)
key(18)
secure=true
H.guard.callback()
assert(not H.held)
secure=false
key(18)
H.tap:stop()
H.guard.callback()
assert(H.tap.enabled and not H.held)
key(18)
H.wake.callback()
assert(not H.held)
key(18)
hs.shutdownCallback()
assert(not H.held and not H.tap.enabled and not H.wake.enabled)
raw="()"
package.loaded["modules.caps_hyper"]=nil
assert(require("modules.caps_hyper").mapped and raw=="(" .. caps .. ")")
print("mapping and event tests passed")

-- WoW: use the events measured on the Magic Keyboard.
local game = {bundleID=function() return "com.blizzard.worldofwarcraft" end}
local desktop = {bundleID=function() return "com.apple.finder" end}
local appWatcher, tap, posted, commands = nil, nil, {}, {}
hs.application = {
    frontmostApplication = function() return game end,
    watcher = {
        activated=1, deactivated=2, terminated=3,
        new=function(callback) appWatcher=watcher(callback) return appWatcher end,
    },
}
hs.execute = function(cmd) table.insert(commands, cmd) return "", true end
hs.eventtap.new = function(_, callback) tap=watcher(callback) return tap end
local event = hs.eventtap.event
event.types.systemDefined = 3
event.newKeyEvent = function(flags, name, down)
    return {
        setFlags=function(self, mods) flags=mods return self end,
        post=function() table.insert(posted, {name=name, down=down, flags=flags}) end,
    }
end
local function press(code, down)
    return tap.callback({
        getType=function() return type(code)=="string" and 3 or (down and 1 or 2) end,
        systemKey=function() return {key=code, down=down} end,
        getKeyCode=function() return code end,
        getFlags=function() return {shift=true, ctrl=true, fn=true} end,
    })
end
local wow = require("modules.worldofwarcraft")
wow.start()
assert(tap.enabled and appWatcher.enabled)
local row = {"BRIGHTNESS_DOWN","BRIGHTNESS_UP",160,129,176,178,
             "REWIND","PLAY","FAST","MUTE","SOUND_DOWN","SOUND_UP"}
for n, code in ipairs(row) do
    for _, down in ipairs({true, false}) do
        assert(press(code, down))
        local out = posted[#posted]
        assert(out.name=="f"..n and out.down==down)
        assert(out.flags.shift and out.flags.ctrl and not out.flags.fn)
    end
end
assert(not press(0,true) and not press(103,true) and not press("OTHER",true))
assert(not press(178,false) and #posted==24)
assert(press(129,true))
appWatcher.callback(nil,2,game)
assert(not tap.enabled and #posted==26 and posted[26].name=="f4" and not posted[26].down)
appWatcher.callback(nil,1,desktop)
appWatcher.callback(nil,1,game)
assert(tap.enabled)
appWatcher.callback(nil,3,game)
assert(not tap.enabled)
wow.stop()
assert(not appWatcher.enabled and #commands==0)
wow.start("karabiner")
assert(not tap.enabled and commands[1]:match('"wow"$'))
wow.stop()
assert(commands[2]:match('"Default profile"$') and #commands==2)
print("WoW function key tests passed")
