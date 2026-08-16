-- ORIG_VERSION_HASH: cf4931cf071e4c0d364324dc00aacd38
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local config = ud2lua(omega.config:user_data())
--- @type Coromega
local coromega = require("coromega").from(omega)
local print = function (...)
    coromega:info_out(...)
end
local cmds = omega.cmds
local cmds_resp = cmds.resp

local mux_poller = omega.listen.new_mux_poller()
local cbs = {}

cbs[omega.menu.add_game_menu_entry({
    triggers = { "启用命令块", "打开命令块" },
    argument_hint = "",
    usage = "启用命令块",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd("gamerule commandblocksenabled true")
end
cbs[omega.menu.add_game_menu_entry({
    triggers = { "禁用命令块", "关闭命令块" },
    argument_hint = "",
    usage = "关闭命令块",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd("gamerule commandblocksenabled false")
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "启用PVP", "打开PVP" },
    argument_hint = "",
    usage = "打开PVP模式",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd("gamerule pvp true")
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "禁用PVP", "关闭PVP" },
    argument_hint = "",
    usage = "关闭PVP模式",
})] = function(chat)
    omega.cmds.send_wo_cmd("gamerule pvp false")
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "应用默认设置" },
    argument_hint = "",
    usage = "应用默认设置组",
})] = function(chat)
    for _, cmd in ipairs(config["默认设置指令组"]) do
        omega.cmds.send_wo_cmd(cmd)
    end
end

cbs[cmds.resp] = function(combined_output_and_cb)
    local resp_packet = combined_output_and_cb.output
    local cb = combined_output_and_cb.cb
    cb(resp_packet)
end

for k, _ in pairs(cbs) do
    mux_poller:poll(k)
end
while mux_poller:block_has_next() do -- 如果有下一个事件
    local event = mux_poller:block_get_next()
    if cbs[event.type] ~= nil then
        cbs[event.type](event.data)
    end
end
