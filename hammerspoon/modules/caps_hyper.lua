-- Caps Lock -> F18 -> Hyper. Change flags on each event so no synthetic
-- modifier can stay down if Hammerspoon exits or reloads.
local event = hs.eventtap.event
local types = event.types
local mask = event.rawFlagMasks
local hyper = mask.command | mask.control | mask.alternate | mask.shift
local f18 = hs.keycodes.map.f18
local repeatKey = event.properties.keyboardEventAutorepeat
local english = "com.apple.keylayout.ABC"
local korean = "com.apple.inputmethod.Korean.2SetKorean"
local space = hs.keycodes.map.space
local H = { held = false }
capsHyper = H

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
                local target = hs.keycodes.currentSourceID() == korean and english or korean
                hs.keycodes.currentSourceID(target)
                return true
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
