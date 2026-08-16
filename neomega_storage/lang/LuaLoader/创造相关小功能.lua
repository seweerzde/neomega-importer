-- ORIG_VERSION_HASH: 4606001d306ca3a7ea618bbe50d56da1
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
--- @type Coromega
local coromega = require("coromega").from(omega)
local print = function (...)
    coromega:info_out(...)
end
local cmds = omega.cmds
local players = omega.players
local cmds_resp = cmds.resp

local mux_poller = omega.listen.new_mux_poller()
local cbs = {}

cbs[omega.menu.add_game_menu_entry({
    triggers = { "疾跑开", "启用疾跑" },
    argument_hint = "",
    usage = "启用疾跑效果",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("effect %s speed 1000000 255"):format(chat.name))
end
cbs[omega.menu.add_game_menu_entry({
    triggers = { "疾跑关", "关闭疾跑" },
    argument_hint = "",
    usage = "关闭疾跑效果",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("effect %s speed 0 0"):format(chat.name))
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "隐身开", "启用隐身" },
    argument_hint = "",
    usage = "启用隐身效果",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("effect %s invisibility 1000000 255"):format(chat.name))
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "隐身关", "关闭隐身" },
    argument_hint = "",
    usage = "关闭隐身效果",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("effect %s invisibility 0 0"):format(chat.name))
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "清理掉落物" },
    argument_hint = "",
    usage = "清理掉落物",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("tp @e[type=item] 0 -100 0"):format(chat.name))
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "切换创造模式", "创造模式", "创造" },
    argument_hint = "",
    usage = "切换创造模式",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("gamemode c %s"):format(chat.name))
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "切换生存模式", "生存模式", "生存" },
    argument_hint = "",
    usage = "切换生存模式",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("gamemode s %s"):format(chat.name))
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "切换冒险模式", "冒险模式", "冒险" },
    argument_hint = "",
    usage = "切换冒险模式",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    omega.cmds.send_wo_cmd(("gamemode a %s"):format(chat.name))
end

local last_mode = {}
cbs[omega.menu.add_game_menu_entry({
    triggers = { "切换模式" },
    argument_hint = "",
    usage = "切换模式",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    local player_name = chat.name
    if last_mode[player_name] == "s" then
        omega.cmds.send_wo_cmd(("gamemode c %s"):format(player_name))
        last_mode[player_name] = "c"
    else
        omega.cmds.send_wo_cmd(("gamemode s %s"):format(player_name))
        last_mode[player_name] = "s"
    end
end

cbs[omega.menu.add_game_menu_entry({
    triggers = { "tp", "传送" },
    argument_hint = "",
    usage = "传送到别的玩家处",
})] = function(chat)
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    local target_player = chat.msg[1]
    if target_player ~= nil and target_player ~= "" then
        cmds.send_ws_cmd(("tp %s %s"):format(chat.name, target_player))
    else
        local player, find = players.get_player_by_name(chat.name)
        if find then
            local replacements = {}
            local exist_players = players.get_all_online_players()
            player:say("你想传送到哪个玩家处？")
            for i, candidate in ipairs(exist_players) do
                local candidate_name, _ = candidate:get_name()
                replacements[("%s"):format(i)] = candidate_name
                player:say(("%s: %s"):format(i, candidate_name))
            end
            player:say("请输入玩家名或序号")
            player:intercept_just_next_input(function(event)
                local target_player = event.msg[1]
                if target_player ~= nil and target_player ~= "" then
                    if replacements[target_player] ~= nil then
                        target_player = replacements[target_player]
                    end
                    cmds.send_ws_cmd(("tp %s %s"):format(chat.name, target_player))
                end
            end)
        end
    end
end

cbs[players.resp] = function(event)
    event.cb(event.output)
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
