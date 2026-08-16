-- ORIG_VERSION_HASH: 6112372afd03741ac573253ec2341445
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

print("config of 清除大区块:  ", json.encode(coromega.config))

local function get_value(name, arg)
    local v = tonumber(arg)
    while not v do
        arg = coromega:input("请输入 " .. name)
        v = tonumber(arg)
        if not v then
            print("无效的输入")
        end
    end
    return v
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

coromega:when_called_by_terminal_menu({
    triggers = coromega.config["后台触发词"],
    argument_hint = "[起点x] [起点y] [起点z] [终点x] [终点y] [终点z] [方块名] [方块值] <replace> <方块名> <方块值>",
    usage = "清除大区块",
}):start_new(function(input)
    local start_x = get_value("起点x", input[1])
    local start_y = get_value("起点y", input[2])
    local start_z = get_value("起点z", input[3])
    local end_x = get_value("终点x", input[4])
    local end_y = get_value("终点y", input[5])
    local end_z = get_value("终点z", input[6])
    local block_name = input[7]
    while not block_name or block_name == "" do
        block_name = coromega:input("请输入要填充的方块名")
        if not block_name or block_name == "" then
            print("无效的输入")
        end
    end
    local block_value = input[8]
    if not block_value or block_value == "" then
        block_value = "0"
    end
    local replace_appending = ""
    local replace = input[9]
    if replace or replace == "replace" then
        replace_appending = " replace "
        local block_to_replace = input[10]
        while not block_to_replace or block_to_replace == "" do
            block_to_replace = coromega:input("请输入要被替换的方块名")
            if not block_to_replace or block_to_replace == "" then
                print("无效的输入")
            end
        end
        replace_appending = replace_appending .. " " .. block_to_replace
        local block_value_to_replace = input[11]
        if not block_value_to_replace or block_value_to_replace == "" then
            block_value_to_replace = "0"
        end
        replace_appending = replace_appending .. " " .. block_value_to_replace
    end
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
                            local fill_y_start = fill_y_end - 16
                            if fill_y_start <= end_y and fill_y_end > start_y then
                                if fill_y_start < start_y then
                                    fill_y_start = start_y
                                end
                                if fill_y_end > end_y then
                                    fill_y_end = end_y
                                end
                                coromega:send_wo_cmd(("fill %s %s %s %s %s %s %s %s %s"):format(
                                    fill_x_start, fill_y_start,
                                    fill_z_start, fill_x_end, fill_y_end, fill_z_end, block_name, block_value,
                                    replace_appending))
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
end)

coromega:run()
