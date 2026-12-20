require('modules.caps_hyper')
require('modules.tab_numpad')
require('modules.fn_vim_arrows')
require('modules.windowfilter_guard') -- 반드시 window.filter 사용 모듈보다 먼저
-- require('modules.inputsource_aurora')
-- require('modules.korean_alert_on_focus')
require('modules.switch_inputsource_to_ABC_when_enter_vim_normal_mode')
-- require('modules.window_count_alert')
require('modules.switch_to_abc_on_iterm2')
-- require('modules.show_inputsource_flag')
-- require('modules.hyper_key_overlay')

-- WoW 기능키 전환. 기존 프로필 방식을 쓰려면 wow.start("karabiner")로 변경
local wow = require("modules.worldofwarcraft")
wow.start()

-- Typeless 버튼 좌표를 준비한 경우에만 활성화
-- require("modules.wow_typeless_chat")

-- hs.hotkey.bind({"cmd"}, "k", function()
--     local currentPos = hs.mouse.getAbsolutePosition()
--     local newPos = {x = currentPos.x, y = currentPos.y + 64}
--     hs.mouse.setAbsolutePosition(newPos)
--     hs.eventtap.leftClick(newPos)
-- end)

-- hs.hotkey.bind({"cmd"}, "i", function()
--     local currentPos = hs.mouse.getAbsolutePosition()
--     local newPos = {x = currentPos.x, y = currentPos.y - 64}
--     hs.mouse.setAbsolutePosition(newPos)
--     hs.eventtap.leftClick(newPos)
-- end)
