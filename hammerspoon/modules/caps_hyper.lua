-- Caps Lock -> F18 -> Hyper. Change flags on each event so no synthetic
-- modifier can stay down if Hammerspoon exits or reloads.
local event = hs.eventtap.event
local types = event.types
local mask = event.rawFlagMasks
local hyper = mask.command | mask.control | mask.alternate | mask.shift
local f18 = hs.keycodes.map.f18
local repeatKey = event.properties.keyboardEventAutorepeat
local space = hs.keycodes.map.space
local H = { held = false }
capsHyper = H

-- macOS shortcut 61 selects the next source in Input menu order.
local function usesDefaultShortcut()
    local prefs = hs.plist.read(os.getenv("HOME") .. "/Library/Preferences/com.apple.symbolichotkeys.plist")
    local shortcut = prefs and prefs.AppleSymbolicHotKeys and prefs.AppleSymbolicHotKeys["61"]
    local params = shortcut and shortcut.value and shortcut.value.parameters
    return shortcut and (shortcut.enabled == true or shortcut.enabled == 1)
        and params and params[2] == space and params[3] == (mask.control | mask.alternate)
end
local nativeSwitch = usesDefaultShortcut()

local function nextSource()
    if nativeSwitch then
        local mods = {"ctrl", "alt"}
        return true, {event.newKeyEvent(mods, space, true), event.newKeyEvent(mods, space, false)}
    end

    -- Don't send a shortcut that may belong to another app.
    local sources, seen = {}, {}
    local current = hs.keycodes.currentSourceID()
    local index = 0
    for _, group in ipairs({hs.keycodes.layouts(true), hs.keycodes.methods(true)}) do
        for _, id in ipairs(group) do
            if not seen[id] then
                seen[id] = true
                table.insert(sources, id)
                if id == current then index = #sources end
            end
        end
    end
    for offset = 1, #sources do
        local id = sources[(index + offset - 1) % #sources + 1]
        if id ~= current and hs.keycodes.currentSourceID(id) then break end
    end
    return true
end

local function setHeld(value)
    H.held = value
    if H.onHeld then H.onHeld(value) end
end

local function clear()
    setHeld(false)
    H.spaceConsumed = false
end

function H.handle(e)
    local kind = e:getType()
    if kind ~= types.keyDown and kind ~= types.keyUp then
        clear()
        return false
    end
    if H.mapped and e:getKeyCode() == f18 then
        if kind == types.keyUp then
            setHeld(false)
        elseif e:getProperty(repeatKey) == 0 then
            setHeld(true)
            H.started = hs.timer.absoluteTime()
        end
        return true
    end
    if e:getKeyCode() == space then
        if kind == types.keyUp then
            local consumed = H.spaceConsumed
            H.spaceConsumed = false
            if consumed then return true end
        elseif e:getProperty(repeatKey) ~= 0 then
            if H.spaceConsumed then return true end
        else
            H.spaceConsumed = false
            local flags = e:getFlags()
            if not H.held and flags.shift and not (flags.cmd or flags.alt or flags.ctrl or flags.fn) then
                H.spaceConsumed = true
                return nextSource()
            end
        end
    end
    if H.held then e:rawFlags(e:rawFlags() | hyper) end
    return false
end

H.tap = hs.eventtap.new({types.keyDown, types.keyUp}, H.handle):start()
H.guard = hs.timer.doEvery(0.25, function()
    if hs.eventtap.isSecureInputEnabled() then
        clear()
    elseif not H.tap:isEnabled() then
        clear()
        H.tap:start()
    elseif H.held and hs.timer.absoluteTime() - H.started > 30e9 then
        clear() -- Bound a missed release after keyboard disconnect.
    end
end)
H.wake = hs.caffeinate.watcher.new(clear):start()
hs.shutdownCallback = function()
    clear()
    H.guard:stop()
    H.tap:stop()
    H.wake:stop()
end

H.mapped = require("modules.caps_mapping").apply()
if not H.mapped then hs.alert.show("Caps Hyper: check hidutil UserKeyMapping") end
return H
