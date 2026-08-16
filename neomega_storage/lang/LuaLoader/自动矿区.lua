-- ORIG_VERSION_HASH: a099d834a455ebc5683bdb731a44421c
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)
local print = function(...)
    coromega:info_out(...)
end

print("config of 自动矿区:  ", json.encode(coromega.config))

local start_x = coromega.config["起点坐标"][1]
local start_y = coromega.config["起点坐标"][2]
local start_z = coromega.config["起点坐标"][3]
local end_x = coromega.config["终点坐标"][1]
local end_y = coromega.config["终点坐标"][2]
local end_z = coromega.config["终点坐标"][3]

if end_x < start_x then
    local t = start_x
    start_x = end_x
    end_x = t
end
if end_y < start_y then
    local t = start_y
    start_y = end_y
    end_y = t
end
if end_z < start_z then
    local t = start_z
    start_z = end_z
    end_z = t
end
if start_y < -64 then
    start_y = -64
end
if end_y > 320 then
    end_y = 320
end

local basic_filling_blocks = coromega.config["基础填充物"]
local function get_basic_filling_block(y)
    for key, value in ipairs(basic_filling_blocks) do
        if value[2] < y then
            return value[1]
        end
    end
end

local mineral_prob_cumsum = 0
local mineral_probs = coromega.config["矿物概率"]
for key, value in ipairs(mineral_probs) do
    mineral_prob_cumsum = mineral_prob_cumsum + value[2]
end

local hop_size = 16 * 4

local function wait_chunk_ready(block_x, block_z)
    print(("chunk %s %s"):format(block_x, block_z))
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

local function decide_mineral_block(x, y, z)
    local r = math.random()
    if r > mineral_prob_cumsum then
        return
    end
    for key, value in ipairs(mineral_probs) do
        if value[2] > r then
            coromega:send_wo_cmd(value[1]:format(x, y, z))
            return
        else
            r = r - value[2]
        end
    end
end

local function reset_subchunk_blocks(x_start, y_start, z_start, x_end, y_end, z_end)
    if get_basic_filling_block(y_start) == get_basic_filling_block(y_end) then
        coromega:send_wo_cmd(("fill %s %s %s %s %s %s %s"):format(
            x_start, y_start, z_start,
            x_end, y_end, z_end, get_basic_filling_block(y_end)))
    else
        for y = y_start, y_end do
            coromega:send_wo_cmd(("fill %s %s %s %s %s %s %s"):format(
                x_start, y, z_start,
                x_end, y, z_end, get_basic_filling_block(y)))
        end
    end
    for x = x_start, x_end do
        for z = z_start, z_end do
            for y = y_start, y_end do
                decide_mineral_block(x, y, z)
            end
        end
    end
end

local function reset_mining_area_blocks()
    local aligned_x_start = math.floor(start_x / hop_size) * hop_size
    local aligned_z_start = math.floor(start_z / hop_size) * hop_size
    print(("aligned start %s %s"):format(aligned_x_start, aligned_z_start))
    local aligned_x = aligned_x_start
    while aligned_x < end_x do
        local x_start = aligned_x
        local x_end = x_start + hop_size
        local aligned_z = aligned_z_start
        while aligned_z < end_z do
            local z_start = aligned_z
            local z_end = aligned_z + hop_size
            print(("hop %s %s"):format(aligned_x, aligned_z))
            -- begin hop block
            local block_x = x_start
            while block_x < x_end do
                local block_z = z_start
                while block_z < z_end do
                    -- begin chunk block
                    local fill_x_start = block_x
                    local fill_z_start = block_z
                    local fill_x_end = block_x + 15
                    local fill_z_end = block_z + 15

                    if fill_x_start <= end_x and fill_x_end > start_x and fill_z_start <= end_z and fill_z_end > start_z then
                        wait_chunk_ready(block_x, block_z)
                        if fill_x_start < start_x then
                            fill_x_start = start_x
                        end
                        if fill_z_start < start_z then
                            fill_z_start = start_z
                        end
                        if fill_x_end > end_x then
                            fill_x_end = end_x
                        end
                        if fill_z_end > end_z then
                            fill_z_end = end_z
                        end
                        local block_y = 320
                        while block_y > start_y do
                            local fill_y_end = block_y - 1
                            local fill_y_start = fill_y_end - 15
                            if fill_y_start <= end_y and fill_y_end > start_y then
                                if fill_y_start < start_y then
                                    fill_y_start = start_y
                                end
                                if fill_y_end > end_y then
                                    fill_y_end = end_y
                                end
                                reset_subchunk_blocks(
                                    fill_x_start, fill_y_start, fill_z_start,
                                    fill_x_end, fill_y_end, fill_z_end
                                )
                            end
                            block_y = block_y - 16
                        end
                    end

                    -- end chunk block
                    block_z = block_z + 16
                end
                block_x = block_x + 16
            end

            -- end hop block
            aligned_z = aligned_z + hop_size
        end
        aligned_x = aligned_x + hop_size
    end
end

coromega:when_called_by_terminal_menu({
    triggers = coromega.config["手动刷新触发词"],
    argument_hint = "",
    usage = "手动刷新矿区",
}):start_new(function(input)
    reset_mining_area_blocks()
end)

local refresh_period = coromega.config["自动刷新时间"]

coromega:start_new(function()
    print(("%s 秒后开始刷新矿区"):format(refresh_period))
    while true do
        coromega:sleep(refresh_period - 10)
        for i = 10, 1, -3 do
            omega.players.say_to("@a", ("§l§6 %s 秒后开始刷新矿区"):format(i))
            coromega:sleep(3)
        end
        coromega:send_player_cmd(("execute as @a[x=%s,y=%s,z=%s,dx=%s,dy=%s,dz=%s] at @s run tp @s ~ %s ~"):format(
            start_x,
            start_y, start_z,
            end_x - start_x + 1, end_y - start_y + 1, end_z - start_z + 1, end_y + 1))
        reset_mining_area_blocks()
    end
end)

coromega:run()
