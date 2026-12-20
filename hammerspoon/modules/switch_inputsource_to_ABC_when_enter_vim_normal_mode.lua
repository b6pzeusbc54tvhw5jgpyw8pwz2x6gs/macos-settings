local event = hs.eventtap.event
local abc = "com.apple.keylayout.ABC"
local supported = {
    iTerm2 = true, Code = true, ["IntelliJ IDEA"] = true,
    Obsidian = true, Cursor = true,
}

-- Reposting Ctrl+C can trigger the same binding again after it is re-enabled.
-- Observe the original key-down and always let it continue to the app.
return hs.eventtap.new({event.types.keyDown}, function(e)
    if e:getKeyCode() ~= 8 then return false end -- physical C
    local flags = e:getFlags()
    if not flags.ctrl or flags.cmd or flags.alt or flags.shift or flags.fn
        or (capsHyper and capsHyper.held)
        or e:getProperty(event.properties.keyboardEventAutorepeat) ~= 0 then
        return false
    end

    local win = hs.window.focusedWindow()
    local app = win and win:application()
    if app and supported[app:title()] and hs.keycodes.currentSourceID() ~= abc then
        hs.keycodes.currentSourceID(abc)
    end
    return false
end):start()
