local module = {}
local WOW_BUNDLE_ID = "com.blizzard.worldofwarcraft"
local watcher = hs.application.watcher
local event = hs.eventtap.event
local types = event.types

-- Magic Keyboard에서 확인한 미디어 키와 일반 키 이벤트
local media = {
    BRIGHTNESS_DOWN = "f1", BRIGHTNESS_UP = "f2",
    REWIND = "f7", PREVIOUS = "f7", PLAY = "f8", FAST = "f9", NEXT = "f9",
    MUTE = "f10", SOUND_DOWN = "f11", SOUND_UP = "f12",
}
local special = {
    [160] = "f3", -- Mission Control
    [129] = "f4", -- Spotlight
    [176] = "f5", -- 받아쓰기
    [178] = "f6", -- 집중 모드
}

local held = {}
local function remap(e)
    local key, down
    if e:getType() == types.systemDefined then
        local k = e:systemKey()
        if not k then return false end
        key, down = media[k.key], k.down
    else
        key, down = special[e:getKeyCode()], e:getType() == types.keyDown
    end
    -- 이미 표준 F키인 이벤트와 포커스 전환 전부터 눌린 키의 해제는 통과시킨다.
    if not key or (not down and not held[key]) then return false end
    local flags = e:getFlags()
    flags.fn = nil
    held[key] = down or nil
    event.newKeyEvent({}, key, down):setFlags(flags):post()
    return true
end

local tap = hs.eventtap.new({types.systemDefined, types.keyDown, types.keyUp}, remap)
local function stopKeys()
    tap:stop()
    for key in pairs(held) do
        event.newKeyEvent({}, key, false):post()
    end
    held = {}
end

-- 기존 프로필 방식은 명시적으로 선택했을 때만 실행한다.
local cli = '"/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"'
local mode, active
local function setActive(value)
    if active == value then return end
    if mode == "karabiner" then
        local profile = value and "wow" or "Default profile"
        local _, ok = hs.execute(cli .. ' --select-profile "' .. profile .. '"')
        if not ok then
            print("Karabiner profile switch failed: " .. profile)
            return
        end
    elseif value then
        tap:start()
    else
        stopKeys()
    end
    active = value
end

local function isWoW(app)
    return app ~= nil and app:bundleID() == WOW_BUNDLE_ID
end

local appWatcher = watcher.new(function(_, kind, app)
    if kind == watcher.activated then
        setActive(isWoW(app))
    elseif (kind == watcher.deactivated or kind == watcher.terminated) and isWoW(app) then
        setActive(false)
    end
end)

function module.stop()
    if not mode then return end
    appWatcher:stop()
    setActive(false)
    mode, active = nil, nil
end

function module.start(backend)
    backend = backend or "eventtap"
    assert(backend == "eventtap" or backend == "karabiner", "Unknown WoW backend")
    if mode == backend then return end
    module.stop()
    mode = backend
    appWatcher:start()
    setActive(isWoW(hs.application.frontmostApplication()))
end

return module
