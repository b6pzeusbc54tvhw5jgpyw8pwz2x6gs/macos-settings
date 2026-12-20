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

-- Some systems report a table of HID services, including non-keyboards.
do
    local original, originalRaw = hs.execute, raw
    local function services(a,b)
        return "RegistryID  Key                   Value\n100000b49   UserKeyMapping   " ..
            a .. "\n100000bb1   UserKeyMapping   " .. b .. "\n"
    end
    local empty = services("(null)", "(null)")
    raw = empty
    hs.execute = function(cmd)
        if not cmd:find("--matching",1,true) then
            assert(cmd:find("--get",1,true))
            return empty,true
        end
        if cmd:find("--get",1,true) then return raw,true end
        original(cmd)
        raw = services(raw,raw)
        return "",true
    end
    local before = writes
    assert(mapping.apply(), "per-device null mappings should allow Caps remapping")
    assert(mapping.apply() and writes==before+1)
    assert(mapping.remove() and raw==services("()","()"))
    raw=services("(\n"..other.."\n)", "("..other..")")
    assert(mapping.apply() and raw:find(other,1,true))
    before=writes
    for _, invalid in ipairs({services("(null)", "("..other..")"), empty.."garbage",
                              "RegistryID Key Value\n",services("(null)","unknown")}) do
        raw=invalid
        assert(not mapping.apply() and not mapping.remove() and writes==before)
    end
    hs.execute, raw = original, originalRaw
end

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
hs.plist = {read=function() return nil end}
hs.keycodes.layouts=function() return {"custom.en"} end
hs.keycodes.methods=function() return {"custom.ko","custom.jp","custom.ko"} end
source="custom.en"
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
assert(key(49,1,shift)==-1 and source=="custom.ko")
assert(key(49,1,shift,1)==-1 and key(49,2)==-1)
assert(key(49,1,shift)==-1 and source=="custom.jp")
assert(key(49,2)==-1 and key(49,1,shift)==-1 and source=="custom.en")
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
hs.plist.read=function()
    return {AppleSymbolicHotKeys={["61"]={enabled=true,value={parameters={32,49,6}}}}}
end
hs.eventtap.event.newKeyEvent=function(mods,code,down)
    assert(mods[1]=="ctrl" and mods[2]=="alt" and code==49)
    return {down=down}
end
package.loaded["modules.caps_hyper"]=nil
assert(require("modules.caps_hyper").mapped and raw=="(" .. caps .. ")")
local function nativeSpace(kind, repeated)
    return capsHyper.handle({
        getType=function() return kind end, getKeyCode=function() return 49 end,
        getProperty=function() return repeated end, getFlags=function() return shift end,
    })
end
local consumedSpace, shortcut = nativeSpace(1,0)
assert(consumedSpace and #shortcut==2 and shortcut[1].down and not shortcut[2].down)
assert(select(2,nativeSpace(1,1))==nil)
assert(nativeSpace(2,0) and source=="custom.en")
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

-- Tab layer: use physical ANSI keycodes with the Korean input source selected.
source = "com.apple.inputmethod.Korean.2SetKorean"
event.properties.eventSourceUserData = 4
event.newKeyEvent = function(flags, code, down)
    local props = {}
    return {
        getKeyCode=function() return code end,
        getType=function() return down and 1 or 2 end,
        getFlags=function() return flags end,
        getProperty=function(_, k) return props[k] or 0 end,
        setProperty=function(self, k, v) props[k]=v return self end,
        copy=function(self) return self end,
    }
end
local layer = require("modules.tab_numpad")
local function send(code, down, flags, repeated)
    local e = event.newKeyEvent(flags or {}, code, down)
    if repeated then e:setProperty(3, 1) end
    return layer.tap.callback(e)
end
local function tabDown() assert(send(48,true)) end
local function tabUp() return send(48,false) end
tabDown()
assert(send(48,true,nil,true))
local consumed, pair = tabUp()
assert(consumed and #pair==2 and pair[1]:getType()==1 and pair[2]:getType()==2)
for _, e in ipairs(pair) do assert(e:getKeyCode()==48 and not layer.tap.callback(e)) end
for _, flags in ipairs({{cmd=true},{shift=true},{alt=true},{ctrl=true}}) do
    assert(not send(48,true,flags) and not tabUp())
end
capsHyper.held=true
assert(not send(48,true) and not tabUp())
capsHyper.held=false
tabDown()
local expected = {29,18,19,20,21,23,22,26,28,25}
for n, code in ipairs({45,46,43,47,38,40,37,32,34,31}) do
    for _, down in ipairs({true,false}) do
        local taken, out = send(code,down)
        assert(taken and #out==1 and out[1]:getKeyCode()==expected[n])
        assert(out[1]:getType()==(down and 1 or 2))
    end
end
local taken, out = tabUp()
assert(taken and not out)
tabDown()
assert(send(45,true))
assert(tabUp())
local _, repeated = send(45,true,nil,true)
assert(repeated[1]:getProperty(3)==1)
local _, release = send(45,false)
assert(release[1]:getKeyCode()==29 and release[1]:getType()==2)
assert(not send(45,true) and not send(45,false))
tabDown()
local _, fallback = send(0,true)
assert(#fallback==3 and fallback[1]:getKeyCode()==48 and fallback[2]:getType()==2 and fallback[3]:getKeyCode()==0)
assert(tabUp())
tabDown()
layer.wake.callback()
assert(not send(45,true) and not tabUp())
print("Tab numpad tests passed")

-- Ctrl+C must pass through exactly once, even if posted keys arrive asynchronously.
source="com.apple.inputmethod.Korean.2SetKorean"
local title, switches, pending = "Cursor", 0, 0
hs.window = {focusedWindow=function()
    return {application=function() return {title=function() return title end} end}
end}
hs.keycodes.currentSourceID = function(id)
    if id then switches=switches+1 source=id end
    return source
end
hs.eventtap.keyStroke = function() pending=pending+1 end
local ctrlTap
hs.eventtap.new = function(_, cb) ctrlTap=watcher(cb) return ctrlTap end
require("modules.switch_inputsource_to_ABC_when_enter_vim_normal_mode")
local function controlC(flags, code, repeatValue)
    local e = event.newKeyEvent(flags or {ctrl=true},code or 8,true)
    e:setProperty(3, repeatValue or 0)
    local consumed, injected = ctrlTap.callback(e)
    assert(not consumed and not injected)
    assert(pending==0, "Ctrl+C was reposted and can trigger itself again")
end
controlC()
assert(switches==1 and source=="com.apple.keylayout.ABC")
controlC()
source="com.apple.inputmethod.Korean.2SetKorean"
controlC({ctrl=true,shift=true})
controlC({ctrl=true,cmd=true,alt=true,shift=true})
controlC({},8)
controlC(nil,9)
controlC(nil,8,1)
title="Finder"
controlC()
assert(switches==1 and ctrlTap.enabled)
print("Ctrl+C pass-through tests passed")

local originalNew = event.newKeyEvent
event.newKeyEvent = function(flags, code, down)
    local e = originalNew(flags, code, down)
    function e:setFlags(mods)
        self.getFlags = function() return mods end
        return self
    end
    return e
end
local arrows = require("modules.fn_vim_arrows")
local function arrowKey(code, down, flags, repeated)
    local e = event.newKeyEvent(flags, code, down)
    if repeated then e:setProperty(3,1) end
    local taken, out = arrows.callback(e)
    if not taken then return nil end
    return out[1]
end
for code, direction in pairs({[4]="left",[38]="down",[40]="up",[37]="right"}) do
    assert(not arrowKey(code,true,{}))
    assert(not arrowKey(code,false,{fn=true}))
    local press = arrowKey(code,true,{fn=true,shift=true,alt=true})
    assert(press:getKeyCode()==direction and press:getType()==1)
    assert(press:getFlags().shift and press:getFlags().alt and not press:getFlags().fn)
    local rep = arrowKey(code,true,{},true)
    assert(rep:getKeyCode()==direction and rep:getProperty(3)==1)
    local up = arrowKey(code,false,{})
    assert(up:getKeyCode()==direction and up:getType()==2)
end
assert(not arrowKey(0,true,{fn=true}))
print("Fn Vim arrow tests passed")
