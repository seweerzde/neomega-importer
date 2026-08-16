-- ORIG_VERSION_HASH: a090df6616d0ca5a1ed81fe5cfe6e8d5
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)
local print = function (...)
    coromega:info_out(...)
end

local start_x = coromega.config["仓库区域"]["起点X"]
local start_z = coromega.config["仓库区域"]["起点Z"]
local end_x = coromega.config["仓库区域"]["终点X"]
local end_z = coromega.config["仓库区域"]["终点Z"]

local hop_size = 16 * 2

local aligned_x_start = math.floor(start_x / hop_size) * hop_size
local aligned_z_start = math.floor(start_z / hop_size) * hop_size

local silo_count_x = math.floor((((end_x - aligned_x_start) / hop_size)))
local silo_count_z = math.floor((((end_x - aligned_x_start) / hop_size)))
print(("仓库数量: %s x %s"):format(silo_count_x, silo_count_z))

local db = coromega:key_value_db("仓库记录")
local current_index = db:get("#当前分配序号")
if not current_index then
    db:set("#当前分配序号", 1)
end

local function make_silo(block_x, block_z)
    coromega:send_wo_cmd(("fill %s -64 %s %s -49 %s %s"):format(
        block_x, block_z, block_x + 15,
        block_z + 15, "barrier"))
    coromega:send_wo_cmd(("fill %s -63 %s %s -54 %s %s"):format(
        block_x + 1, block_z + 1, block_x + 14,
        block_z + 14, "quartz_block"))
    coromega:send_wo_cmd(("fill %s -62 %s %s -55 %s %s"):format(
        block_x + 2, block_z + 2, block_x + 13,
        block_z + 13, "stained_glass 0"))
    coromega:send_wo_cmd(("fill %s -60 %s %s -56 %s %s"):format(
        block_x + 3, block_z + 3, block_x + 12,
        block_z + 12, "air 0"))
    coromega:send_wo_cmd(("fill %s -61 %s %s -61 %s %s"):format(
        block_x + 3, block_z + 3, block_x + 12,
        block_z + 12, "carpet 3"))
    coromega:send_wo_cmd(("fill %s -58 %s %s -58 %s %s"):format(
        block_x + 5, block_z + 5, block_x + 10,
        block_z + 10, "light_block 15"))
end

local function compute_silo_position(index)
    local zi = index % silo_count_z
    local xi = math.floor(index / silo_count_z)
    local x_block = aligned_x_start + xi * hop_size
    local z_block = aligned_z_start + zi * hop_size
    return { x = x_block + 8, y = -61, z = z_block + 8 }
end

local function wait_chunk_ready(block_x, block_z)
    local chunk_ready = false
    coromega:send_ws_cmd(("tp @s %s 320 %s"):format(block_x, block_z))
    while not chunk_ready do
        local result = coromega:send_ws_cmd(("testforblock %s 319 %s air"):format(block_x, block_z), true)
        -- print(json.encode(result))
        if not result.OutputMessages[1].Message:find("outOfWorld") then
            chunk_ready = true
        else
            coromega:sleep(1)
            coromega:send_ws_cmd(("tp @s %s 320 %s"):format(block_x, block_z))
        end
    end
    print(("chunk %s %s ready"):format(block_x, block_z))
end

local function make_silos()
    print(("aligned start %s %s"):format(aligned_x_start, aligned_z_start))
    local aligned_x = aligned_x_start
    local silo_i = 0
    while aligned_x < end_x do
        local x_start = aligned_x
        local x_end = x_start + hop_size
        local aligned_z = aligned_z_start
        while aligned_z < end_z do
            local z_start = aligned_z
            local z_end = aligned_z + hop_size
            silo_i = silo_i + 1
            print(("hop %s %s %s"):format(aligned_x, aligned_z, silo_i))
            -- begin hop block
            local block_x = x_start
            local block_z = z_start
            wait_chunk_ready(block_x, block_z)
            make_silo(block_x, block_z)
            wait_chunk_ready(block_x, block_z)
            make_silo(block_x, block_z)
            -- end hop block
            aligned_z = aligned_z + hop_size
        end
        aligned_x = aligned_x + hop_size
    end
end

coromega:when_called_by_terminal_menu({
    triggers = { "重置仓库" },
    argument_hint = "",
    usage = "重置/生成仓库",
}):start_new(function(input)
    make_silos()
end)

coromega:when_called_by_game_menu({
    triggers = { "检查仓库" },
    argument_hint = "[仓库编号]",
    usage = "前往特定编号的仓库",
}):start_new(function(chat)
    local caller_name = chat.name
    local caller = coromega:get_player_by_name(caller_name)
    local input = chat.msg

    local index = tonumber(input[1])

    while not index do
        index = tonumber(caller:ask("请输入仓库编号: "))
        if not index then
            caller:say("请输入仓库编号")
        end
    end

    local pos = compute_silo_position(index)
    coromega:send_wo_cmd(("tp %s %s %s %s"):format(caller_name, pos.x, pos.y, pos.z))
end)


coromega:when_called_by_game_menu({
    triggers = { "仓库", "回仓库", "去仓库" },
    argument_hint = "",
    usage = "回到你的仓库",
}):start_new(function(chat)
    local caller_name = chat.name
    local caller = coromega:get_player_by_name(caller_name)
    local silo_info = db:get(caller_name)
    if not silo_info then
        local silo_index = db:get("#当前分配序号")
        db:set("#当前分配序号", silo_index + 1)
        local silo_pos = compute_silo_position(silo_index)
        print(("为 %s 分配第 %s 个仓库, 位于 %s %s %s"):format(caller_name, silo_index, silo_pos.x, silo_pos.y, silo_pos.z))
        silo_info = { index = silo_index, pos = silo_pos }
        db:set(caller_name, silo_info)
        caller:say("§l§6正在将你传送到仓库，第一次可能需要较长时间加载")
    end
    coromega:send_wo_cmd(("tp %s %s %s %s"):format(caller_name, silo_info.pos.x, silo_info.pos.y, silo_info.pos.z))
end)

coromega:run()
