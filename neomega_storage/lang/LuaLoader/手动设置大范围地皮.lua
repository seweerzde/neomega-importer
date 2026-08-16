-- ORIG_VERSION_HASH: e44b24b6cb005a007078a616f954749c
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
local db = omega.storage.get_kv_db(config["数据文件名"])

local function set_territory_owner(grid_x, grid_z, player_name, info)
    db:set(("territory_owner:x=%s;z=%s"):format(grid_x, grid_z), player_name)
    db:set(("territory_info:x=%s;z=%s"):format(grid_x, grid_z), info)
end

cbs = {}
local canvas = nil
local user_to_response = ""
local flip = false
local progress_poller = nil

local mux_poller = omega.listen.make_mux_poller()
cbs[omega.cmds.resp] = function(event)
    event.cb(event.output)
end
cbs[omega.players.resp] = function(event)
    event.cb(event.output)
end

local function on_known(player, player_name, position, target_tag_name, size)
    print(("玩家 %s 的位置是 %s %s %s, %s"):format(player_name, position.x, position.y, position.z, size))
    local start_x = math.floor(position.x - size / 2)
    local start_z = math.floor(position.z - size / 2)
    position.y = math.floor(position.y)
    local end_x = math.floor(position.x + size / 2)
    local end_z = math.floor(position.z + size / 2)
    local margin = 48
    local grid_start_x = math.floor((start_x + margin) / 16) * 16
    local grid_start_z = math.floor((start_z + margin) / 16) * 16
    local x_points = {}
    local z_points = {}

    local last_x = grid_start_x - margin * 3
    local left_effect_start = last_x + margin
    if left_effect_start < start_x then left_effect_start = start_x end
    for x = grid_start_x, end_x, margin do
        if left_effect_start == x then
            if x + margin > end_x then
                x_points[#x_points + 1] = x
                left_effect_start = x + margin
            end
        else
            x_points[#x_points + 1] = x
            left_effect_start = x + margin
        end
    end

    local last_z = grid_start_z - margin * 3
    local left_effect_start = last_z + margin
    if left_effect_start < start_z then left_effect_start = start_z end
    for z = grid_start_z, end_z, margin do
        if left_effect_start == z then
            if z + margin > end_z then
                z_points[#z_points + 1] = z
                left_effect_start = z + margin
            end
        else
            z_points[#z_points + 1] = z
            left_effect_start = z + margin
        end
    end
    canvas = omega.structures.new_canvas()
    for _, x_pos in ipairs(x_points) do
        for _, z_pos in ipairs(z_points) do
            local info = json.encode({
                x = x_pos,
                z = z_pos,
                y = position.y,
                size = margin,
                owner = target_tag_name,
            })
            set_territory_owner(x_pos, z_pos, target_tag_name, info)
            canvas:place_block(
                { x = x_pos, y = position.y, z = z_pos },
                "redstone_block", -- command_block/repeating_command_block/chain_command_block
                "0"
            )
            canvas:place_command_block(
                { x = x_pos, y = position.y - 1, z = z_pos },
                "repeating_command_block", -- command_block/repeating_command_block/chain_command_block
                "0",                       -- 方块朝向 0-11
                true,                      -- 是否需要红石
                false,                     -- 是否有条件
                ("title @a[x=%s,y=0,z=%s,dx=%s,dy=320,dz=%s,tag=!雪球菜单] actionbar 这里是 %s 的领地"):format(
                    start_x, start_z,
                    size, size,
                    target_tag_name),
                ("%s 的领地"):format(target_tag_name), -- 命令方块的名称
                40, -- 命令方块的延迟
                true, -- 是否需要输出命令方块的输出
                true -- execute on first tick
            )
            canvas:place_command_block(
                { x = x_pos, y = position.y - 2, z = z_pos },
                "chain_command_block", -- command_block/repeating_command_block/chain_command_block
                "0",                   -- 方块朝向 0-11
                false,                 -- 是否需要红石
                false,                 -- 是否有条件
                ("tp @a[x=%s,y=0,z=%s,dx=%s,dy=320,dz=%s,tag=!%s] %s %s %s"):format(
                    start_x, start_z,
                    size, size,
                    target_tag_name, start_x - 1, position.y + 3, start_z - 1),
                ("将无关人员tp出 %s 的领地"):format(target_tag_name), -- 命令方块的名称
                0, -- 命令方块的延迟
                true, -- 是否需要输出命令方块的输出
                true -- execute on first tick
            )
        end
    end
    user_to_response = player_name
    progress_poller = omega.builder.build(
        canvas,                 -- 需要被导入的建筑
        canvas:get_start_pos(), --被导入的建筑的起始位置
        canvas:get_end_pos(),   --被导入建筑的结束位置
        canvas:get_start_pos(), --导入到的位置(租赁服中)
        100,                    -- 导入速度
        false,                  -- 增量构建(false)
        false,                  -- 强制使用block state(false),注：即时这里设置false，如果struceture中use_block_state为true，也会使用block state
        false,                  -- 是否忽略nbt方块(false)
        false,                  --导入时清除目标位置的方块(false)
        false,                  --导入时清理掉落物(false)，注: 清理范围为整个租赁服，不止是导入的建筑范围
        false,                  --导入时回退跃点(false)
        0                       --起始跃点
    )
    omega.cmds.send_wo_cmd("gamerule commandblocksenabled false")
    mux_poller:poll(progress_poller)
end

local function on_progress(progress)
    print(("progress: %s/%s"):format(progress.current, progress.total))
    if progress.total == progress.current then
        flip = not flip
        if flip then
            progress_poller = omega.builder.build(
                canvas,                 -- 需要被导入的建筑
                canvas:get_start_pos(), --被导入的建筑的起始位置
                canvas:get_end_pos(),   --被导入建筑的结束位置
                canvas:get_start_pos(), --导入到的位置(租赁服中)
                100,                    -- 导入速度
                false,                  -- 增量构建(false)
                false,                  -- 强制使用block state(false),注：即时这里设置false，如果struceture中use_block_state为true，也会使用block state
                false,                  -- 是否忽略nbt方块(false)
                false,                  --导入时清除目标位置的方块(false)
                false,                  --导入时清理掉落物(false)，注: 清理范围为整个租赁服，不止是导入的建筑范围
                false,                  --导入时回退跃点(false)
                0                       --起始跃点
            )
            mux_poller:poll(progress_poller)
        else
            omega.cmds.send_wo_cmd("gamerule commandblocksenabled true")
            print("导入完成,已尝试启用命令块,请进行检查")
            omega.players.say_to(user_to_response, "导入/设置完成,已尝试启用命令块,请进行检查")
        end
    else
    end
end


local menu_poller = omega.menu.add_game_menu_entry({
    triggers = triggers,
    argument_hint = "[范围]",
    usage = "手动设置大范围地皮",
})


local function ask_target_player(ask, player, player_name, player_pos, size)
    player:say("请输入目标tag")
    ask(function(resp)
        local target_tag_name = resp
        if target_tag_name == nil then
            player:say("请输入目标tag")
            ask_target_player(ask, player, player_name, player_pos, size)
            return
        end
        on_known(player, player_name, player_pos, target_tag_name, size)
    end)
end

local function ask_size(ask, player, player_name, player_pos)
    player:say("请输入范围")
    ask(function(resp)
        local size = tonumber(resp)
        if size == nil then
            player:say("请输入范围")
            ask_size(ask, player, player_name, player_pos)
            return
        end
        ask_target_player(ask, player, player_name, player_pos, size)
    end)
end

cbs[menu_poller] = function(chat)
    local player, found = omega.players.get_player_by_name(chat.name)
    if not found then return end
    local player_name = chat.name
    local ask = function(on_resp)
        omega.players.intercept_just_next_input(chat.name, function(chat) on_resp(chat.msg[1]) end)
    end
    omega.cmds.send_ws_cmd_with_resp(("querytarget %s"):format(player_name), function(resp_packet)
        local resp = ud2lua(resp_packet:user_data())
        local data = json.decode(json.decode(resp.DataSet)["details"])
        if #data == 0 then return end
        local x, y, z = data[1].position.x, data[1].position.y, data[1].position.z
        local size = tonumber(chat.msg[1])
        if size == nil then
            ask_size(ask, player, player_name, { x = x, y = y, z = z })
            return
        end
        local target_tag_name = chat.msg[2]
        if target_tag_name == nil then
            ask_target_player(ask, player, player_name, { x = x, y = y, z = z }, size)
            return
        end
        on_known(player, player_name, { x = x, y = y, z = z }, target_tag_name, size)
    end)
end

for k, _ in pairs(cbs) do
    mux_poller:poll(k)
end
while mux_poller:block_has_next() do
    local event = mux_poller:block_get_next()
    if event.type == mux_poller.event_after then
        event.data()
    elseif event.type == progress_poller then
        on_progress(event.data)
    else
        local cb = cbs[event.type]
        cb(event.data)
    end
end
