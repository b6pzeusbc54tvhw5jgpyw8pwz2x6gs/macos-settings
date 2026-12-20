-- Physical H/J/K/L work in both ABC and Korean layouts.
local event = hs.eventtap.event
local types = event.types
local repeatKey = event.properties.keyboardEventAutorepeat
local arrows = { [4]="left", [38]="down", [40]="up", [37]="right" }
local held = {}

local function handle(e)
    local kind = e:getType()
    if kind ~= types.keyDown and kind ~= types.keyUp then
        held = {}
        return false
    end
    local code = e:getKeyCode()
    local arrow = arrows[code]
    if not arrow then return false end

    local down = kind == types.keyDown
    local repeated = down and e:getProperty(repeatKey) ~= 0
    local flags = e:getFlags()
    -- Pair repeats and key-up with the original press, even if Fn was released.
    if down and not repeated then held[code] = flags.fn end
    if not held[code] then return false end
    if not down then held[code] = nil end

    flags.fn = nil
    local out = event.newKeyEvent({}, arrow, down):setFlags(flags)
    if repeated then out:setProperty(repeatKey, 1) end
    return true, {out}
end

return hs.eventtap.new({types.keyDown, types.keyUp}, handle):start()
