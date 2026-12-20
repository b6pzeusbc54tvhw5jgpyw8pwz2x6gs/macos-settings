-- ANSI physical key codes keep the layout independent of the input source.
local event = hs.eventtap.event
local types = event.types
local props = event.properties
local tab = 48
local replay = 0x544142
local digits = {
    [45]=29, [46]=18, [43]=19, [47]=20, -- N M , . → 0 1 2 3
    [38]=21, [40]=23, [37]=22,          -- J K L   → 4 5 6
    [32]=26, [34]=28, [31]=25,          -- U I O   → 7 8 9
}
local M = {}
local state, started
local pressed = {}

local function reset()
    state, pressed = nil, {}
end

local function plain(e)
    local f = e:getFlags()
    return not (f.cmd or f.alt or f.ctrl or f.shift or f.fn or (capsHyper and capsHyper.held))
end

local function tabPair()
    return event.newKeyEvent({}, tab, true):setProperty(props.eventSourceUserData, replay),
           event.newKeyEvent({}, tab, false):setProperty(props.eventSourceUserData, replay)
end

local function handle(e)
    local kind = e:getType()
    if kind ~= types.keyDown and kind ~= types.keyUp then
        reset()
        return false
    end
    local code = e:getKeyCode()
    local down = kind == types.keyDown
    local repeated = down and e:getProperty(props.keyboardEventAutorepeat) ~= 0

    if code == tab then
        if e:getProperty(props.eventSourceUserData) == replay then return false end
        if repeated then return state ~= nil end
        if down then
            state = nil
            if not plain(e) then return false end
            state, started = "pending", hs.timer.absoluteTime()
            return true
        end
        local previous = state
        state = nil
        if previous == "pending" then return true, {tabPair()} end
        return previous ~= nil
    end

    -- Match the original key-down even when Tab is released first.
    if not down or repeated then
        if not pressed[code] then return false end
        if not down then pressed[code] = nil end
        local out = event.newKeyEvent({}, digits[code], down)
        if repeated then out:setProperty(props.keyboardEventAutorepeat, 1) end
        return true, {out}
    end

    pressed[code] = nil
    if not state then return false end
    if digits[code] and plain(e) then
        state, pressed[code] = "used", true
        return true, {event.newKeyEvent({}, digits[code], true)}
    end
    if state == "pending" then
        -- Preserve Tab before a non-layer key, e.g. when moving between fields.
        state = "used"
        local press, release = tabPair()
        return true, {press, release, e:copy()}
    end
    return false
end

M.tap = hs.eventtap.new({types.keyDown, types.keyUp}, handle):start()
M.guard = hs.timer.doEvery(0.25, function()
    if hs.eventtap.isSecureInputEnabled() then
        reset()
    elseif not M.tap:isEnabled() then
        reset()
        M.tap:start()
    elseif state and hs.timer.absoluteTime() - started > 30e9 then
        state = nil
    end
end)
M.wake = hs.caffeinate.watcher.new(reset):start()
return M
