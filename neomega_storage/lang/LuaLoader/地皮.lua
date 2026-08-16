-- ORIG_VERSION_HASH: b880966df8566413e8ca64a4668e7ee9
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
local json = require("json")
local config = ud2lua(omega.config:user_data())
local triggers = config["触发词"]
local currency_name = config["货币名称"]
local pre_territory_price = tonumber(config["地皮价格"])
local grid_start_x = tonumber(config["地皮区域范围"]["起点"]["x"])
local grid_start_z = tonumber(config["地皮区域范围"]["起点"]["z"])
local pre_grid_x = tonumber(config["每个地皮尺寸"]["x"])
local pre_grid_z = tonumber(config["每个地皮尺寸"]["z"])
local grids_in_x = tonumber(config["地皮区域范围"]["每行(x方向)容纳地皮数量"])
local db = omega.storage.get_kv_db(config["数据文件名"])
local function get_territory_owner(grid_x, grid_z)
    return db:get(("territory_owner:x=%s;z=%s"):format(grid_x, grid_z))
end
local function get_territory_y(grid_x, grid_z)
    return tonumber(db:get(("territory_y:x=%s;z=%s"):format(grid_x, grid_z)))
end
local function set_territory_owner(grid_x, grid_z, player_name, y)
    db:set(("territory_owner:x=%s;z=%s"):format(grid_x, grid_z), player_name)
    db:set(("territory_y:x=%s;z=%s"):format(grid_x, grid_z), y)
end
local grid_end_x = grid_start_x + pre_grid_x * grids_in_x

cbs = {}
local mux_poller = omega.listen.make_mux_poller()
cbs[omega.cmds.resp] = function(event)
    event.cb(event.output)
end
cbs[omega.players.resp] = function(event)
    event.cb(event.output)
end

local function place_command_block(pos,
                                   block_type,
                                   facing,
                                   need_redstone,
                                   conditional,
                                   command,
                                   name,
                                   delay,
                                   track_output)
    local builder = omega.builder
    builder.place_command_block(
        pos,
        block_type,    -- command_block/repeating_command_block/chain_command_block
        facing,        -- 方块朝向 0-11
        need_redstone, -- 是否需要红石
        conditional,   -- 是否有条件
        command,       --    命令
        name,          -- 命令方块的名称
        delay,         -- 命令方块的延迟
        track_output,  -- 是否需要输出命令方块的输出
        true           -- execute on first tick
    )
end

local function setup_territory(player, player_name, grid_x, grid_z, y)
    local center_pos = {
        x = grid_x + math.floor(pre_grid_x / 2),
        y = math.floor(y) - 1,
        z = grid_z + math.floor(pre_grid_z / 2)
    }
    omega.cmds.send_wo_cmd(("tp %s %s %s %s"):format(player_name, center_pos.x, center_pos.y + 1, center_pos.z))
    omega.cmds.send_ws_cmd(("tag %s add %s"):format(player_name, player_name))
    place_command_block(
        center_pos,
        "repeating_command_block",
        "0",
        false,
        false,
        ("title @a[x=%s,y=0,z=%s,dx=%s,dy=320,dz=%s,tag=!雪球菜单] actionbar 这里是 %s 的领地"):format(grid_x,
            grid_z, pre_grid_x,
            pre_grid_z, player_name),
        ("%s 的领地"):format(player_name),
        20,
        true
    )
    place_command_block(
        { x = center_pos.x, y = center_pos.y - 1, z = center_pos.z },
        "repeating_command_block",
        "0",
        false,
        false,
        ("tp @a[x=%s,y=0,z=%s,dx=%s,dy=320,dz=%s,tag=!%s] %s %s %s"):format(grid_x, grid_z, pre_grid_x,
            pre_grid_z, player_name, grid_x - 1, y + 3, grid_z - 1),
        ("将无关人员tp出 %s 的领地"):format(player_name),
        20,
        true
    )
    -- omega.cmds.send_wo_cmd(("fill %s %s %s %s %s %s air"):format(center_pos.x, y + 1, center_pos.z, center_pos.x,
    --     320, center_pos.z))
    -- omega.cmds.send_wo_cmd(("fill %s %s %s %s %s %s glass 0"):format(grid_x, y, grid_z, grid_x,
    --     y, grid_z + pre_grid_z))
    -- omega.cmds.send_wo_cmd(("fill %s %s %s %s %s %s glass 0"):format(grid_x, y, grid_z, grid_x + pre_grid_x,
    --     y, grid_z))
    -- omega.cmds.send_wo_cmd(("fill %s %s %s %s %s %s glass 0"):format(grid_x + pre_grid_x, y, grid_z, grid_x +
    --     pre_grid_x, y, grid_z + pre_grid_z))
    -- omega.cmds.send_wo_cmd(("fill %s %s %s %s %s %s glass 0"):format(grid_x, y, grid_z + pre_grid_z, grid_x +
    --     pre_grid_x, y, grid_z + pre_grid_z))
end

local function on_known_position(player, player_name, position)
    if position.x < grid_start_x or position.z < grid_start_z or position.x > grid_end_x then
        player:say(("你的位置不在地皮区域内，无法购买地皮"))
        return
    end
    if position.x > 999900 and position.x < 1000100 and position.z > 999900 and position.z < 1000100 then
        player:say(("请向外移动100格，100格外才可购买地皮"))
        return
    end
    -- fixed to grid
    local grid_x = math.floor((position.x - grid_start_x) / pre_grid_x) * pre_grid_x + grid_start_x
    local grid_z = math.floor((position.z - grid_start_z) / pre_grid_z) * pre_grid_z + grid_start_z
    local owner = get_territory_owner(grid_x, grid_z)
    local tp_cmd = ("tp @s %s %s %s"):format(grid_x + math.floor(pre_grid_x / 2), position.y,
        grid_z + math.floor(pre_grid_z / 2))
    print(tp_cmd)
    if owner ~= "" then
        if owner ~= player_name then
            player:say(("这块地皮已经被 %s 购买了"):format(owner))
            return
        else
            player:say(("尝试修复地皮命令块"):format(owner))
            position.y = get_territory_y(grid_x, grid_z)
            omega.cmds.send_ws_cmd("gamerule commandblocksenabled false")

            omega.cmds.send_ws_cmd(tp_cmd)
            mux_poller:event_after(3.0, function()
                setup_territory(player, player_name, grid_x, grid_z, position.y)
            end)
            mux_poller:event_after(6.0, function()
                omega.cmds.send_ws_cmd("gamerule commandblocksenabled true")
            end)
            mux_poller:event_after(6.0, function()
                player:say("若地皮指令未生效,请在此处再次使用 【设置地皮】 功能，免费")
                player:say("但是，对工作正常的地皮使用该指令很可能导致地皮损坏")
            end)
            return
        end
    else
        position.y = math.floor(position.y)
        set_territory_owner(grid_x, grid_z, player_name, position.y)
        player:say(("你已经成功购买了这块地皮"))
        print(("地皮 %s %s 被 %s 购买"):format(grid_x, grid_z, player_name))
        omega.cmds.send_ws_cmd("gamerule commandblocksenabled false")
        omega.cmds.send_ws_cmd(tp_cmd)
        omega.cmds.send_ws_cmd(("scoreboard players remove %s %s %s"):format(player_name, currency_name,
            pre_territory_price))
        mux_poller:event_after(3.0, function()
            setup_territory(player, player_name, grid_x, grid_z, position.y)
        end)
        mux_poller:event_after(6.0, function()
            omega.cmds.send_ws_cmd("gamerule commandblocksenabled true")
        end)
        mux_poller:event_after(6.0, function()
            player:say("若地皮指令未生效,请在此处再次使用 【设置地皮】 功能，免费")
            player:say("但是，对工作正常的地皮使用该指令很可能导致地皮损坏")
        end)
    end
end

local function on_known_has_money(player, player_name)
    omega.cmds.send_ws_cmd_with_resp(("querytarget %s"):format(player_name), function(resp_packet)
        local resp = ud2lua(resp_packet:user_data())
        local data = json.decode(json.decode(resp.DataSet)["details"])
        if #data == 0 then return end
        local x, y, z = data[1].position.x, data[1].position.y, data[1].position.z
        on_known_position(player, player_name, { x = x, y = y, z = z })
    end)
end

local menu_poller = omega.menu.add_game_menu_entry({
    triggers = triggers,
    argument_hint = "",
    usage = "将所在区域设置为自己的地皮",
})

cbs[menu_poller] = function(chat)
    local player, found = omega.players.get_player_by_name(chat.name)
    if not found then return end
    local player_name = chat.name
    omega.cmds.send_ws_cmd_with_resp(
        ("scoreboard players add %s %s 0"):format(player_name, currency_name),
        function(resp_packet)
            local resp = ud2lua(resp_packet:user_data())
            if resp.SuccessCount == 0 and #resp.OutputMessages == 1 and resp.OutputMessages[1].Message == "commands.scoreboard.objectiveNotFound" then
                player:say(("请提醒服主，地皮组件对应的货币记分板(%s)不存在"):format(currency_name))
            elseif resp.SuccessCount == 1 and #resp.OutputMessages == 1 and #resp.OutputMessages[1].Parameters == 4 then
                local money_left = tonumber(resp.OutputMessages[1].Parameters[4])
                if money_left < pre_territory_price then
                    player:say(("你的 %s 不足，无法购买地皮,需要: %s, 持有 %s"):format(currency_name,
                        pre_territory_price, money_left))
                else
                    on_known_has_money(player, player_name)
                end
            end
        end
    )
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
