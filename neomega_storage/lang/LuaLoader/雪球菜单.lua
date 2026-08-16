-- ORIG_VERSION_HASH: 847a5fe6ac09b70e8f1e11a3c159eb51
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
--- @type Coromega
local coromega = require("coromega").from(omega)
local print = function(...)
    coromega:info_out(...)
end
local json = require("json")
local config = ud2lua(omega.config:user_data())
local head_up_commandblock_name = config["玩家抬头命令块名"]
local head_down_commandblock_name = config["玩家低头命令块名"]
local permission_check_list = config["除OP权限外其他权限检查依据"]
local menu_organization = config["菜单组织结构和权限选项"]
omega.cmds.send_ws_cmd("tag @s add omega_bot")
local root_menu = {}
local function entry_from_config(config)
    local entry = {
        fn_name = config["功能"]
    }
    return entry
end
local function menu_from_config(config)
    local entries = {}
    for _, item in pairs(config) do
        local entry = {}
        if item["类型"] == "子菜单" then
            entry = menu_from_config(item["子菜单"])
            entry.type = "menu"
        else
            entry = entry_from_config(item)
            entry.type = "entry"
        end
        entry.permission = item["权限要求"]
        if entry.permission == nil then
            entry.permission = {}
        end
        entry.disp = item["显示"]
        entries[#entries + 1] = entry
    end
    return {
        entries = entries,
    }
end
root_menu = menu_from_config(menu_organization)


cbs = {}
local mux_poller = omega.listen.make_mux_poller()
local blinkings = {}

local player_permission = {}
cbs[omega.players.resp] = function(event)
    event.cb(event.output)
end
function check_player_permission_by_check_list(player, known_permission, residual_check_list, after_finish_cb)
    print(("check_player_permission_by_check_list %s: %s %s"):format(player:get_name()[1], json.encode(known_permission),
        json.encode(residual_check_list)))
    if residual_check_list == nil then
        residual_check_list = {}
    end
    if #residual_check_list == 0 then
        after_finish_cb(known_permission)
        return
    end
    local permission_to_check = residual_check_list[1]
    local permission_name = permission_to_check["权限名"]
    local permission_selector = permission_to_check["选择器"]
    -- print(("check %s: %s"):format(permission_name, permission_selector))
    residual_check_list = { unpack(residual_check_list, 2) }
    player:check_condition(permission_selector,
        function(has_permission)
            known_permission[permission_name] = has_permission
            check_player_permission_by_check_list(player, known_permission, residual_check_list, after_finish_cb)
        end
    )
end

local function blink_player(player, blink_content)
    if blink_content.disp == nil then return end
    player:action_bar(blink_content.disp)
end

local function blink()
    local players = omega.players.get_all_online_players()
    local players_by_name = {}
    for _, player in pairs(players) do
        local player_name, _ = player:get_name()
        players_by_name[player_name] = player
    end
    for player_name, _ in pairs(blinkings) do
        if not players_by_name[player_name] then
            blinkings[player_name] = nil
        else
            blink_player(players_by_name[player_name], blinkings[player_name])
        end
    end
end


local function update_menu_content(player_name, player, permission, blink_content)
    if blink_content.disp == nil then
        blink_content.menu = root_menu
        blink_content.selection = 1
        omega.cmds.send_ws_cmd(("tag %s add 雪球菜单"):format(player_name))
    else
        blink_content.selection = blink_content.selection + 1
    end
    blink_content.disp = "示例雪球菜单\n"
    local selectable = {}
    for _, entry in pairs(blink_content.menu.entries) do
        local permission_requirement = entry.permission
        local has_permission = true
        for permission_name, _ in pairs(permission_requirement) do
            if not permission[permission_name] then
                has_permission = false
                break
            end
        end
        if has_permission then
            selectable[#selectable + 1] = entry
        end
    end
    if blink_content.selection > #selectable then
        blink_content.selection = 1
    end
    for i, entry in pairs(selectable) do
        local disp = entry.disp
        if i == blink_content.selection then
            disp = "§a=> " .. disp .. "§r"
            blink_content.selection_entry = entry
        end
        blink_content.disp = blink_content.disp .. disp .. "\n"
    end
    blinkings[player_name] = blink_content
    blink()
end

local function on_snow_ball(player_name)
    local permission = player_permission[player_name]
    local blink_content = blinkings[player_name]
    if not blink_content then
        blinkings[player_name] = {}
    end
    local player, found = omega.players.get_player_by_name(player_name)
    if not found then return end
    if not permission then
        local is_op, known = player:is_op()
        if not known then return end
        permission = { op = is_op }
        check_player_permission_by_check_list(player, permission, permission_check_list, function(permission)
            player_permission[player_name] = permission
            update_menu_content(player_name, player, permission, blinkings[player_name])
        end)
    else
        update_menu_content(player_name, player, permission, blinkings[player_name])
    end
end

local last_mode = {}
local last_speed = {}
local functions = {
    return_home = function(player_name, player, permission)
        omega.cmds.send_wo_cmd(("tp %s 10000, 100,10240"):format(player_name))
    end,
    go_to_survival_area = function(player_name, player, permission)
        omega.cmds.send_wo_cmd(("tp %s 10000, 100,11240"):format(player_name))
    end,
    change_mode = function(player_name, player, permission)
        if permission["op"] or permission["创造特权"] then
            if last_mode[player_name] == "s" then
                omega.cmds.send_wo_cmd(("gamemode c %s"):format(player_name))
                last_mode[player_name] = "c"
            else
                omega.cmds.send_wo_cmd(("gamemode s %s"):format(player_name))
                last_mode[player_name] = "s"
            end
        else
            if last_mode[player_name] == "a" then
                omega.cmds.send_wo_cmd(("gamemode s %s"):format(player_name))
                last_mode[player_name] = "s"
            else
                omega.cmds.send_wo_cmd(("gamemode a %s"):format(player_name))
                last_mode[player_name] = "a"
            end
        end
    end,
    speed = function(player_name, player, permission)
        if (not last_speed[player_name]) or (omega.system.now() - last_speed[player_name] > 1000000) then
            print("give effect")
            omega.cmds.send_wo_cmd(("effect %s speed 1000000 255"):format(player_name))
            last_speed[player_name] = omega.system.now()
        else
            print("clear effect")
            omega.cmds.send_wo_cmd(("effect %s speed 0 0"):format(player_name))
            last_speed[player_name] = 0
        end
    end,
    night_vision = function(player_name, player, permission)
        if (not last_speed[player_name]) or (omega.system.now() - last_speed[player_name] > 1000000) then
            print("give effect")
            omega.cmds.send_wo_cmd(("effect %s night_vision 1000000 255"):format(player_name))
            last_speed[player_name] = omega.system.now()
        else
            print("clear effect")
            omega.cmds.send_wo_cmd(("effect %s night_vision 0 0"):format(player_name))
            last_speed[player_name] = 0
        end
    end,
    enable_command_block = function(player_name, player, permission)
        omega.cmds.send_wo_cmd(("gamerule commandblocksenabled true"))
    end,
    disable_command_block = function(player_name, player, permission)
        omega.cmds.send_wo_cmd(("gamerule commandblocksenabled false"))
    end,
}

local function do_function(player_name, player, fn_name, permission)
    functions[fn_name](player_name, player, permission)
end

local function on_select(player_name)
    local player, found = omega.players.get_player_by_name(player_name)
    local permission = player_permission[player_name]
    if not found then return end
    local blinking_content = blinkings[player_name]
    local selection_entry = blinking_content.selection_entry
    if selection_entry == nil then return end
    if selection_entry.type == "entry" then
        blinkings[player_name] = nil
        omega.players.action_bar_to(player_name, "§a已选择: " .. selection_entry.disp .. "§r")
        omega.cmds.send_ws_cmd(("tag %s remove 雪球菜单"):format(player_name))
        do_function(player_name, player, selection_entry.fn_name, permission)
    else
        blinking_content.menu = selection_entry
        blinking_content.selection = 0
        update_menu_content(player_name, player, permission, blinking_content)
    end
end

cbs[mux_poller:event_interval(2.0, nil)] = blink

cbs[omega.players.make_specific_command_block_tell_poller(head_up_commandblock_name)] = function(chat)
    local players = chat.msg
    for i, player in pairs(players) do
        players[i] = string.gsub(player, ",$", "")
    end
    for _, player in pairs(players) do
        if blinkings[player] then
            omega.cmds.send_wo_cmd(("execute as %s at @s run tp @s ~~~~ 0"):format(player))
            on_select(player)
        end
    end
end

cbs[omega.players.make_specific_command_block_tell_poller(head_down_commandblock_name)] = function(chat)
    local players = chat.msg
    for i, player in pairs(players) do
        players[i] = string.gsub(player, ",$", "")
    end
    for _, player in pairs(players) do
        if blinkings[player] then
            blinkings[player] = nil
            omega.cmds.send_wo_cmd(("execute as %s at @s run tp @s ~~~~ 0"):format(player))
            omega.cmds.send_ws_cmd(("tag %s remove 雪球菜单"):format(player_name))
            omega.players.action_bar_to(player, "§c已取消§r")
        end
    end
end

cbs[omega.players.make_specific_item_msg_poller("雪球")] = function(chat)
    omega.cmds.send_ws_cmd("kill @e[type=snowball]")
    local player = chat.msg[1]
    if not player then
        return
    end
    on_snow_ball(player)
end

cbs[omega.players.make_player_change_poller()] = function(change)
    local player, action = change.player, change.action
    local name, found = player:get_username()
    if not player then
        return
    end
    if action == "exist" then
        mux_poller:event_after(4.0, function()
            omega.cmds.send_ws_cmd(("tag %s remove 雪球菜单"):format(name))
        end)
    end
end

for k, _ in pairs(cbs) do
    mux_poller:poll(k)
end
while mux_poller:block_has_next() do
    local event = mux_poller:block_get_next()
    if event.type == mux_poller.event_after then
        event.data()
    else
        local cb = cbs[event.type]
        cb(event.data)
    end
end
