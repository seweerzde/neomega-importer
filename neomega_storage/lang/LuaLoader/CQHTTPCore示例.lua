-- ORIG_VERSION_HASH: 35b41564b9a321aa894be40e1524d6d1
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
-- © 2024 Yeah Plugins
-- Authors: Yeah (耶)
-- QQ: 1246517085 (Yeah)
-- QQ Group: 870300327
-- Thank you for your use

local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)
local cqhttp = require("qq_extend_lib").run(coromega)
-- 如果你需要调试请将下面一段解除注释，关于调试的方法请参考文档
-- local dbg = require('emmy_core')
-- dbg.tcpConnect('localhost', 9966)
-- print("waiting...")
-- for i=1,1000 do -- 调试器需要一些时间来建立连接并交换所有信息
--     -- 如果始终无法命中断点，你可以尝试将 1000 改的更大
--     print(".")
-- end
-- print("end")

-- 注册 cqhttp 菜单
cqhttp:add_cqhttp_menu({
    triggers = { "复读" },
    argument_hint = "[无]",
    usage = "复读"
}, function(player, chat)
    -- 就像 Coromega 的 CorePlayer 一样使用
    player:say(chat.r_msg:gsub("^复读", ""))
    player:say(json.encode(chat))
    -- 需要启用 cqhttp 扩展功能
    local OneBotV11 = cqhttp.extension -- OneBotV11 的操作
    OneBotV11:delete_msg({ message_id = player:say("😋") }) -- 撤回消息
end)
coromega:run()
