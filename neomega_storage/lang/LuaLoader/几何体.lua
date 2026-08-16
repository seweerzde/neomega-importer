-- ORIG_VERSION_HASH: 103998228214f84f7ec4012d1189ae80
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

local function switch_pos(start_pos, end_pos)
    if end_pos.x < start_pos.x then
        local t = start_pos.x
        start_pos.x = end_pos.x
        end_pos.x = t
    end
    if end_pos.y < start_pos.y then
        local t = start_pos.y
        start_pos.y = end_pos.y
        end_pos.y = t
    end
    if end_pos.z < start_pos.z then
        local t = start_pos.z
        start_pos.z = end_pos.z
        end_pos.z = t
    end
end

local function switch_v(low, high)
    if low < high then return low, high end
    return high, low
end

local cubic = {
    keys = {
        ["起点"] = "方块坐标",
        ["终点"] = "方块坐标"
    },
    range = function(poses)
        local start_pos = poses["起点"]
        local end_pos = poses["终点"]
        switch_pos(start_pos, end_pos)
        return start_pos, end_pos, {}
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        coromega:send_wo_cmd(("fill %v %v %v %v %v %v %v"):format(start_x, start_y, start_z, end_x, end_y, end_z, block))
    end
}

local cylinder_y = {
    keys = {
        ["底部中心"] = "方块坐标",
        ["顶部边缘"] = "精确坐标"
    },
    range = function(poses)
        local center = poses["底部中心"]
        local edge = poses["顶部边缘"]
        local d1 = math.abs(center.x - edge.x)
        local d2 = math.abs(center.z - edge.z)
        local low_y = center.y
        local high_y = math.floor(edge.y)
        low_y, high_y = switch_v(low_y, high_y)
        local r2 = d1 ^ 2 + d2 ^ 2
        local r = math.pow(r2, 0.5)

        local start_pos = { x = math.floor(center.x - r), z = math.floor(center.z - r), y = low_y }
        local end_pos = { x = math.ceil(center.x + r), z = math.ceil(center.z + r), y = high_y }
        switch_pos(start_pos, end_pos)
        return start_pos, end_pos, { center = { x = center.x, y = low_y, z = center.z }, r2 = r2, high_y = high_y }
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        local center = aux.center
        local r2 = aux.r2
        local high_y = aux.high_y
        for y = start_y, end_y do
            if y >= center.y and y <= high_y then
                for x = start_x, end_x do
                    for z = start_z, end_z do
                        if (x - center.x) ^ 2 + (z - center.z) ^ 2 <= r2 then
                            coromega:send_wo_cmd(("setblock %v %v %v %v"):format(x, y, z, block))
                        end
                    end
                end
            end
        end
    end
}

local cylinder_x = {
    keys = {
        ["起点圆柱中心"] = "方块坐标",
        ["终点圆柱边缘"] = "精确坐标"
    },
    range = function(poses)
        local center = poses["起点圆柱中心"]
        local edge = poses["终点圆柱边缘"]
        local d1 = math.abs(center.y - edge.y)
        local d2 = math.abs(center.z - edge.z)
        local low_x = center.x
        local high_x = math.floor(edge.x)
        low_x, high_x = switch_v(low_x, high_x)
        local r2 = d1 ^ 2 + d2 ^ 2
        local r = math.pow(r2, 0.5)

        local start_pos = { y = math.floor(center.y - r), z = math.floor(center.z - r), x = low_x }
        local end_pos = { y = math.ceil(center.y + r), z = math.ceil(center.z + r), x = high_x }
        switch_pos(start_pos, end_pos)
        return start_pos, end_pos, { center = { y = center.y, x = low_x, z = center.z }, r2 = r2, high_x = high_x }
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        local center = aux.center
        local r2 = aux.r2
        local high_x = aux.high_x
        for x = start_x, end_x do
            if x >= center.x and x <= high_x then
                for y = start_y, end_y do
                    for z = start_z, end_z do
                        if (y - center.y) ^ 2 + (z - center.z) ^ 2 <= r2 then
                            coromega:send_wo_cmd(("setblock %v %v %v %v"):format(x, y, z, block))
                        end
                    end
                end
            end
        end
    end
}


local cylinder_z = {
    keys = {
        ["起点圆柱中心"] = "方块坐标",
        ["终点圆柱边缘"] = "精确坐标"
    },
    range = function(poses)
        local center = poses["起点圆柱中心"]
        local edge = poses["终点圆柱边缘"]
        local d1 = math.abs(center.y - edge.y)
        local d2 = math.abs(center.x - edge.x)
        local low_z = center.z
        local high_z = math.floor(edge.z)
        low_z, high_z = switch_v(low_z, high_z)
        local r2 = d1 ^ 2 + d2 ^ 2
        local r = math.pow(r2, 0.5)

        local start_pos = { y = math.floor(center.y - r), x = math.floor(center.x - r), z = low_z }
        local end_pos = { y = math.ceil(center.y + r), x = math.ceil(center.z + r), z = high_z }
        switch_pos(start_pos, end_pos)
        return start_pos, end_pos, { center = { y = center.y, z = low_z, x = center.x }, r2 = r2, high_z = high_z }
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        local center = aux.center
        local r2 = aux.r2
        local high_z = aux.high_z
        for z = start_z, end_z do
            if z >= center.z and z <= high_z then
                for y = start_y, end_y do
                    for x = start_x, end_x do
                        if (y - center.y) ^ 2 + (x - center.x) ^ 2 <= r2 then
                            coromega:send_wo_cmd(("setblock %v %v %v %v"):format(x, y, z, block))
                        end
                    end
                end
            end
        end
    end
}


local ball = {
    keys = {
        ["球体中心"] = "方块坐标",
        ["球体边缘"] = "精确坐标"
    },
    range = function(poses)
        local center = poses["球体中心"]
        local edge = poses["球体边缘"]
        local d1 = math.abs(center.x - edge.x)
        local d2 = math.abs(center.y - edge.y)
        local d3 = math.abs(center.z - edge.z)

        local r2 = d1 ^ 2 + d2 ^ 2 + d3 ^ 2
        local r = math.pow(r2, 0.5)

        local start_pos = { x = math.floor(center.x - r), y = math.floor(center.y - r), z = math.floor(center.z - r) }
        local end_pos = { x = math.ceil(center.x + r), y = math.ceil(center.y + r), z = math.ceil(center.z + r) }
        return start_pos, end_pos, { center = center, r2 = r2 }
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        local center = aux.center
        local r2 = aux.r2
        for z = start_z, end_z do
            for y = start_y, end_y do
                for x = start_x, end_x do
                    if ((y - center.y) ^ 2 + (x - center.x) ^ 2 + (z - center.z) ^ 2) <= r2 then
                        coromega:send_wo_cmd(("setblock %v %v %v %v"):format(x, y, z, block))
                    end
                end
            end
        end
    end
}

local ball_shell = {
    keys = {
        ["球体中心"] = "方块坐标",
        ["球体内边缘"] = "精确坐标",
        ["球体外边缘"] = "精确坐标"
    },
    range = function(poses)
        local center = poses["球体中心"]
        local edge = poses["球体外边缘"]
        local d1 = math.abs(center.x - edge.x)
        local d2 = math.abs(center.y - edge.y)
        local d3 = math.abs(center.z - edge.z)

        local r2 = d1 ^ 2 + d2 ^ 2 + d3 ^ 2
        local r = math.pow(r2, 0.5)

        edge = poses["球体内边缘"]
        d1 = math.abs(center.x - edge.x)
        d2 = math.abs(center.y - edge.y)
        d3 = math.abs(center.z - edge.z)
        local inner_r2 = d1 ^ 2 + d2 ^ 2 + d3 ^ 2

        local start_pos = { x = math.floor(center.x - r), y = math.floor(center.y - r), z = math.floor(center.z - r) }
        local end_pos = { x = math.ceil(center.x + r), y = math.ceil(center.y + r), z = math.ceil(center.z + r) }
        return start_pos, end_pos, { center = center, r2 = r2, inner_r2 = inner_r2 }
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        local center = aux.center
        local r2 = aux.r2
        local inner_r2 = aux.inner_r2
        for z = start_z, end_z do
            for y = start_y, end_y do
                for x = start_x, end_x do
                    if ((y - center.y) ^ 2 + (x - center.x) ^ 2 + (z - center.z) ^ 2) <= r2 and ((y - center.y) ^ 2 + (x - center.x) ^ 2 + (z - center.z) ^ 2) > inner_r2 then
                        coromega:send_wo_cmd(("setblock %v %v %v %v"):format(x, y, z, block))
                    end
                end
            end
        end
    end
}

local function normal_vec(ab, ac)
    return {
        x = ab.y * ac.z - ab.z * ac.y,
        y = ab.z * ac.x - ab.x * ac.z,
        z = ab.x * ac.y - ab.y * ac.x
    }
end

local function to_unit_vector(n)
    local d = math.pow(n.x ^ 2 + n.y ^ 2 + n.z ^ 2, 0.5)
    return { x = n.x / d, y = n.y / d, z = n.z / d }
end

local function vector_dot(av, bv)
    return av.x * bv.x + av.y * bv.y + av.z * bv.z
end

local function vector(a, b)
    return { x = b.x - a.x, y = b.y - a.y, z = b.z - a.z }
end

local surface = {
    keys = {
        ["脚点1"] = "方块坐标",
        ["脚点2"] = "方块坐标",
        ["脚点3"] = "方块坐标",
        ["厚度"] = "浮点数"
    },
    range = function(poses)
        local a, b, c = poses["脚点1"], poses["脚点2"], poses["脚点3"]
        local thick = poses["厚度"]
        local ab = { x = b.x - a.x, y = b.y - a.y, z = b.z - a.z }
        local ac = { x = c.x - a.x, y = c.y - a.y, z = c.z - a.z }
        local n = to_unit_vector(normal_vec(ab, ac))
        local A, B, C = a, b, c
        return {
                x = math.floor(math.min(a.x, b.x, c.x)),
                y = math.floor(math.min(a.y, b.y, c.y)),
                z = math.floor(math.min(a.z, b.z, c.z)),
            }, {
                x = math.ceil(math.max(a.x, b.x, c.x)),
                y = math.ceil(math.max(a.y, b.y, c.y)),
                z = math.ceil(math.max(a.z, b.z, c.z)),
            },
            { n = n, a = a, thick = math.abs(thick), A = A, B = B, C = C }
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        local n = aux.n
        local a = aux.a
        local A, B, C = aux.A, aux.B, aux.C
        local thick = aux.thick
        for z = start_z, end_z do
            for y = start_y, end_y do
                for x = start_x, end_x do
                    local p = { x = x, y = y, z = z }
                    local d = vector_dot(n, vector(a, p))
                    if math.abs(d) <= thick then
                        local AP, BP, CP = vector(A, p), vector(B, p), vector(C, p)
                        local NABP, NBCP, NCAP = normal_vec(AP, BP), normal_vec(BP, CP), normal_vec(CP, AP)
                        local D1, D2 = vector_dot(NABP, NCAP), vector_dot(NABP, NBCP)
                        if (D1 >= 0 and D2 >= 0) then
                            coromega:send_wo_cmd(("setblock %v %v %v %v"):format(x, y, z, block))
                        end
                    end
                end
            end
        end
    end
}


local chunk_surface = {
    keys = {
        ["脚点1"] = "方块坐标",
        ["脚点2"] = "方块坐标",
        ["脚点3"] = "方块坐标",
        ["厚度"] = "浮点数"
    },
    range = function(poses)
        local a, b, c = poses["脚点1"], poses["脚点2"], poses["脚点3"]
        local thick = poses["厚度"]
        local ab = { x = b.x - a.x, y = b.y - a.y, z = b.z - a.z }
        local ac = { x = c.x - a.x, y = c.y - a.y, z = c.z - a.z }
        local n = to_unit_vector(normal_vec(ab, ac))
        return {
                x = math.floor(math.min(a.x, b.x, c.x)),
                y = math.floor(math.min(a.y, b.y, c.y)),
                z = math.floor(math.min(a.z, b.z, c.z)),
            }, {
                x = math.ceil(math.max(a.x, b.x, c.x)),
                y = math.ceil(math.max(a.y, b.y, c.y)),
                z = math.ceil(math.max(a.z, b.z, c.z)),
            },
            { n = n, a = a, thick = math.abs(thick), A = A, B = B, C = C }
    end,
    on_chunk = function(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
        local n = aux.n
        local a = aux.a
        local thick = aux.thick
        for z = start_z, end_z do
            for y = start_y, end_y do
                for x = start_x, end_x do
                    local p = { x = x, y = y, z = z }
                    local d = vector_dot(n, vector(a, p))
                    if math.abs(d) <= thick then
                        coromega:send_wo_cmd(("setblock %v %v %v %v"):format(x, y, z, block))
                    end
                end
            end
        end
    end
}

local function query_player_block_pos(player, hint)
    if player:ask(("请移动到[%s]并输入 ok 以继续"):format(hint)) ~= "ok" then
        player:say("已取消")
        return
    end
    local pos = player:get_pos().position
    return { x = math.floor(pos.x), y = math.floor(pos.y - 1.62), z = math.floor(pos.z) }
end

local function query_player_pos(player, hint)
    if player:ask(("请移动到[%s]并输入 ok 以继续"):format(hint)) ~= "ok" then
        player:say("已取消")
        return
    end
    local pos = player:get_pos().position
    return { x = pos.x, y = pos.y - 1.62, z = pos.z }
end

local function query_player_number(player, hint)
    while true do
        local num = tonumber(player:ask(("请输入[%s]以继续(例如1.1):"):format(hint)))
        if num then
            return num
        else
            player:say("已取消")
            return
        end
    end
end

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



local function fill(start_x, start_y, start_z, end_x, end_y, end_z, on_chunk)
    local hop_size = 16 * 4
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
                                on_chunk(fill_x_start, fill_y_start, fill_z_start, fill_x_end, fill_y_end, fill_z_end)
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

local function do_geo(target_geo, chat)
    local input = chat.msg
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)

    local poses = {}
    for k, v in pairs(target_geo.keys) do
        if v == "方块坐标" then
            local p = query_player_block_pos(player, k)
            if p then
                poses[k] = p
                player:say(("%s 坐标为 %s %s %s"):format(k, poses[k].x, poses[k].y, poses[k].z))
            else
                return
            end
        elseif v == "精确坐标" then
            local p = query_player_pos(player, k)
            if p then
                poses[k] = p
                player:say(("%s 坐标为 %s %s %s"):format(k, poses[k].x, poses[k].y, poses[k].z))
            else
                return
            end
        elseif v == "浮点数" then
            local v = query_player_number(player, k)
            if v then
                poses[k] = v
                player:say(("%s 为 %s"):format(k, v))
            else
                return
            end
        end
    end
    local block = player:ask("请输入填充物, 例如 air 0")
    local start_pos, end_pos, aux = target_geo.range(poses)
    local enclosure = function(start_x, start_y, start_z, end_x, end_y, end_z)
        target_geo.on_chunk(start_x, start_y, start_z, end_x, end_y, end_z, block, aux)
    end
    fill(start_pos.x, start_pos.y, start_pos.z, end_pos.x, end_pos.y, end_pos.z, enclosure)
end

coromega:when_called_by_game_menu({
    triggers = { "生成立方体" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(cubic, chat)
end)

coromega:when_called_by_game_menu({
    triggers = { "生成圆柱", "生成圆饼", "生成圆柱y", "生成圆饼y" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(cylinder_y, chat)
end)

coromega:when_called_by_game_menu({
    triggers = { "生成圆柱x", "生成圆饼x" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(cylinder_x, chat)
end)

coromega:when_called_by_game_menu({
    triggers = { "生成圆柱z", "生成圆饼z" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(cylinder_z, chat)
end)

coromega:when_called_by_game_menu({
    triggers = { "生成球体", "生成球体" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(ball, chat)
end)

coromega:when_called_by_game_menu({
    triggers = { "生成球壳", "生成球壳" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(ball_shell, chat)
end)

coromega:when_called_by_game_menu({
    triggers = { "生成片元" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(surface, chat)
end)

coromega:when_called_by_game_menu({
    triggers = { "生成区块片元" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    do_geo(chunk_surface, chat)
end)

local upoly = {
    ["完全扭棱二十面体"] = {
        { { 0.97939607, 0.21074440, 1.68312989 },    { 0.64420622, 0.00000000, 0.76485184 },    { 0.27918622, 0.58056585, 0.76485184 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.33518985, -0.21074440, 1.91827804 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.27918622, -0.58056585, 0.76485184 },   { 0.64420622, 0.00000000, 0.76485184 } },
        { { 0.04066760, 0.35823575, 1.93274503 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.27918622, 0.58056585, 0.76485184 },    { -0.31449173, 0.26956405, 0.91018140 },   { 0.36691315, 0.19220969, 0.91018140 },    { -0.14194516, 0.62837348, 0.76485184 } },
        { { -0.27942103, 0.28051618, 1.91827804 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.14194516, 0.62837348, 0.76485184 },   { -0.62781343, 0.14440206, 0.76485184 } },
        { { -0.37389986, -0.13024720, 1.91827804 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.62781343, 0.14440206, 0.76485184 },   { -0.40221866, -0.50321149, 0.76485184 } },
        { { -0.04466056, -0.39340929, 1.91827804 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.40221866, -0.50321149, 0.76485184 },  { 0.27918622, -0.58056585, 0.76485184 } },
        { { 1.26992536, -0.39340929, 1.43842789 },   { 0.64420622, 0.00000000, 0.76485184 },    { 0.27918622, -0.58056585, 0.76485184 },   { 0.80036000, -0.50321149, 0.32588658 } },
        { { 1.47853563, -0.19190237, 1.28163799 },   { 0.64420622, 0.00000000, 0.76485184 },    { 0.80036000, -0.50321149, 0.32588658 },   { 0.87639823, 0.16659974, 0.45185248 },    { 0.59721201, -0.41396611, 0.68700064 },   { 0.97290658, -0.14440206, 0.18055703 } },
        { { 1.52174465, 0.13024720, 1.22632988 },    { 0.64420622, 0.00000000, 0.76485184 },    { 0.97290658, -0.14440206, 0.18055703 },   { 0.80036000, 0.50321149, 0.32588658 } },
        { { 0.77687423, 1.31496674, 1.22632988 },    { 0.27918622, 0.58056585, 0.76485184 },    { 0.80036000, 0.50321149, 0.32588658 },    { 0.29150169, 0.93937528, 0.18055703 } },
        { { 0.37537263, 1.42785985, 1.28719373 },    { 0.27918622, 0.58056585, 0.76485184 },    { 0.29150169, 0.93937528, 0.18055703 },    { -0.30571032, 0.81421330, 0.49355639 } },
        { { 0.15539807, 1.18471954, 1.55204611 },    { 0.27918622, 0.58056585, 0.76485184 },    { -0.30571032, 0.81421330, 0.49355639 },   { -0.31449173, 0.26956405, 0.91018140 } },
        { { 0.11411710, 1.18940583, 1.55204611 },    { -0.14194516, 0.62837348, 0.76485184 },   { 0.36691315, 0.19220969, 0.91018140 },    { 0.48044106, 0.72496791, 0.49355639 } },
        { { -0.04575875, 1.47566748, 1.28719373 },   { -0.14194516, 0.62837348, 0.76485184 },   { 0.48044106, 0.72496791, 0.49355639 },    { -0.07351831, 0.98081304, 0.18055703 } },
        { { -0.46234910, 1.45564570, 1.22632988 },   { -0.14194516, 0.62837348, 0.76485184 },   { -0.07351831, 0.98081304, 0.18055703 },   { -0.66719626, 0.66981123, 0.32588658 } },
        { { -1.45382601, 0.46803957, 1.22632988 },   { -0.62781343, 0.14440206, 0.76485184 },   { -0.66719626, 0.66981123, 0.32588658 },   { -0.98051796, 0.07735436, 0.18055703 } },
        { { -1.48392795, 0.14440206, 1.28163799 },   { -0.62781343, 0.14440206, 0.76485184 },   { -0.98051796, 0.07735436, 0.18055703 },   { -0.67480764, -0.26956405, 0.68700064 },  { -0.81675280, 0.35880943, 0.45185248 },   { -0.89279102, -0.31100180, 0.32588658 } },
        { { -1.05186190, -1.10736518, 1.22632988 },  { -0.40221866, -0.50321149, 0.76485184 },  { -0.89279102, -0.31100180, 0.32588658 },  { -0.49464968, -0.85012990, 0.18055703 } },
        { { -0.68588267, -1.30738416, 1.28719373 },  { -0.40221866, -0.50321149, 0.76485184 },  { -0.49464968, -0.85012990, 0.18055703 },  { 0.11542106, -0.86202092, 0.49355639 } },
        { { 0.20326956, -1.24930616, 1.50446192 },   { 0.27918622, -0.58056585, 0.76485184 },   { -0.40221866, -0.50321149, 0.76485184 },  { 0.11542106, -0.86202092, 0.49355639 },   { -0.04073272, -0.35880943, 0.93252166 },  { -0.30571032, -0.81421330, 0.49355639 } },
        { { 0.37537263, -1.42785985, 1.28719373 },   { 0.27918622, -0.58056585, 0.76485184 },   { -0.30571032, -0.81421330, 0.49355639 },  { 0.29150169, -0.93937528, 0.18055703 } },
        { { 1.43889498, -1.27000830, 0.39142847 },   { 0.80036000, -0.50321149, 0.32588658 },   { 0.29150169, -0.93937528, 0.18055703 },   { 0.66719626, -0.66981123, -0.32588658 } },
        { { 1.68900669, -0.95709620, 0.26034469 },   { 0.80036000, -0.50321149, 0.32588658 },   { 0.66719626, -0.66981123, -0.32588658 },  { 0.98051796, -0.07735436, -0.18055703 } },
        { { 1.76494664, -0.65348047, 0.54266262 },   { 0.80036000, -0.50321149, 0.32588658 },   { 0.98051796, -0.07735436, -0.18055703 },  { 0.87639823, 0.16659974, 0.45185248 } },
        { { 1.78186034, -0.61830855, 0.52841684 },   { 0.97290658, -0.14440206, 0.18055703 },   { 0.59721201, -0.41396611, 0.68700064 },   { 0.65841485, -0.74716560, 0.09073843 } },
        { { 1.86155326, -0.59828677, 0.11501514 },   { 0.97290658, -0.14440206, 0.18055703 },   { 0.65841485, -0.74716560, 0.09073843 },   { 0.81675280, -0.35880943, -0.45185248 } },
        { { 1.94663141, -0.21417384, -0.03621901 },  { 0.97290658, -0.14440206, 0.18055703 },   { 0.81675280, -0.35880943, -0.45185248 },  { 0.89279102, 0.31100180, -0.32588658 } },
        { { 1.59452786, 1.10736518, 0.26034469 },    { 0.80036000, 0.50321149, 0.32588658 },    { 0.89279102, 0.31100180, -0.32588658 },   { 0.49464968, 0.85012990, -0.18055703 } },
        { { 0.90819624, 1.71091527, 0.33680649 },    { 0.29150169, 0.93937528, 0.18055703 },    { 0.80036000, 0.50321149, 0.32588658 },    { 0.49464968, 0.85012990, -0.18055703 },   { 0.48044106, 0.72496791, 0.49355639 },    { 0.80914141, 0.58056585, -0.09073843 } },
        { { 0.80200554, 1.78666928, 0.03400091 },    { 0.29150169, 0.93937528, 0.18055703 },    { 0.80914141, 0.58056585, -0.09073843 },   { 0.30571032, 0.81421330, -0.49355639 } },
        { { 0.40247401, 1.91691648, 0.00139692 },    { 0.29150169, 0.93937528, 0.18055703 },    { 0.30571032, 0.81421330, -0.49355639 },   { -0.29150169, 0.93937528, -0.18055703 } },
        { { -0.73376758, 1.70435547, 0.64980585 },   { -0.30571032, 0.81421330, 0.49355639 },   { -0.29150169, 0.93937528, -0.18055703 },  { -0.66719626, 0.66981123, 0.32588658 },   { -0.07351831, 0.98081304, 0.18055703 },   { -0.65841485, 0.74716560, -0.09073843 } },
        { { -0.95216592, 1.51123832, 0.80380028 },   { -0.30571032, 0.81421330, 0.49355639 },   { -0.65841485, 0.74716560, -0.09073843 },  { -0.81675280, 0.35880943, 0.45185248 } },
        { { -0.97008553, 0.39981125, 1.65397736 },   { -0.31449173, 0.26956405, 0.91018140 },   { -0.81675280, 0.35880943, 0.45185248 },   { -0.67480764, -0.26956405, 0.68700064 } },
        { { -0.68839159, 0.13931685, 1.82845944 },   { -0.31449173, 0.26956405, 0.91018140 },   { -0.67480764, -0.26956405, 0.68700064 },  { -0.04073272, -0.35880943, 0.93252166 } },
        { { 0.03745401, 1.95835424, 0.00139692 },    { -0.07351831, 0.98081304, 0.18055703 },   { 0.49464968, 0.85012990, -0.18055703 },   { -0.11542106, 0.86202092, -0.49355639 } },
        { { -1.30573124, 1.43660804, 0.26034469 },   { -0.66719626, 0.66981123, 0.32588658 },   { -0.29150169, 0.93937528, -0.18055703 },  { -0.80036000, 0.50321149, -0.32588658 } },
        { { -1.94510459, 0.22762334, -0.03621901 },  { -0.98051796, 0.07735436, 0.18055703 },   { -0.80036000, 0.50321149, -0.32588658 },  { -0.87639823, -0.16659974, -0.45185248 } },
        { { -1.94829223, -0.16578595, 0.11501514 },  { -0.98051796, 0.07735436, 0.18055703 },   { -0.87639823, -0.16659974, -0.45185248 }, { -0.80914141, -0.58056585, 0.09073843 } },
        { { -1.86651586, -0.24123002, 0.54266262 },  { -0.89279102, -0.31100180, 0.32588658 },  { -0.81675280, 0.35880943, 0.45185248 },   { -0.97290658, 0.14440206, -0.18055703 } },
        { { -1.86056530, -0.55414212, 0.26034469 },  { -0.89279102, -0.31100180, 0.32588658 },  { -0.97290658, 0.14440206, -0.18055703 },  { -0.80036000, -0.50321149, -0.32588658 } },
        { { -1.11134423, -1.62166989, 0.02430757 },  { -0.49464968, -0.85012990, 0.18055703 },  { -0.80036000, -0.50321149, -0.32588658 }, { -0.29150169, -0.93937528, -0.18055703 }, { -0.80914141, -0.58056585, 0.09073843 },  { -0.48044106, -0.72496791, -0.49355639 } },
        { { -0.82191891, -1.77792110, 0.00139692 },  { -0.49464968, -0.85012990, 0.18055703 },  { -0.48044106, -0.72496791, -0.49355639 }, { 0.07351831, -0.98081304, -0.18055703 } },
        { { -0.81621417, -1.66150730, 0.64011251 },  { -0.30571032, -0.81421330, 0.49355639 },  { -0.80914141, -0.58056585, 0.09073843 },  { -0.29150169, -0.93937528, -0.18055703 } },
        { { 0.40247401, -1.91691648, 0.00139692 },   { 0.29150169, -0.93937528, 0.18055703 },   { -0.29150169, -0.93937528, -0.18055703 }, { 0.30571032, -0.81421330, -0.49355639 } },
        { { 0.98760020, -1.49708346, -0.78736462 },  { 0.66719626, -0.66981123, -0.32588658 },  { 0.07351831, -0.98081304, -0.18055703 },  { 0.14194516, -0.62837348, -0.76485184 } },
        { { 1.18880837, -1.19346773, -0.99946262 },  { 0.66719626, -0.66981123, -0.32588658 },  { 0.14194516, -0.62837348, -0.76485184 },  { 0.62781343, -0.14440206, -0.76485184 } },
        { { 1.83663248, -0.07735436, -0.69734318 },  { 0.98051796, -0.07735436, -0.18055703 },  { 0.62781343, -0.14440206, -0.76485184 },  { 0.89279102, 0.31100180, -0.32588658 },   { 0.81675280, -0.35880943, -0.45185248 },  { 0.67480764, 0.26956405, -0.68700064 } },
        { { 1.33836491, -0.88246592, -1.12542852 },  { 0.81675280, -0.35880943, -0.45185248 },  { 0.30571032, -0.81421330, -0.49355639 },  { 0.31449173, -0.26956405, -0.91018140 } },
        { { 1.59077247, 0.55414212, -0.99946262 },   { 0.89279102, 0.31100180, -0.32588658 },   { 0.62781343, -0.14440206, -0.76485184 },  { 0.40221866, 0.50321149, -0.76485184 } },
        { { 0.67642254, 1.33786979, -1.26060028 },   { 0.30571032, 0.81421330, -0.49355639 },   { 0.67480764, 0.26956405, -0.68700064 },   { 0.04073272, 0.35880943, -0.93252166 } },
        { { 0.38162697, 1.48295360, -1.23316647 },   { 0.30571032, 0.81421330, -0.49355639 },   { 0.04073272, 0.35880943, -0.93252166 },   { -0.11542106, 0.86202092, -0.49355639 },  { 0.40221866, 0.50321149, -0.76485184 },   { -0.27918622, 0.58056585, -0.76485184 } },
        { { -1.15610286, 1.48156648, -0.55221647 },  { -0.65841485, 0.74716560, -0.09073843 },  { -0.11542106, 0.86202092, -0.49355639 },  { -0.59721201, 0.41396611, -0.68700064 } },
        { { -1.42607914, 0.89662078, -0.99946262 },  { -0.80036000, 0.50321149, -0.32588658 },  { -0.27918622, 0.58056585, -0.76485184 },  { -0.64420622, 0.00000000, -0.76485184 } },
        { { -1.54450502, -0.14657797, -1.19564845 }, { -0.87639823, -0.16659974, -0.45185248 }, { -0.59721201, 0.41396611, -0.68700064 },  { -0.36691315, -0.19220969, -0.91018140 } },
        { { -1.42607914, -0.89662078, -0.99946262 }, { -0.80036000, -0.50321149, -0.32588658 }, { -0.64420622, 0.00000000, -0.76485184 },  { -0.27918622, -0.58056585, -0.76485184 } },
        { { 0.10127756, -0.98660922, -1.69759688 },  { 0.14194516, -0.62837348, -0.76485184 },  { -0.36691315, -0.19220969, -0.91018140 }, { 0.31449173, -0.26956405, -0.91018140 },  { -0.27918622, -0.58056585, -0.76485184 }, { 0.00000000, -0.00000000, -1.00000000 } },
        { { 1.26992536, 0.39340929, 1.43842789 },    { 0.64420622, 0.00000000, 0.76485184 },    { 0.80036000, 0.50321149, 0.32588658 },    { 0.27918622, 0.58056585, 0.76485184 } },
        { { -0.66355727, 1.15202997, 1.43842789 },   { -0.14194516, 0.62837348, 0.76485184 },   { -0.66719626, 0.66981123, 0.32588658 },   { -0.62781343, 0.14440206, 0.76485184 } },
        { { -1.32579488, -0.09873825, 1.43842789 },  { -0.62781343, 0.14440206, 0.76485184 },   { -0.89279102, -0.31100180, 0.32588658 },  { -0.40221866, -0.50321149, 0.76485184 } },
        { { 0.77687423, -1.31496674, 1.22632988 },   { 0.27918622, -0.58056585, 0.76485184 },   { 0.29150169, -0.93937528, 0.18055703 },   { 0.80036000, -0.50321149, 0.32588658 } },
        { { 1.94068085, 0.09873825, 0.24609892 },    { 0.97290658, -0.14440206, 0.18055703 },   { 0.89279102, 0.31100180, -0.32588658 },   { 0.80036000, 0.50321149, 0.32588658 } },
        { { 0.18052938, 1.91691648, 0.35971714 },    { 0.29150169, 0.93937528, 0.18055703 },    { -0.29150169, 0.93937528, -0.18055703 },  { -0.30571032, 0.81421330, 0.49355639 } },
        { { -0.82732243, 1.33786979, 1.16713243 },   { -0.30571032, 0.81421330, 0.49355639 },   { -0.81675280, 0.35880943, 0.45185248 },   { -0.31449173, 0.26956405, 0.91018140 } },
        { { -0.31024875, 0.30693991, 1.90947367 },   { -0.31449173, 0.26956405, 0.91018140 },   { -0.04073272, -0.35880943, 0.93252166 },  { 0.36691315, 0.19220969, 0.91018140 } },
        { { 0.99263229, 0.58561898, 1.58375744 },    { 0.36691315, 0.19220969, 0.91018140 },    { 0.87639823, 0.16659974, 0.45185248 },    { 0.48044106, 0.72496791, 0.49355639 } },
        { { 0.80771029, 1.65275911, 0.67271650 },    { 0.48044106, 0.72496791, 0.49355639 },    { 0.49464968, 0.85012990, -0.18055703 },   { -0.07351831, 0.98081304, 0.18055703 } },
        { { -1.55584294, 1.12369594, 0.39142847 },   { -0.66719626, 0.66981123, 0.32588658 },   { -0.80036000, 0.50321149, -0.32588658 },  { -0.98051796, 0.07735436, 0.18055703 } },
        { { -1.68695888, -0.91515549, 0.39142847 },  { -0.89279102, -0.31100180, 0.32588658 },  { -0.80036000, -0.50321149, -0.32588658 }, { -0.49464968, -0.85012990, 0.18055703 } },
        { { -0.60562200, -1.82767110, 0.35971714 },  { -0.49464968, -0.85012990, 0.18055703 },  { 0.07351831, -0.98081304, -0.18055703 },  { 0.11542106, -0.86202092, 0.49355639 } },
        { { -0.41144494, -0.88246592, 1.69956555 },  { -0.04073272, -0.35880943, 0.93252166 },  { -0.67480764, -0.26956405, 0.68700064 },  { -0.30571032, -0.81421330, 0.49355639 } },
        { { -0.41668263, -1.79175450, 0.67271650 },  { -0.30571032, -0.81421330, 0.49355639 },  { -0.29150169, -0.93937528, -0.18055703 }, { 0.29150169, -0.93937528, 0.18055703 } },
        { { 0.71955895, -1.82951746, 0.02430757 },   { 0.29150169, -0.93937528, 0.18055703 },   { 0.30571032, -0.81421330, -0.49355639 },  { 0.65841485, -0.74716560, 0.09073843 },   { 0.07351831, -0.98081304, -0.18055703 },  { 0.66719626, -0.66981123, -0.32588658 } },
        { { 1.49320884, -0.99344874, -0.78736462 },  { 0.66719626, -0.66981123, -0.32588658 },  { 0.62781343, -0.14440206, -0.76485184 },  { 0.98051796, -0.07735436, -0.18055703 } },
        { { 1.94829223, 0.16578595, -0.11501514 },   { 0.98051796, -0.07735436, -0.18055703 },  { 0.80914141, 0.58056585, -0.09073843 },   { 0.87639823, 0.16659974, 0.45185248 } },
        { { 1.54450502, 0.14657797, 1.19564845 },    { 0.87639823, 0.16659974, 0.45185248 },    { 0.36691315, 0.19220969, 0.91018140 },    { 0.59721201, -0.41396611, 0.68700064 } },
        { { 1.09490002, -1.14836700, 1.14847868 },   { 0.59721201, -0.41396611, 0.68700064 },   { 0.11542106, -0.86202092, 0.49355639 },   { 0.65841485, -0.74716560, 0.09073843 } },
        { { 1.30487045, -1.44419062, -0.21950546 },  { 0.65841485, -0.74716560, 0.09073843 },   { 0.30571032, -0.81421330, -0.49355639 },  { 0.81675280, -0.35880943, -0.45185248 } },
        { { 1.54243427, 0.91515549, -0.78736462 },   { 0.89279102, 0.31100180, -0.32588658 },   { 0.40221866, 0.50321149, -0.76485184 },   { 0.49464968, 0.85012990, -0.18055703 } },
        { { 1.26668829, 1.25934982, 0.80380028 },    { 0.48044106, 0.72496791, 0.49355639 },    { 0.87639823, 0.16659974, 0.45185248 },    { 0.80914141, 0.58056585, -0.09073843 } },
        { { 1.45878466, 1.18471954, -0.55221647 },   { 0.80914141, 0.58056585, -0.09073843 },   { 0.67480764, 0.26956405, -0.68700064 },   { 0.30571032, 0.81421330, -0.49355639 } },
        { { 0.20952391, 1.66150730, -1.01589828 },   { 0.30571032, 0.81421330, -0.49355639 },   { -0.27918622, 0.58056585, -0.76485184 },  { -0.29150169, 0.93937528, -0.18055703 } },
        { { -0.38110641, 1.92097838, 0.03400091 },   { -0.07351831, 0.98081304, 0.18055703 },   { -0.11542106, 0.86202092, -0.49355639 },  { -0.65841485, 0.74716560, -0.09073843 } },
        { { -1.54706153, 1.20105031, -0.02519654 },  { -0.65841485, 0.74716560, -0.09073843 },  { -0.97290658, 0.14440206, -0.18055703 },  { -0.81675280, 0.35880943, 0.45185248 } },
        { { 0.77831369, 1.65430257, -0.70289892 },   { 0.49464968, 0.85012990, -0.18055703 },   { 0.40221866, 0.50321149, -0.76485184 },   { -0.11542106, 0.86202092, -0.49355639 } },
        { { -0.78918970, 1.67377617, -0.64203507 },  { -0.29150169, 0.93937528, -0.18055703 },  { -0.27918622, 0.58056585, -0.76485184 },  { -0.80036000, 0.50321149, -0.32588658 } },
        { { -1.63468941, 0.69511386, -0.84267273 },  { -0.80036000, 0.50321149, -0.32588658 },  { -0.64420622, 0.00000000, -0.76485184 },  { -0.97290658, 0.14440206, -0.18055703 },  { -0.59721201, 0.41396611, -0.68700064 },  { -0.87639823, -0.16659974, -0.45185248 } },
        { { -1.66264546, -0.70098165, -0.76209637 }, { -0.87639823, -0.16659974, -0.45185248 }, { -0.48044106, -0.72496791, -0.49355639 }, { -0.80914141, -0.58056585, 0.09073843 } },
        { { -1.85044500, 0.01415486, -0.64203507 },  { -0.97290658, 0.14440206, -0.18055703 },  { -0.64420622, 0.00000000, -0.76485184 },  { -0.80036000, -0.50321149, -0.32588658 } },
        { { -0.57662747, -1.57226192, -1.01589828 }, { -0.48044106, -0.72496791, -0.49355639 }, { 0.14194516, -0.62837348, -0.76485184 },  { 0.07351831, -0.98081304, -0.18055703 } },
        { { -0.38768810, -1.78666928, -0.70289892 }, { -0.29150169, -0.93937528, -0.18055703 }, { -0.27918622, -0.58056585, -0.76485184 }, { 0.30571032, -0.81421330, -0.49355639 } },
        { { 0.42136618, -0.90888966, -1.68312989 },  { 0.14194516, -0.62837348, -0.76485184 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.62781343, -0.14440206, -0.76485184 } },
        { { 1.47234659, -0.48905663, -1.19564845 },  { 0.81675280, -0.35880943, -0.45185248 },  { 0.31449173, -0.26956405, -0.91018140 },  { 0.67480764, 0.26956405, -0.68700064 } },
        { { 0.42949847, -1.41836698, -1.28075066 },  { 0.30571032, -0.81421330, -0.49355639 },  { -0.27918622, -0.58056585, -0.76485184 }, { 0.31449173, -0.26956405, -0.91018140 } },
        { { 1.00171329, -0.01415486, -1.68312989 },  { 0.62781343, -0.14440206, -0.76485184 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.40221866, 0.50321149, -0.76485184 } },
        { { 1.04870750, 0.39981125, -1.60527868 },   { 0.67480764, 0.26956405, -0.68700064 },   { 0.31449173, -0.26956405, -0.91018140 },  { 0.04073272, 0.35880943, -0.93252166 } },
        { { 0.44687922, 0.89662078, -1.68312989 },   { 0.40221866, 0.50321149, -0.76485184 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.27918622, 0.58056585, -0.76485184 } },
        { { -0.35931972, 1.45544919, -1.26060028 },  { -0.11542106, 0.86202092, -0.49355639 },  { 0.04073272, 0.35880943, -0.93252166 },   { -0.59721201, 0.41396611, -0.68700064 } },
        { { -0.61437607, 0.79131025, -1.68312989 },  { -0.27918622, 0.58056585, -0.76485184 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.64420622, 0.00000000, -0.76485184 } },
        { { -0.93240186, 0.62471050, -1.60527868 },  { -0.59721201, 0.41396611, -0.68700064 },  { 0.04073272, 0.35880943, -0.93252166 },   { -0.36691315, -0.19220969, -0.91018140 } },
        { { -0.97939607, -0.21074440, -1.68312989 }, { -0.64420622, 0.00000000, -0.76485184 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.27918622, -0.58056585, -0.76485184 } },
        { { 0.29445713, -0.56955383, 1.85079970 },   { -0.04073272, -0.35880943, 0.93252166 },  { 0.59721201, -0.41396611, 0.68700064 },   { 0.36691315, 0.19220969, 0.91018140 } },
        { { 0.38110641, -1.92097838, -0.03400091 },  { 0.07351831, -0.98081304, -0.18055703 },  { 0.65841485, -0.74716560, 0.09073843 },   { 0.11542106, -0.86202092, 0.49355639 } },
        { { -1.32445088, -0.87371774, 1.14847868 },  { -0.67480764, -0.26956405, 0.68700064 },  { -0.80914141, -0.58056585, 0.09073843 },  { -0.30571032, -0.81421330, 0.49355639 } },
        { { -1.87511520, -0.20316181, 0.52841684 },  { -0.98051796, 0.07735436, 0.18055703 },   { -0.80914141, -0.58056585, 0.09073843 },  { -0.67480764, -0.26956405, 0.68700064 } },
        { { -1.46736861, 1.22107209, -0.43859824 },  { -0.65841485, 0.74716560, -0.09073843 },  { -0.59721201, 0.41396611, -0.68700064 },  { -0.97290658, 0.14440206, -0.18055703 } },
        { { -1.50211737, -0.56000904, -1.12542852 }, { -0.87639823, -0.16659974, -0.45185248 }, { -0.36691315, -0.19220969, -0.91018140 }, { -0.48044106, -0.72496791, -0.49355639 } },
        { { -1.29804801, -1.23761238, -0.78736462 }, { -0.80036000, -0.50321149, -0.32588658 }, { -0.27918622, -0.58056585, -0.76485184 }, { -0.29150169, -0.93937528, -0.18055703 } },
        { { -0.73650332, -1.28600027, -1.28075066 }, { -0.48044106, -0.72496791, -0.49355639 }, { -0.36691315, -0.19220969, -0.91018140 }, { 0.14194516, -0.62837348, -0.76485184 } },
        { { 0.31024875, -0.30693991, -1.90947367 },  { 0.31449173, -0.26956405, -0.91018140 },  { -0.36691315, -0.19220969, -0.91018140 }, { 0.04073272, 0.35880943, -0.93252166 } },
        { { 1.56940488, 0.55008023, -1.03486045 },   { 0.67480764, 0.26956405, -0.68700064 },   { 0.80914141, 0.58056585, -0.09073843 },   { 0.98051796, -0.07735436, -0.18055703 } },
        { { 0.20316594, -0.95223770, 1.69956555 },   { -0.04073272, -0.35880943, 0.93252166 },  { 0.11542106, -0.86202092, 0.49355639 },   { 0.59721201, -0.41396611, 0.68700064 } }
    },
    ["截角四面体"] = {
        { { 1.01757220, 0.81649658, 1.15859660 },    { 0.77138922, 0.00000000, 0.63636364 },   { 0.89995409, 0.42640143, -0.09090909 },   { 0.25712974, 0.85280287, -0.45454545 },  { -0.51425948, 0.85280287, -0.09090909 }, { -0.64282435, 0.42640143, 0.63636364 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.12059463, -1.25500011, 0.46228598 },   { 0.29998470, -0.71066905, 0.63636364 },  { -0.04285496, -0.99493668, -0.09090909 }, { 0.08570991, -0.56853524, -0.81818182 }, { 0.55711443, 0.14213381, -0.81818182 },  { 0.89995409, 0.42640143, -0.09090909 },   { 0.77138922, 0.00000000, 0.63636364 } },
        { { -1.33486942, 1.39713392, 0.08316857 },   { -0.51425948, 0.85280287, -0.09090909 }, { -0.98566400, 0.14213381, -0.09090909 },  { -0.64282435, 0.42640143, 0.63636364 } },
        { { -0.35650326, -1.25500011, 1.15859660 },  { 0.29998470, -0.71066905, 0.63636364 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.64282435, 0.42640143, 0.63636364 },  { -0.98566400, 0.14213381, -0.09090909 }, { -0.68567930, -0.56853524, -0.45454545 }, { -0.04285496, -0.99493668, -0.09090909 } },
        { { -0.32459506, -0.29636972, -1.68857010 }, { 0.08570991, -0.56853524, -0.81818182 }, { -0.68567930, -0.56853524, -0.45454545 }, { -0.98566400, 0.14213381, -0.09090909 }, { -0.51425948, 0.85280287, -0.09090909 }, { 0.25712974, 0.85280287, -0.45454545 },   { 0.55711443, 0.14213381, -0.81818182 } },
        { { -0.16047307, -1.38503182, -1.34041479 }, { 0.08570991, -0.56853524, -0.81818182 }, { -0.04285496, -0.99493668, -0.09090909 }, { -0.68567930, -0.56853524, -0.45454545 } },
        { { 1.18169419, -0.27216553, 1.50675192 },   { 0.77138922, 0.00000000, 0.63636364 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.29998470, -0.71066905, 0.63636364 } },
        { { 1.21360239, 0.68646486, -1.34041479 },   { 0.55711443, 0.14213381, -0.81818182 },  { 0.25712974, 0.85280287, -0.45454545 },   { 0.89995409, 0.42640143, -0.09090909 } }
    },
    ["截角八面体"] = {
        { { 0.85819889, 0.57735027, 1.57459667 },    { 0.60000000, 0.00000000, 0.80000000 },    { 0.80000000, 0.44721360, 0.40000000 },    { 0.40000000, 0.89442719, 0.20000000 },   { -0.20000000, 0.89442719, 0.40000000 },  { -0.40000000, 0.44721360, 0.80000000 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.48006260, -0.78873488, 0.85819889 },   { 0.53333333, -0.59628479, 0.60000000 },   { 0.66666667, -0.74535599, 0.00000000 },   { 0.86666667, -0.29814240, -0.40000000 }, { 0.93333333, 0.29814240, -0.20000000 },  { 0.80000000, 0.44721360, 0.40000000 },   { 0.60000000, 0.00000000, 0.80000000 } },
        { { -0.79628479, 1.56109386, 0.84721360 },   { -0.20000000, 0.89442719, 0.40000000 },   { -0.66666667, 0.74535599, 0.00000000 },   { -0.86666667, 0.29814240, 0.40000000 },  { -0.40000000, 0.44721360, 0.80000000 } },
        { { -0.44726704, -1.70760644, 0.65819889 },  { -0.53333333, -0.74535599, 0.40000000 },  { -0.40000000, -0.89442719, -0.20000000 }, { 0.20000000, -0.89442719, -0.40000000 }, { 0.66666667, -0.74535599, 0.00000000 },  { 0.53333333, -0.59628479, 0.60000000 },  { -0.06666667, -0.59628479, 0.80000000 } },
        { { 0.89814240, -0.33333333, 1.69442719 },   { 0.60000000, 0.00000000, 0.80000000 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.06666667, -0.59628479, 0.80000000 }, { 0.53333333, -0.59628479, 0.60000000 } },
        { { -0.66913074, -0.78873488, 1.57459667 },  { -0.06666667, -0.59628479, 0.80000000 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.40000000, 0.44721360, 0.80000000 },  { -0.86666667, 0.29814240, 0.40000000 },  { -0.93333333, -0.29814240, 0.20000000 }, { -0.53333333, -0.74535599, 0.40000000 } },
        { { 1.46913074, -0.10569231, -1.17459667 },  { 0.86666667, -0.29814240, -0.40000000 },  { 0.40000000, -0.44721360, -0.80000000 },  { 0.00000000, 0.00000000, -1.00000000 },  { 0.06666667, 0.59628479, -0.80000000 },  { 0.53333333, 0.74535599, -0.40000000 },  { 0.93333333, 0.29814240, -0.20000000 } },
        { { 0.44726704, 1.70760644, -0.65819889 },   { 0.53333333, 0.74535599, -0.40000000 },   { 0.06666667, 0.59628479, -0.80000000 },   { -0.53333333, 0.59628479, -0.60000000 }, { -0.66666667, 0.74535599, 0.00000000 },  { -0.20000000, 0.89442719, 0.40000000 },  { 0.40000000, 0.89442719, 0.20000000 } },
        { { 0.79628479, -1.56109386, -0.84721360 },  { 0.20000000, -0.89442719, -0.40000000 },  { 0.40000000, -0.44721360, -0.80000000 },  { 0.86666667, -0.29814240, -0.40000000 }, { 0.66666667, -0.74535599, 0.00000000 } },
        { { -1.54535599, -1.11388026, -0.40000000 }, { -0.80000000, -0.44721360, -0.40000000 }, { -0.40000000, -0.89442719, -0.20000000 }, { -0.53333333, -0.74535599, 0.40000000 }, { -0.93333333, -0.29814240, 0.20000000 } },
        { { -1.05819889, -1.02456386, -1.17459667 }, { -0.80000000, -0.44721360, -0.40000000 }, { -0.60000000, 0.00000000, -0.80000000 },  { 0.00000000, 0.00000000, -1.00000000 },  { 0.40000000, -0.44721360, -0.80000000 }, { 0.20000000, -0.89442719, -0.40000000 }, { -0.40000000, -0.89442719, -0.20000000 } },
        { { -1.88006260, -0.10569231, -0.05819889 }, { -0.93333333, -0.29814240, 0.20000000 },  { -0.86666667, 0.29814240, 0.40000000 },   { -0.66666667, 0.74535599, 0.00000000 },  { -0.53333333, 0.59628479, -0.60000000 }, { -0.60000000, 0.00000000, -0.80000000 }, { -0.80000000, -0.44721360, -0.40000000 } },
        { { -0.29814240, 0.33333333, -1.89442719 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.60000000, 0.00000000, -0.80000000 },  { -0.53333333, 0.59628479, -0.60000000 }, { 0.06666667, 0.59628479, -0.80000000 } },
        { { 1.67868933, 0.96480906, -0.20000000 },   { 0.93333333, 0.29814240, -0.20000000 },   { 0.53333333, 0.74535599, -0.40000000 },   { 0.40000000, 0.89442719, 0.20000000 },   { 0.80000000, 0.44721360, 0.40000000 } }
    },
    ["二十面化截半大十二面体"] = {
        { { 0.96711545, 0.70710678, 1.36893938 },    { 0.69985421, 0.00000000, 0.71428571 },    { 0.87481777, 0.46291005, 0.14285714 },    { 0.34992711, 0.92582010, -0.14285714 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.52489066, 0.46291005, 0.71428571 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.75142508, -0.44902884, 0.20047603 },   { 0.76343421, -0.59470084, 0.25199029 },   { 0.71037185, -0.49933613, -0.49601942 },  { 0.59372948, 0.19072943, -0.78173371 },   { 0.53014948, 0.78543027, -0.31943828 },   { 0.58321184, 0.69006556, 0.42857143 },    { 0.69985421, 0.00000000, 0.71428571 } },
        { { -1.21859879, 1.40574475, 0.26566524 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.61074737, 0.61721340, -0.49601942 },  { -0.94690671, -0.03642608, -0.31943828 }, { -0.89384435, -0.13179079, 0.42857143 },  { -0.52489066, 0.46291005, 0.71428571 } },
        { { -0.07542278, 0.09206784, 1.81525267 },   { -0.45280171, 0.03642608, 0.89086685 },   { -0.08910684, -0.61721340, 0.78173371 },  { 0.61074737, -0.61721340, 0.49601942 },   { 0.94690671, 0.03642608, 0.31943828 },    { 0.58321184, 0.69006556, 0.42857143 },    { -0.11664237, 0.69006556, 0.71428571 } },
        { { -0.14812220, -0.01941148, -0.37736632 }, { -0.85454974, -0.49933613, 0.14285714 },  { -0.59372948, -0.19072943, 0.78173371 },  { -0.53014948, -0.78543027, 0.31943828 },  { -0.89384435, -0.13179079, 0.42857143 },  { -0.36895369, -0.59470084, 0.71428571 } },
        { { -0.08038063, -0.34727674, 0.19406225 },  { 0.69985421, 0.00000000, 0.71428571 },    { 0.58321184, 0.69006556, 0.42857143 },    { 0.94690671, 0.03642608, 0.31943828 },    { 0.47507842, 0.40397141, 0.78173371 },    { 0.87481777, 0.46291005, 0.14285714 } },
        { { 1.01250695, -0.56190557, 1.48012539 },   { 0.69985421, 0.00000000, 0.71428571 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.36895369, -0.59470084, 0.71428571 },  { 0.10287460, -0.96224618, 0.25199029 },   { 0.76343421, -0.59470084, 0.25199029 } },
        { { -0.77112129, 0.17156603, 1.63867153 },   { -0.52489066, 0.46291005, 0.71428571 },   { -0.89384435, -0.13179079, 0.42857143 },  { -0.53014948, -0.78543027, 0.31943828 },  { 0.20249908, -0.84436891, 0.49601942 },   { 0.57145277, -0.24966806, 0.78173371 },   { 0.20775790, 0.40397141, 0.89086685 } },
        { { -0.06650617, 1.68122878, 0.83709382 },   { -0.11664237, 0.69006556, 0.71428571 },   { 0.58321184, 0.69006556, 0.42857143 },    { 0.53014948, 0.78543027, -0.31943828 },   { -0.20249908, 0.84436891, -0.49601942 },  { -0.60223843, 0.78543027, 0.14285714 } },
        { { 0.07658765, 0.34278882, -0.20335312 },   { -0.11664237, 0.69006556, 0.71428571 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.52489066, 0.46291005, 0.71428571 },   { 0.20775790, 0.40397141, 0.89086685 },    { -0.45280171, 0.03642608, 0.89086685 } },
        { { -1.01359386, -1.35744938, 0.66277146 },  { -0.36895369, -0.59470084, 0.71428571 },  { -0.89384435, -0.13179079, 0.42857143 },  { -0.94690671, -0.03642608, -0.31943828 }, { -0.47507842, -0.40397141, -0.78173371 }, { 0.04981224, -0.86688146, -0.49601942 },  { 0.10287460, -0.96224618, 0.25199029 } },
        { { -1.11071392, -0.44902884, 1.36893938 },  { -0.36895369, -0.59470084, 0.71428571 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.11664237, 0.69006556, 0.71428571 },   { -0.60223843, 0.78543027, 0.14285714 },   { -0.97119211, 0.19072943, -0.14285714 },  { -0.85454974, -0.49933613, 0.14285714 } },
        { { 1.59154689, 0.79917462, 0.37095254 },    { 0.94690671, 0.03642608, 0.31943828 },    { 0.89384435, 0.13179079, -0.42857143 },   { 0.36895369, 0.59470084, -0.71428571 },   { -0.10287460, 0.96224618, -0.25199029 },  { -0.04981224, 0.86688146, 0.49601942 },   { 0.47507842, 0.40397141, 0.78173371 } },
        { { -0.26643326, -0.30550563, -0.02004904 }, { 0.60223843, -0.78543027, -0.14285714 },  { 0.97119211, -0.19072943, 0.14285714 },   { 0.71037185, -0.49933613, -0.49601942 },  { 0.76343421, -0.59470084, 0.25199029 },   { 0.93839777, -0.13179079, -0.31943828 } },
        { { -0.38539215, 1.46999219, -0.99995160 },  { 0.08910684, 0.61721340, -0.78173371 },   { -0.57145277, 0.24966806, -0.78173371 },  { -0.97119211, 0.19072943, -0.14285714 },  { -0.71037185, 0.49933613, 0.49601942 },   { -0.04981224, 0.86688146, 0.49601942 },   { 0.34992711, 0.92582010, -0.14285714 } },
        { { -0.11269807, -0.28919522, -0.26151024 }, { 0.59372948, 0.19072943, -0.78173371 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.36895369, 0.59470084, -0.71428571 },   { 0.89384435, 0.13179079, -0.42857143 },   { 0.53014948, 0.78543027, -0.31943828 } },
        { { 1.47941906, -1.09713805, 0.37321132 },   { 0.61074737, -0.61721340, 0.49601942 },   { 0.34992711, -0.92582010, -0.14285714 },  { 0.52489066, -0.46291005, -0.71428571 },  { 0.89384435, 0.13179079, -0.42857143 },   { 0.94690671, 0.03642608, 0.31943828 } },
        { { 1.44569110, -1.04350822, 0.36107503 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.57145277, -0.24966806, 0.78173371 },   { -0.08910684, -0.61721340, 0.78173371 },  { -0.34992711, -0.92582010, 0.14285714 },  { 0.04981224, -0.86688146, -0.49601942 },  { 0.71037185, -0.49933613, -0.49601942 } },
        { { -0.11015366, -0.28246334, -0.26982025 }, { 0.20249908, -0.84436891, 0.49601942 },   { 0.13891908, -0.24966806, 0.95831485 },   { 0.61074737, -0.61721340, 0.49601942 },   { -0.08910684, -0.61721340, 0.78173371 },  { 0.57145277, -0.24966806, 0.78173371 } },
        { { 1.04075688, 1.35211492, -0.63080718 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.59372948, 0.19072943, -0.78173371 },   { -0.13891908, 0.24966806, -0.95831485 },  { -0.61074737, 0.61721340, -0.49601942 },  { -0.34992711, 0.92582010, 0.14285714 },   { 0.38272145, 0.86688146, 0.31943828 } },
        { { -0.98812630, 0.56157164, -1.42040524 },  { -0.61074737, 0.61721340, -0.49601942 },  { 0.08910684, 0.61721340, -0.78173371 },   { 0.45280171, -0.03642608, -0.89086685 },  { 0.11664237, -0.69006556, -0.71428571 },  { -0.58321184, -0.69006556, -0.42857143 }, { -0.94690671, -0.03642608, -0.31943828 } },
        { { -1.58172034, -0.33640144, 0.83324796 },  { -0.59372948, -0.19072943, 0.78173371 },  { -0.71037185, 0.49933613, 0.49601942 },   { -0.76343421, 0.59470084, -0.25199029 },  { -0.69985421, 0.00000000, -0.71428571 },  { -0.58321184, -0.69006556, -0.42857143 }, { -0.53014948, -0.78543027, 0.31943828 } },
        { { 0.17373366, -0.31223750, -0.19247518 },  { -0.13891908, 0.24966806, -0.95831485 },  { -0.20249908, 0.84436891, -0.49601942 },  { -0.57145277, 0.24966806, -0.78173371 },  { 0.08910684, 0.61721340, -0.78173371 },   { -0.61074737, 0.61721340, -0.49601942 } },
        { { 0.77638011, 1.07677429, -1.24382410 },   { 0.53014948, 0.78543027, -0.31943828 },   { 0.89384435, 0.13179079, -0.42857143 },   { 0.52489066, -0.46291005, -0.71428571 },  { -0.20775790, -0.40397141, -0.89086685 }, { -0.57145277, 0.24966806, -0.78173371 },  { -0.20249908, 0.84436891, -0.49601942 } },
        { { -1.58124531, -0.94283470, 0.37736632 },  { -0.87481777, -0.46291005, -0.14285714 }, { -0.34992711, -0.92582010, 0.14285714 },  { -0.08910684, -0.61721340, 0.78173371 },  { -0.45280171, 0.03642608, 0.89086685 },   { -0.93839777, 0.13179079, 0.31943828 } },
        { { -0.28184840, -0.75124815, -1.69937254 }, { -0.47507842, -0.40397141, -0.78173371 }, { -0.13891908, 0.24966806, -0.95831485 },  { 0.59372948, 0.19072943, -0.78173371 },   { 0.71037185, -0.49933613, -0.49601942 },  { 0.04981224, -0.86688146, -0.49601942 } },
        { { 0.16371997, -1.77859889, 0.34509289 },   { 0.34992711, -0.92582010, -0.14285714 },  { 0.61074737, -0.61721340, 0.49601942 },   { 0.13891908, -0.24966806, 0.95831485 },   { -0.59372948, -0.19072943, 0.78173371 },  { -0.85454974, -0.49933613, 0.14285714 },  { -0.38272145, -0.86688146, -0.31943828 } },
        { { -0.05431094, 0.09760867, 1.87595368 },   { 0.13891908, -0.24966806, 0.95831485 },   { 0.47507842, 0.40397141, 0.78173371 },    { -0.04981224, 0.86688146, 0.49601942 },   { -0.71037185, 0.49933613, 0.49601942 },   { -0.59372948, -0.19072943, 0.78173371 } },
        { { 1.36280256, -0.89453933, -0.80738832 },  { 0.93839777, -0.13179079, -0.31943828 },  { 0.76343421, -0.59470084, 0.25199029 },   { 0.10287460, -0.96224618, 0.25199029 },   { -0.38272145, -0.86688146, -0.31943828 }, { -0.20775790, -0.40397141, -0.89086685 }, { 0.45280171, -0.03642608, -0.89086685 } },
        { { 1.76121210, -0.42313481, 0.16851175 },   { 0.93839777, -0.13179079, -0.31943828 },  { 0.87481777, 0.46291005, 0.14285714 },    { 0.47507842, 0.40397141, 0.78173371 },    { 0.13891908, -0.24966806, 0.95831485 },   { 0.20249908, -0.84436891, 0.49601942 },   { 0.60223843, -0.78543027, -0.14285714 } },
        { { 1.05635465, 1.40574475, -0.66308061 },   { 0.34992711, 0.92582010, -0.14285714 },   { 0.87481777, 0.46291005, 0.14285714 },    { 0.93839777, -0.13179079, -0.31943828 },  { 0.45280171, -0.03642608, -0.89086685 },  { 0.08910684, 0.61721340, -0.78173371 } },
        { { 0.33258525, -0.12428176, 0.19663018 },   { 0.38272145, 0.86688146, 0.31943828 },    { -0.34992711, 0.92582010, 0.14285714 },   { 0.34992711, 0.92582010, -0.14285714 },   { -0.04981224, 0.86688146, 0.49601942 },   { -0.10287460, 0.96224618, -0.25199029 } },
        { { 1.16295630, 1.21415820, 0.83966175 },    { 0.38272145, 0.86688146, 0.31943828 },    { 0.20775790, 0.40397141, 0.89086685 },    { 0.57145277, -0.24966806, 0.78173371 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.85454974, 0.49933613, -0.14285714 } },
        { { -0.16667187, 0.31085066, 0.20078518 },   { -0.94690671, -0.03642608, -0.31943828 }, { -0.58321184, -0.69006556, -0.42857143 }, { -0.69985421, 0.00000000, -0.71428571 },  { -0.87481777, -0.46291005, -0.14285714 }, { -0.47507842, -0.40397141, -0.78173371 } },
        { { -1.36280256, 0.89453933, 0.80738832 },   { -0.93839777, 0.13179079, 0.31943828 },   { -0.45280171, 0.03642608, 0.89086685 },   { 0.20775790, 0.40397141, 0.89086685 },    { 0.38272145, 0.86688146, 0.31943828 },    { -0.10287460, 0.96224618, -0.25199029 },  { -0.76343421, 0.59470084, -0.25199029 } },
        { { -1.76121210, 0.42313481, -0.16851175 },  { -0.93839777, 0.13179079, 0.31943828 },   { -0.60223843, 0.78543027, 0.14285714 },   { -0.20249908, 0.84436891, -0.49601942 },  { -0.13891908, 0.24966806, -0.95831485 },  { -0.47507842, -0.40397141, -0.78173371 }, { -0.87481777, -0.46291005, -0.14285714 } },
        { { -0.10252043, -0.28919522, -0.26566524 }, { -0.97119211, 0.19072943, -0.14285714 },  { -0.60223843, 0.78543027, 0.14285714 },   { -0.93839777, 0.13179079, 0.31943828 },   { -0.76343421, 0.59470084, -0.25199029 },  { -0.71037185, 0.49933613, 0.49601942 } },
        { { -1.16295630, -1.21415820, -0.83966175 }, { -0.38272145, -0.86688146, -0.31943828 }, { -0.85454974, -0.49933613, 0.14285714 },  { -0.97119211, 0.19072943, -0.14285714 },  { -0.57145277, 0.24966806, -0.78173371 },  { -0.20775790, -0.40397141, -0.89086685 } },
        { { -0.33258525, 0.12428176, -0.19663018 },  { -0.38272145, -0.86688146, -0.31943828 }, { 0.10287460, -0.96224618, 0.25199029 },   { 0.04981224, -0.86688146, -0.49601942 },  { -0.34992711, -0.92582010, 0.14285714 },  { 0.34992711, -0.92582010, -0.14285714 } },
        { { 0.74176023, -0.14567201, -1.65465367 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.36895369, 0.59470084, -0.71428571 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.60223843, -0.78543027, -0.14285714 },  { 0.11664237, -0.69006556, -0.71428571 } },
        { { 0.08266586, -1.63292688, -0.79751081 },  { 0.34992711, -0.92582010, -0.14285714 },  { -0.34992711, -0.92582010, 0.14285714 },  { -0.87481777, -0.46291005, -0.14285714 }, { -0.69985421, 0.00000000, -0.71428571 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.52489066, -0.46291005, -0.71428571 } },
        { { -1.07608695, 1.15660641, -1.01782996 },  { -0.76343421, 0.59470084, -0.25199029 },  { -0.10287460, 0.96224618, -0.25199029 },  { 0.36895369, 0.59470084, -0.71428571 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.69985421, 0.00000000, -0.71428571 } },
        { { -0.07658765, -0.34278882, 0.20335312 },  { 0.11664237, -0.69006556, -0.71428571 },  { 0.45280171, -0.03642608, -0.89086685 },  { -0.20775790, -0.40397141, -0.89086685 }, { 0.52489066, -0.46291005, -0.71428571 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { -0.63334804, -1.68122878, -0.55137953 }, { -0.58321184, -0.69006556, -0.42857143 }, { 0.11664237, -0.69006556, -0.71428571 },  { 0.60223843, -0.78543027, -0.14285714 },  { 0.20249908, -0.84436891, 0.49601942 },   { -0.53014948, -0.78543027, 0.31943828 } }
    },
    ["星形截角立方体"] = {
        { { 1.48239190, 0.70710678, -0.13163493 },   { 0.87226042, 0.00000000, -0.48904168 },   { -0.48904168, 0.86285621, 0.12773958 },   { 0.56386979, -0.35740674, 0.74452084 },  { 0.43613021, 0.50544947, -0.74452084 },  { -0.43613021, 0.50544947, 0.74452084 },   { 0.92517189, -0.35740674, 0.12773958 },   { -0.12773958, 0.86285621, -0.48904168 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.90886772, 0.24727527, -1.35189789 },  { -0.83484636, -0.25272473, -0.48904168 }, { 0.21806510, 0.96753822, 0.12773958 },    { 0.43613021, -0.50544947, -0.74452084 }, { -0.92517189, 0.35740674, -0.12773958 }, { 0.78193490, 0.61013148, -0.12773958 },   { -0.27097657, -0.61013148, -0.74452084 }, { -0.48904168, 0.86285621, 0.12773958 },  { 0.87226042, 0.00000000, -0.48904168 } },
        { { 0.98561007, -0.76565503, -0.78312844 },  { 0.92517189, -0.35740674, 0.12773958 },   { -0.78193490, -0.61013148, 0.12773958 },  { -0.12773958, 0.86285621, -0.48904168 } },
        { { -1.62368121, 0.24727527, -0.13163493 },  { -0.83484636, -0.25272473, -0.48904168 }, { 0.00000000, 0.00000000, 1.00000000 },    { -0.12773958, 0.86285621, -0.48904168 }, { -0.78193490, -0.61013148, 0.12773958 }, { 0.27097657, 0.61013148, 0.74452084 },    { -0.56386979, 0.35740674, -0.74452084 },  { -0.43613021, -0.50544947, 0.74452084 }, { 0.21806510, 0.96753822, 0.12773958 } },
        { { 1.57076974, 0.11013148, -0.48514633 },   { 0.78193490, 0.61013148, -0.12773958 },   { 0.12773958, -0.86285621, 0.48904168 },   { 0.00000000, -0.00000000, -1.00000000 }, { 0.83484636, 0.25272473, 0.48904168 },   { -0.21806510, -0.96753822, -0.12773958 }, { 0.43613021, 0.50544947, -0.74452084 },   { 0.56386979, -0.35740674, 0.74452084 },  { -0.27097657, -0.61013148, -0.74452084 } },
        { { 1.25399901, -0.45460792, -0.62590985 },  { 0.48904168, -0.86285621, -0.12773958 },  { -0.56386979, 0.35740674, -0.74452084 },  { 0.27097657, 0.61013148, 0.74452084 } },
        { { -0.41429963, 0.67455144, -1.24269110 },  { 0.43613021, 0.50544947, -0.74452084 },   { -0.21806510, -0.96753822, -0.12773958 }, { -0.43613021, 0.50544947, 0.74452084 } },
        { { -1.17400127, -0.34970004, -1.10192758 }, { -0.56386979, 0.35740674, -0.74452084 },  { 0.48904168, -0.86285621, -0.12773958 },  { -0.87226042, -0.00000000, 0.48904168 }, { 0.00000000, -0.00000000, -1.00000000 }, { 0.12773958, -0.86285621, 0.48904168 },   { -0.92517189, 0.35740674, -0.12773958 },  { 0.43613021, -0.50544947, -0.74452084 }, { -0.43613021, -0.50544947, 0.74452084 } },
        { { 0.34499793, 0.11013148, 1.60737705 },    { 0.27097657, 0.61013148, 0.74452084 },    { -0.78193490, -0.61013148, 0.12773958 },  { 0.92517189, -0.35740674, 0.12773958 },  { -0.43613021, 0.50544947, 0.74452084 },  { -0.21806510, -0.96753822, -0.12773958 }, { 0.83484636, 0.25272473, 0.48904168 },    { -0.87226042, -0.00000000, 0.48904168 }, { 0.48904168, -0.86285621, -0.12773958 } },
        { { 0.68893567, 1.23832329, 0.40356917 },    { 0.83484636, 0.25272473, 0.48904168 },    { 0.00000000, -0.00000000, -1.00000000 },  { -0.87226042, -0.00000000, 0.48904168 } },
        { { 1.01817111, -0.98559856, -0.40356917 },  { 0.87226042, 0.00000000, -0.48904168 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.83484636, -0.25272473, -0.48904168 } },
        { { -1.03593390, -1.01837977, -0.24635057 }, { -0.27097657, -0.61013148, -0.74452084 }, { 0.56386979, -0.35740674, 0.74452084 },   { -0.48904168, 0.86285621, 0.12773958 } },
        { { 0.41429963, -0.67455144, 1.24269110 },   { -0.43613021, -0.50544947, 0.74452084 },  { 0.43613021, -0.50544947, -0.74452084 },  { 0.21806510, 0.96753822, 0.12773958 } },
        { { -0.98561007, 0.76565503, 0.78312844 },   { -0.92517189, 0.35740674, -0.12773958 },  { 0.12773958, -0.86285621, 0.48904168 },   { 0.78193490, 0.61013148, -0.12773958 } }
    },
    ["五角反棱柱"] = {
        { { 1.38555066, 0.35682209, 1.24186807 },    { 0.89442719, 0.00000000, 0.44721360 },   { 0.27639320, 0.85065081, 0.44721360 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.27639320, -0.85065081, 1.44721360 },   { 0.00000000, 0.00000000, 1.00000000 },   { -0.72360680, -0.52573111, 0.44721360 },  { -0.27639320, -0.85065081, -0.44721360 }, { 0.72360680, -0.52573111, -0.44721360 }, { 0.89442719, 0.00000000, 0.44721360 } },
        { { -0.18759247, 0.57735027, 1.79465447 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.27639320, 0.85065081, 0.44721360 },    { -0.72360680, 0.52573111, 0.44721360 } },
        { { -0.60706200, 0.00000000, 1.79465447 },   { 0.00000000, 0.00000000, 1.00000000 },   { -0.72360680, 0.52573111, 0.44721360 },   { -0.72360680, -0.52573111, 0.44721360 } },
        { { 1.87667414, -0.00000000, 0.25962112 },   { 0.89442719, 0.00000000, 0.44721360 },   { 0.72360680, -0.52573111, -0.44721360 },  { 0.72360680, 0.52573111, -0.44721360 } },
        { { -1.00000000, 1.37638192, 0.00000000 },   { -0.72360680, 0.52573111, 0.44721360 },  { 0.27639320, 0.85065081, 0.44721360 },    { 0.72360680, 0.52573111, -0.44721360 },   { 0.00000000, -0.00000000, -1.00000000 }, { -0.89442719, 0.00000000, -0.44721360 } },
        { { -1.51826127, -1.10308138, 0.25962112 },  { -0.72360680, -0.52573111, 0.44721360 }, { -0.89442719, 0.00000000, -0.44721360 },  { -0.27639320, -0.85065081, -0.44721360 } },
        { { 0.91119927, -1.10308138, -1.24186807 },  { 0.72360680, -0.52573111, -0.44721360 }, { -0.27639320, -0.85065081, -0.44721360 }, { 0.00000000, -0.00000000, -1.00000000 } },
        { { 1.68908166, 0.57735027, 0.63480607 },    { 0.89442719, 0.00000000, 0.44721360 },   { 0.72360680, 0.52573111, -0.44721360 },   { 0.27639320, 0.85065081, 0.44721360 } },
        { { -1.70585374, 0.52573111, 0.63480607 },   { -0.72360680, 0.52573111, 0.44721360 },  { -0.89442719, 0.00000000, -0.44721360 },  { -0.72360680, -0.52573111, 0.44721360 } },
        { { 1.33066880, -0.52573111, -1.24186807 },  { 0.72360680, -0.52573111, -0.44721360 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.72360680, 0.52573111, -0.44721360 } },
        { { -0.49112347, -0.35682209, -1.79465447 }, { 0.00000000, -0.00000000, -1.00000000 }, { -0.27639320, -0.85065081, -0.44721360 }, { -0.89442719, 0.00000000, -0.44721360 } }
    },
    ["四半六面体"] = {
        { { 1.00000000, 1.00000000, 0.00000000 },    { 1.00000000, 0.00000000, 0.00000000 },  { 0.00000000, 0.00000000, -1.00000000 }, { -1.00000000, 0.00000000, 0.00000000 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.00000000, -1.00000000, -1.00000000 },  { 0.00000000, -1.00000000, 0.00000000 }, { -1.00000000, 0.00000000, 0.00000000 }, { -0.00000000, 1.00000000, 0.00000000 }, { 1.00000000, 0.00000000, 0.00000000 } },
        { { -0.57735027, -0.57735027, -1.57735027 }, { 0.00000000, 0.00000000, -1.00000000 }, { 0.00000000, -1.00000000, 0.00000000 }, { -1.00000000, 0.00000000, 0.00000000 } },
        { { -1.57735027, 0.57735027, 0.57735027 },   { -1.00000000, 0.00000000, 0.00000000 }, { 0.00000000, 0.00000000, 1.00000000 },  { -0.00000000, 1.00000000, 0.00000000 } },
        { { 1.00000000, 0.00000000, -1.00000000 },   { 0.00000000, 0.00000000, -1.00000000 }, { -0.00000000, 1.00000000, 0.00000000 }, { 0.00000000, 0.00000000, 1.00000000 },  { 0.00000000, -1.00000000, 0.00000000 } },
        { { 0.42264973, -0.57735027, 0.57735027 },   { 1.00000000, 0.00000000, 0.00000000 },  { -0.00000000, 1.00000000, 0.00000000 }, { 0.00000000, 0.00000000, -1.00000000 } },
        { { 1.57735027, -0.57735027, 0.57735027 },   { 1.00000000, 0.00000000, 0.00000000 },  { 0.00000000, 0.00000000, 1.00000000 },  { 0.00000000, -1.00000000, 0.00000000 } }
    },
    ["小十二合六面体"] = {
        { { 0.58778525, 1.00000000, 0.80901699 },    { 0.58778525, 0.00000000, 0.80901699 },    { 0.95105652, 0.00000000, 0.30901699 },    { 0.95105652, 0.00000000, -0.30901699 },   { 0.58778525, 0.00000000, -0.80901699 },   { -0.00000000, 0.00000000, -1.00000000 },  { -0.58778525, 0.00000000, -0.80901699 },  { -0.95105652, 0.00000000, -0.30901699 }, { -0.95105652, 0.00000000, 0.30901699 },  { -0.58778525, 0.00000000, 0.80901699 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.41179776, -0.07851752, -0.02573111 },  { 0.68819096, -0.52573111, 0.50000000 },   { 0.52573111, -0.85065081, 0.00000000 },   { 0.16245985, -0.85065081, -0.50000000 },  { -0.26286556, -0.52573111, -0.80901699 }, { -0.58778525, 0.00000000, -0.80901699 },  { -0.68819096, 0.52573111, -0.50000000 },  { -0.52573111, 0.85065081, 0.00000000 },  { -0.16245985, 0.85065081, 0.50000000 },  { 0.26286556, 0.52573111, 0.80901699 },  { 0.58778525, 0.00000000, 0.80901699 } },
        { { -1.67466331, -0.44721360, 0.83474811 },  { -0.95105652, 0.00000000, 0.30901699 },   { -0.85065081, -0.52573111, -0.00000000 }, { -0.42532540, -0.85065081, 0.30901699 },  { -0.26286556, -0.52573111, 0.80901699 },  { -0.58778525, 0.00000000, 0.80901699 } },
        { { -0.43885305, 1.29786440, 1.35065081 },   { -0.16245985, 0.85065081, 0.50000000 },   { -0.68819096, 0.52573111, 0.50000000 },   { -0.58778525, 0.00000000, 0.80901699 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.26286556, 0.52573111, 0.80901699 } },
        { { 0.46910179, -1.29786440, 0.30901699 },   { -0.42532540, -0.85065081, 0.30901699 },  { -0.42532540, -0.85065081, -0.30901699 }, { -0.26286556, -0.52573111, -0.80901699 }, { -0.00000000, 0.00000000, -1.00000000 },  { 0.26286556, 0.52573111, -0.80901699 },   { 0.42532540, 0.85065081, -0.30901699 },   { 0.42532540, 0.85065081, 0.30901699 },   { 0.26286556, 0.52573111, 0.80901699 },   { 0.00000000, 0.00000000, 1.00000000 },  { -0.26286556, -0.52573111, 0.80901699 } },
        { { -0.13582155, -0.44721360, 0.28328588 },  { 0.58778525, 0.00000000, 0.80901699 },    { 0.26286556, 0.52573111, 0.80901699 },    { 0.42532540, 0.85065081, 0.30901699 },    { 0.85065081, 0.52573111, -0.00000000 },   { 0.95105652, 0.00000000, 0.30901699 } },
        { { 0.86417845, -0.44721360, 1.65966780 },   { 0.58778525, 0.00000000, 0.80901699 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.26286556, -0.52573111, 0.80901699 },  { 0.16245985, -0.85065081, 0.50000000 },   { 0.68819096, -0.52573111, 0.50000000 } },
        { { -0.98647235, -0.97294471, 0.28328588 },  { -0.26286556, -0.52573111, 0.80901699 },  { -0.58778525, 0.00000000, 0.80901699 },   { -0.68819096, 0.52573111, 0.50000000 },   { -0.52573111, 0.85065081, 0.00000000 },   { -0.16245985, 0.85065081, -0.50000000 },  { 0.26286556, 0.52573111, -0.80901699 },   { 0.58778525, 0.00000000, -0.80901699 },  { 0.68819096, -0.52573111, -0.50000000 }, { 0.52573111, -0.85065081, 0.00000000 }, { 0.16245985, -0.85065081, 0.50000000 } },
        { { 0.70171861, 0.40343721, 1.15966780 },    { 0.42532540, 0.85065081, 0.30901699 },    { -0.16245985, 0.85065081, 0.50000000 },   { -0.68819096, 0.52573111, 0.50000000 },   { -0.95105652, 0.00000000, 0.30901699 },   { -0.85065081, -0.52573111, -0.00000000 }, { -0.42532540, -0.85065081, -0.30901699 }, { 0.16245985, -0.85065081, -0.50000000 }, { 0.68819096, -0.52573111, -0.50000000 }, { 0.95105652, 0.00000000, -0.30901699 }, { 0.85065081, 0.52573111, -0.00000000 } },
        { { -0.20623623, -0.07851752, -0.50000000 }, { 0.68819096, -0.52573111, -0.50000000 },  { 0.52573111, -0.85065081, 0.00000000 },   { 0.68819096, -0.52573111, 0.50000000 },   { 0.95105652, 0.00000000, 0.30901699 },    { 0.95105652, 0.00000000, -0.30901699 } },
        { { -1.31139205, -0.44721360, -1.33474811 }, { -0.58778525, 0.00000000, -0.80901699 },  { -0.26286556, -0.52573111, -0.80901699 }, { -0.42532540, -0.85065081, -0.30901699 }, { -0.85065081, -0.52573111, -0.00000000 }, { -0.95105652, 0.00000000, -0.30901699 } },
        { { -0.43885305, 1.29786440, 0.35065081 },   { -0.16245985, 0.85065081, -0.50000000 },  { -0.68819096, 0.52573111, -0.50000000 },  { -0.95105652, 0.00000000, -0.30901699 },  { -0.85065081, -0.52573111, -0.00000000 }, { -0.42532540, -0.85065081, 0.30901699 },  { 0.16245985, -0.85065081, 0.50000000 },   { 0.68819096, -0.52573111, 0.50000000 },  { 0.95105652, 0.00000000, 0.30901699 },   { 0.85065081, 0.52573111, -0.00000000 }, { 0.42532540, 0.85065081, -0.30901699 } },
        { { 0.22744972, -0.44721360, 0.21671412 },   { 0.95105652, 0.00000000, -0.30901699 },   { 0.85065081, 0.52573111, -0.00000000 },   { 0.42532540, 0.85065081, -0.30901699 },   { 0.26286556, 0.52573111, -0.80901699 },   { 0.58778525, 0.00000000, -0.80901699 } },
        { { 0.52573111, -1.85065081, 0.00000000 },   { 0.52573111, -0.85065081, 0.00000000 },   { 0.16245985, -0.85065081, 0.50000000 },   { -0.42532540, -0.85065081, 0.30901699 },  { -0.42532540, -0.85065081, -0.30901699 }, { 0.16245985, -0.85065081, -0.50000000 } },
        { { -0.52573111, 1.85065081, 0.00000000 },   { -0.52573111, 0.85065081, 0.00000000 },   { -0.16245985, 0.85065081, 0.50000000 },   { 0.42532540, 0.85065081, 0.30901699 },    { 0.42532540, 0.85065081, -0.30901699 },   { -0.16245985, 0.85065081, -0.50000000 } },
        { { -0.53925876, -0.07851752, 0.04163381 },  { -0.26286556, -0.52573111, -0.80901699 }, { 0.16245985, -0.85065081, -0.50000000 },  { 0.68819096, -0.52573111, -0.50000000 },  { 0.58778525, 0.00000000, -0.80901699 },   { -0.00000000, 0.00000000, -1.00000000 } },
        { { -0.05662933, -0.44721360, -0.30901699 }, { -0.95105652, 0.00000000, -0.30901699 },  { -0.68819096, 0.52573111, -0.50000000 },  { -0.52573111, 0.85065081, 0.00000000 },   { -0.68819096, 0.52573111, 0.50000000 },   { -0.95105652, 0.00000000, 0.30901699 } },
        { { -0.31139205, -0.44721360, 0.04163381 },  { -0.58778525, 0.00000000, -0.80901699 },  { -0.00000000, 0.00000000, -1.00000000 },  { 0.26286556, 0.52573111, -0.80901699 },   { -0.16245985, 0.85065081, -0.50000000 },  { -0.68819096, 0.52573111, -0.50000000 } }
    },
    ["小斜方十二面体"] = {
        { { 0.59480098, 0.70710678, 1.58887234 },    { 0.43646635, 0.00000000, 0.89972058 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.61302070, 0.78847424, 0.05013971 },    { 0.21823318, 0.97460776, -0.05013971 },   { -0.21823318, 0.97460776, 0.05013971 },   { -0.52966304, 0.78847424, 0.31267464 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.39478752, 0.18613352, 0.89972058 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.53019603, 0.31506958, 0.49124313 },   { 0.41342686, 0.43585784, 0.79944116 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.61302070, 0.78847424, 0.05013971 },    { 0.75941596, 0.57054532, -0.31267464 },   { 0.86413240, 0.16648288, -0.47493015 },   { 0.88717189, -0.26937496, -0.37465073 },  { 0.81973413, -0.57054532, -0.05013971 },  { 0.68757805, -0.62199136, 0.37465073 },   { 0.54118279, -0.40406244, 0.73746507 },   { 0.43646635, 0.00000000, 0.89972058 } },
        { { -0.27020742, 0.00067939, -0.17296083 },  { -0.59710080, 0.48730388, 0.63718565 },   { -0.22535277, 0.73702820, 0.63718565 },   { -0.02303949, 0.43585784, 0.89972058 },   { -0.39478752, 0.18613352, 0.89972058 } },
        { { -1.02844113, -1.04582396, 1.10763920 },  { -0.55982213, -0.21792892, 0.79944116 },  { -0.86413240, -0.16648288, 0.47493015 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.81533398, -0.48730388, -0.31267464 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.08607710, -0.92316172, -0.37465073 }, { 0.21823318, -0.97460776, -0.05013971 },  { 0.31583002, -0.87171568, 0.37465073 },   { 0.16943475, -0.65378676, 0.73746507 },   { -0.16503460, -0.40406244, 0.89972058 } },
        { { -0.93983164, 0.85781646, 1.32633741 },   { -0.22535277, 0.73702820, 0.63718565 },   { -0.52966304, 0.78847424, 0.31267464 },   { -0.81973413, 0.57054532, 0.05013971 },   { -0.98476873, 0.16648288, -0.05013971 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.75941596, -0.57054532, 0.31267464 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.16503460, -0.40406244, 0.89972058 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.02303949, 0.43585784, 0.89972058 } },
        { { 1.11597613, -0.11487646, 1.62433762 },   { 0.43646635, 0.00000000, 0.89972058 },    { 0.54118279, -0.40406244, 0.73746507 },   { 0.85261266, -0.21792892, 0.47493015 },   { 0.74789622, 0.18613352, 0.63718565 } },
        { { 0.21853743, -0.22975292, -0.04881544 },  { 0.43646635, 0.00000000, 0.89972058 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.02303949, 0.43585784, 0.89972058 },   { 0.41342686, 0.43585784, 0.79944116 } },
        { { -0.60721572, 0.50236129, -0.02487353 },  { -0.39478752, 0.18613352, 0.89972058 },   { -0.02303949, 0.43585784, 0.89972058 },   { 0.41342686, 0.43585784, 0.79944116 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.85261266, -0.21792892, 0.47493015 },   { 0.68757805, -0.62199136, 0.37465073 },   { 0.31583002, -0.87171568, 0.37465073 },   { -0.12063633, -0.87171568, 0.47493015 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.55982213, -0.21792892, 0.79944116 } },
        { { 1.09732703, -1.23195748, 0.81022076 },   { 0.54118279, -0.40406244, 0.73746507 },   { 0.16943475, -0.65378676, 0.73746507 },   { -0.12063633, -0.87171568, 0.47493015 },  { -0.21823318, -0.97460776, 0.05013971 },  { -0.08607710, -0.92316172, -0.37465073 }, { 0.22535277, -0.73702820, -0.63718565 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.88717189, -0.26937496, -0.37465073 },  { 0.98476873, -0.16648288, 0.05013971 },   { 0.85261266, -0.21792892, 0.47493015 } },
        { { 1.12857900, 1.22365270, 1.06115765 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.41342686, 0.43585784, 0.79944116 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.81533398, 0.48730388, 0.31267464 } },
        { { 1.70127513, -0.98617226, 0.17377927 },   { 0.81973413, -0.57054532, -0.05013971 },  { 0.98476873, -0.16648288, 0.05013971 },   { 0.85261266, -0.21792892, 0.47493015 },   { 0.68757805, -0.62199136, 0.37465073 } },
        { { 1.28395299, 1.31519892, 0.00447660 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.96172924, 0.26937496, -0.05013971 },   { 0.86413240, 0.16648288, -0.47493015 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.16503460, 0.40406244, -0.89972058 },   { -0.16943475, 0.65378676, -0.73746507 },  { -0.31583002, 0.87171568, -0.37465073 },  { -0.21823318, 0.97460776, 0.05013971 },   { 0.08607710, 0.92316172, 0.37465073 },    { 0.48086462, 0.73702820, 0.47493015 } },
        { { -1.45482345, -0.98617226, 0.89890214 },  { -0.75941596, -0.57054532, 0.31267464 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.55982213, -0.21792892, 0.79944116 },  { -0.86413240, -0.16648288, 0.47493015 } },
        { { 0.01559345, 0.07235633, -0.31216881 },   { -0.21823318, 0.97460776, 0.05013971 },   { 0.08607710, 0.92316172, 0.37465073 },    { -0.22535277, 0.73702820, 0.63718565 },   { -0.52966304, 0.78847424, 0.31267464 } },
        { { -1.76335703, 0.44975706, -0.25805833 },  { -0.81973413, 0.57054532, 0.05013971 },   { -0.68757805, 0.62199136, -0.37465073 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.43646635, -0.00000000, -0.89972058 }, { -0.41342686, -0.43585784, -0.79944116 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.61302070, -0.78847424, -0.05013971 }, { -0.75941596, -0.57054532, 0.31267464 },  { -0.86413240, -0.16648288, 0.47493015 },  { -0.88717189, 0.26937496, 0.37465073 } },
        { { 0.01884957, -1.32628527, 1.46208211 },   { 0.16943475, -0.65378676, 0.73746507 },   { -0.16503460, -0.40406244, 0.89972058 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.12063633, -0.87171568, 0.47493015 } },
        { { 0.16678714, -0.00135877, -0.27405869 },  { 0.21823318, -0.97460776, -0.05013971 },  { -0.21823318, -0.97460776, 0.05013971 },  { -0.12063633, -0.87171568, 0.47493015 },  { 0.31583002, -0.87171568, 0.37465073 } },
        { { 1.64542894, 1.04492593, 0.31267464 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.96172924, 0.26937496, -0.05013971 },   { 0.75941596, 0.57054532, -0.31267464 },   { 0.61302070, 0.78847424, 0.05013971 } },
        { { -1.83874016, -0.16648288, 0.69884913 },  { -0.86413240, -0.16648288, 0.47493015 },  { -0.88717189, 0.26937496, 0.37465073 },   { -0.98476873, 0.16648288, -0.05013971 },  { -0.96172924, -0.26937496, 0.05013971 } },
        { { 0.21719048, 0.23085219, -0.04963388 },   { -0.52966304, 0.78847424, 0.31267464 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.81973413, 0.57054532, 0.05013971 } },
        { { -1.44331613, 1.09727000, 0.30189504 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.22535277, 0.73702820, 0.63718565 },   { 0.08607710, 0.92316172, 0.37465073 },    { 0.21823318, 0.97460776, -0.05013971 },   { 0.12063633, 0.87171568, -0.47493015 },   { -0.16943475, 0.65378676, -0.73746507 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.85261266, 0.21792892, -0.47493015 },  { -0.98476873, 0.16648288, -0.05013971 } },
        { { 0.45459120, 1.82541316, 0.59856971 },    { 0.08607710, 0.92316172, 0.37465073 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.61302070, 0.78847424, 0.05013971 },    { 0.21823318, 0.97460776, -0.05013971 } },
        { { -0.14975272, 0.07031817, -0.27487713 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.52966304, -0.78847424, -0.31267464 },  { 0.81973413, -0.57054532, -0.05013971 },  { 0.88717189, -0.26937496, -0.37465073 } },
        { { 1.67620811, 0.14858670, -0.73929147 },   { 0.96172924, 0.26937496, -0.05013971 },   { 0.98476873, -0.16648288, 0.05013971 },   { 0.81973413, -0.57054532, -0.05013971 },  { 0.52966304, -0.78847424, -0.31267464 },  { 0.22535277, -0.73702820, -0.63718565 },  { 0.02303949, -0.43585784, -0.89972058 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.16503460, 0.40406244, -0.89972058 },   { 0.45510569, 0.62199136, -0.63718565 },   { 0.75941596, 0.57054532, -0.31267464 } },
        { { 0.75543543, 0.21980290, 0.05196610 },    { 0.59710080, -0.48730388, -0.63718565 },  { 0.39478752, -0.18613352, -0.89972058 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.43646635, -0.00000000, -0.89972058 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.61302070, -0.78847424, -0.05013971 }, { -0.21823318, -0.97460776, 0.05013971 },  { 0.21823318, -0.97460776, -0.05013971 },  { 0.52966304, -0.78847424, -0.31267464 } },
        { { -1.73415366, 0.63355586, -0.69884913 },  { -0.85261266, 0.21792892, -0.47493015 },  { -0.98476873, 0.16648288, -0.05013971 },  { -0.81973413, 0.57054532, 0.05013971 },   { -0.68757805, 0.62199136, -0.37465073 } },
        { { 0.17208237, -0.10153331, -0.25101117 },  { 0.12063633, 0.87171568, -0.47493015 },   { 0.21823318, 0.97460776, -0.05013971 },   { -0.21823318, 0.97460776, 0.05013971 },   { -0.31583002, 0.87171568, -0.37465073 } },
        { { -0.90000625, 0.93821913, -1.29924483 },  { -0.68757805, 0.62199136, -0.37465073 },  { -0.31583002, 0.87171568, -0.37465073 },  { 0.12063633, 0.87171568, -0.47493015 },   { 0.45510569, 0.62199136, -0.63718565 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.39478752, -0.18613352, -0.89972058 },  { 0.02303949, -0.43585784, -0.89972058 },  { -0.41342686, -0.43585784, -0.79944116 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.85261266, 0.21792892, -0.47493015 } },
        { { 0.23428752, 0.05076665, -0.21321366 },   { -0.41342686, -0.43585784, -0.79944116 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.48086462, -0.73702820, -0.47493015 } },
        { { 0.16872492, -0.24914406, 0.11129735 },   { 0.86413240, 0.16648288, -0.47493015 },   { 0.75941596, 0.57054532, -0.31267464 },   { 0.45510569, 0.62199136, -0.63718565 },   { 0.55982213, 0.21792892, -0.79944116 } },
        { { 0.76348967, -1.69072568, -0.67498316 },  { 0.52966304, -0.78847424, -0.31267464 },  { 0.21823318, -0.97460776, -0.05013971 },  { -0.08607710, -0.92316172, -0.37465073 }, { 0.22535277, -0.73702820, -0.63718565 } },
        { { -1.13933360, 1.29448987, -0.96087823 },  { -0.68757805, 0.62199136, -0.37465073 },  { -0.31583002, 0.87171568, -0.37465073 },  { -0.16943475, 0.65378676, -0.73746507 },  { -0.54118279, 0.40406244, -0.73746507 } },
        { { -0.29509798, -0.11487646, -0.05146398 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.39478752, -0.18613352, -0.89972058 },  { 0.55982213, 0.21792892, -0.79944116 },   { 0.16503460, 0.40406244, -0.89972058 } },
        { { 0.72168091, -0.67275801, -1.70986706 },  { 0.39478752, -0.18613352, -0.89972058 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.22535277, -0.73702820, -0.63718565 },  { 0.02303949, -0.43585784, -0.89972058 } },
        { { -0.21792892, -0.22975292, -1.94853602 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.02303949, -0.43585784, -0.89972058 },  { -0.41342686, -0.43585784, -0.79944116 }, { -0.43646635, -0.00000000, -0.89972058 } },
        { { -0.68988550, 0.07125706, 1.84825660 },   { -0.39478752, 0.18613352, 0.89972058 },   { -0.55982213, -0.21792892, 0.79944116 },  { -0.16503460, -0.40406244, 0.89972058 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.23582251, 0.05050715, -0.21157677 },   { 0.68757805, -0.62199136, 0.37465073 },   { 0.31583002, -0.87171568, 0.37465073 },   { 0.16943475, -0.65378676, 0.73746507 },   { 0.54118279, -0.40406244, 0.73746507 } },
        { { 0.21707426, -0.23085219, -0.05013971 },  { -0.61302070, -0.78847424, -0.05013971 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.96172924, -0.26937496, 0.05013971 },  { -0.75941596, -0.57054532, 0.31267464 } },
        { { 1.86177965, -0.26937496, -0.59856971 },  { 0.88717189, -0.26937496, -0.37465073 },  { 0.86413240, 0.16648288, -0.47493015 },   { 0.96172924, 0.26937496, -0.05013971 },   { 0.98476873, -0.16648288, 0.05013971 } },
        { { -0.84937872, -1.63927964, -0.69884913 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.08607710, -0.92316172, -0.37465073 }, { -0.21823318, -0.97460776, 0.05013971 },  { -0.61302070, -0.78847424, -0.05013971 } },
        { { -0.06838644, -0.30100998, 0.08743139 },  { -0.74789622, -0.18613352, -0.63718565 }, { -0.43646635, -0.00000000, -0.89972058 }, { -0.54118279, 0.40406244, -0.73746507 },  { -0.85261266, 0.21792892, -0.47493015 } },
        { { 0.31561978, 1.07656095, -1.62433762 },   { 0.16503460, 0.40406244, -0.89972058 },   { -0.16943475, 0.65378676, -0.73746507 },  { 0.12063633, 0.87171568, -0.47493015 },   { 0.45510569, 0.62199136, -0.63718565 } }
    },
    ["大截角大二十面体"] = {
        { { 1.00499930, 0.93417236, 0.86337118 },    { 0.83561504, 0.00000000, 0.54931549 },    { 0.88881113, 0.29338214, -0.35205354 },   { 0.10639218, 0.58676429, -0.80273805 },   { -0.72922286, 0.58676429, -0.35205354 },  { -0.78241895, 0.29338214, 0.54931549 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.64288434, -1.36464195, 0.59377054 },   { 0.11316521, -0.54941029, 0.82785383 },   { -0.55608852, -0.80543843, 0.20502316 },  { -0.50289243, -0.51205628, -0.69634587 }, { 0.21955740, 0.03735400, -0.97488421 },   { 0.88881113, 0.29338214, -0.35205354 },   { 0.83561504, 0.00000000, 0.54931549 } },
        { { -1.66393547, 0.93725170, -0.29313905 },  { -0.72922286, 0.58676429, -0.35205354 },  { -0.96811118, -0.14396613, 0.20502316 },  { -0.63477785, 0.74499838, 0.20502316 },   { -0.93523419, 0.03735400, -0.35205354 },  { -0.78241895, 0.29338214, 0.54931549 } },
        { { 1.41191978, -0.53947895, -0.58613683 },  { 0.47678847, -0.80543843, -0.35205354 },  { 0.14086807, -0.17250205, -0.97488421 },  { -0.04223709, 0.71646246, -0.69634587 },  { 0.11057815, 0.97249061, 0.20502316 },    { 0.44649855, 0.33955423, 0.82785383 },    { 0.62960371, -0.54941029, 0.54931549 } },
        { { 1.30297134, -0.17524370, 1.41584173 },   { 0.83561504, 0.00000000, 0.54931549 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.62960371, -0.54941029, 0.54931549 },   { 0.44649855, 0.33955423, 0.82785383 },    { 0.11316521, -0.54941029, 0.82785383 } },
        { { 0.14301727, -1.36464195, 0.86337118 },   { 0.62960371, -0.54941029, 0.54931549 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.78241895, 0.29338214, 0.54931549 },   { -0.93523419, 0.03735400, -0.35205354 },  { -0.30563048, -0.51205628, -0.80273805 }, { 0.47678847, -0.80543843, -0.35205354 } },
        { { -1.14747903, 0.11072529, -1.13979962 },  { -0.50289243, -0.51205628, -0.69634587 }, { -0.92488591, -0.35382219, 0.13926917 },  { -0.62442957, 0.35382219, 0.69634587 },   { 0.09802025, 0.90323248, 0.41780752 },    { 0.52001374, 0.74499838, -0.41780752 },   { 0.21955740, 0.03735400, -0.97488421 } },
        { { 0.28123149, -0.60237571, -1.47856814 },  { 0.70311890, -0.14396613, -0.69634587 },  { 0.46423058, -0.87469656, -0.13926917 },  { -0.37138446, -0.87469656, 0.31141534 },  { -0.96811118, -0.14396613, 0.20502316 },  { -0.72922286, 0.58676429, -0.35205354 },  { 0.10639218, 0.58676429, -0.80273805 } },
        { { -1.62393321, -0.80653973, -0.66737328 }, { -0.89200892, -0.17250205, -0.41780752 }, { -0.29528220, -0.90323248, -0.31141534 }, { -0.92488591, -0.35382219, 0.13926917 },  { -0.50289243, -0.51205628, -0.69634587 }, { -0.55608852, -0.80543843, 0.20502316 } },
        { { -1.08927163, -0.09853483, 1.19661589 },  { -0.96811118, -0.14396613, 0.20502316 },  { -0.37138446, -0.87469656, 0.31141534 },  { 0.55867559, -0.71646246, 0.41780752 },   { 0.89200892, 0.17250205, 0.41780752 },    { 0.29528220, 0.90323248, 0.31141534 },    { -0.63477785, 0.74499838, 0.20502316 } },
        { { 0.81794602, -0.98785987, -1.44504314 },  { 0.62442957, -0.35382219, -0.69634587 },  { -0.09802025, -0.90323248, -0.41780752 }, { 0.14086807, -0.17250205, -0.97488421 },  { 0.47678847, -0.80543843, -0.35205354 },  { -0.30563048, -0.51205628, -0.80273805 } },
        { { -0.17683905, 1.67541984, -0.94591162 },  { -0.04223709, 0.71646246, -0.69634587 },  { -0.46423058, 0.87469656, 0.13926917 },   { 0.37138446, 0.87469656, -0.31141534 },   { -0.55867559, 0.71646246, -0.41780752 },  { 0.11057815, 0.97249061, 0.20502316 } },
        { { -0.99316536, -0.94866378, -0.86126127 }, { -0.09802025, -0.90323248, -0.41780752 }, { -0.52001374, -0.74499838, 0.41780752 },  { -0.70311890, 0.14396613, 0.69634587 },   { -0.46423058, 0.87469656, 0.13926917 },   { -0.04223709, 0.71646246, -0.69634587 },  { 0.14086807, -0.17250205, -0.97488421 } },
        { { 0.66907412, 0.93725170, -1.55143532 },   { 0.10639218, 0.58676429, -0.80273805 },   { 0.88881113, 0.29338214, -0.35205354 },   { 0.21955740, 0.03735400, -0.97488421 },   { 0.52001374, 0.74499838, -0.41780752 },   { 0.70311890, -0.14396613, -0.69634587 } },
        { { -1.26537415, -0.53947895, 0.85784737 },  { -0.55608852, -0.80543843, 0.20502316 },  { 0.11316521, -0.54941029, 0.82785383 },   { 0.44649855, 0.33955423, 0.82785383 },    { 0.11057815, 0.97249061, 0.20502316 },    { -0.55867559, 0.71646246, -0.41780752 },  { -0.89200892, -0.17250205, -0.41780752 } },
        { { -0.32210570, 0.11072529, -1.58496032 },  { -0.30563048, -0.51205628, -0.80273805 }, { -0.93523419, 0.03735400, -0.35205354 },  { -0.63477785, 0.74499838, 0.20502316 },   { 0.29528220, 0.90323248, 0.31141534 },    { 0.92488591, 0.35382219, -0.13926917 },   { 0.62442957, -0.35382219, -0.69634587 } },
        { { -0.81794602, 0.98785987, 1.44504314 },   { -0.62442957, 0.35382219, 0.69634587 },   { 0.30563048, 0.51205628, 0.80273805 },    { -0.47678847, 0.80543843, 0.35205354 },   { -0.14086807, 0.17250205, 0.97488421 },   { 0.09802025, 0.90323248, 0.41780752 } },
        { { -0.27880698, -1.52601405, 0.47080693 },  { -0.29528220, -0.90323248, -0.31141534 }, { 0.63477785, -0.74499838, -0.20502316 },  { 0.93523419, -0.03735400, 0.35205354 },   { 0.30563048, 0.51205628, 0.80273805 },    { -0.62442957, 0.35382219, 0.69634587 },   { -0.92488591, -0.35382219, 0.13926917 } },
        { { 0.17683905, -1.67541984, 0.94591162 },   { 0.04223709, -0.71646246, 0.69634587 },   { -0.11057815, -0.97249061, -0.20502316 }, { 0.55867559, -0.71646246, 0.41780752 },   { -0.37138446, -0.87469656, 0.31141534 },  { 0.46423058, -0.87469656, -0.13926917 } },
        { { 1.26796122, -0.98242195, -0.23501669 },  { 0.55867559, -0.71646246, 0.41780752 },   { -0.11057815, -0.97249061, -0.20502316 }, { -0.44649855, -0.33955423, -0.82785383 }, { -0.11316521, 0.54941029, -0.82785383 },  { 0.55608852, 0.80543843, -0.20502316 },   { 0.89200892, 0.17250205, 0.41780752 } },
        { { 1.14747903, -0.11072529, 1.13979962 },   { 0.50289243, 0.51205628, 0.69634587 },    { -0.21955740, -0.03735400, 0.97488421 },  { -0.52001374, -0.74499838, 0.41780752 },  { -0.09802025, -0.90323248, -0.41780752 }, { 0.62442957, -0.35382219, -0.69634587 },  { 0.92488591, 0.35382219, -0.13926917 } },
        { { -0.04234317, 1.33310613, 0.92149144 },   { -0.46423058, 0.87469656, 0.13926917 },   { -0.70311890, 0.14396613, 0.69634587 },   { -0.10639218, -0.58676429, 0.80273805 },  { 0.72922286, -0.58676429, 0.35205354 },   { 0.96811118, 0.14396613, -0.20502316 },   { 0.37138446, 0.87469656, -0.31141534 } },
        { { -0.78223934, -0.38784141, 1.72358149 },  { -0.21955740, -0.03735400, 0.97488421 },  { -0.88881113, -0.29338214, 0.35205354 },  { -0.10639218, -0.58676429, 0.80273805 },  { -0.70311890, 0.14396613, 0.69634587 },   { -0.52001374, -0.74499838, 0.41780752 } },
        { { 1.35937569, -0.82926525, 0.30418458 },   { 0.46423058, -0.87469656, -0.13926917 },  { 0.70311890, -0.14396613, -0.69634587 },  { 0.52001374, 0.74499838, -0.41780752 },   { 0.09802025, 0.90323248, 0.41780752 },    { -0.14086807, 0.17250205, 0.97488421 },   { 0.04223709, -0.71646246, 0.69634587 } },
        { { -0.17412175, -0.94866378, -1.30300807 }, { -0.29528220, -0.90323248, -0.31141534 }, { -0.89200892, -0.17250205, -0.41780752 }, { -0.55867559, 0.71646246, -0.41780752 },  { 0.37138446, 0.87469656, -0.31141534 },   { 0.96811118, 0.14396613, -0.20502316 },   { 0.63477785, -0.74499838, -0.20502316 } },
        { { 1.65681020, 0.98785987, 0.11029659 },    { 0.92488591, 0.35382219, -0.13926917 },   { 0.29528220, 0.90323248, 0.31141534 },    { 0.89200892, 0.17250205, 0.41780752 },    { 0.55608852, 0.80543843, -0.20502316 },   { 0.50289243, 0.51205628, 0.69634587 } },
        { { 0.79221691, 1.32728795, 0.48868236 },    { 0.30563048, 0.51205628, 0.80273805 },    { 0.93523419, -0.03735400, 0.35205354 },   { 0.78241895, -0.29338214, -0.54931549 },  { -0.00000000, -0.00000000, -1.00000000 }, { -0.62960371, 0.54941029, -0.54931549 },  { -0.47678847, 0.80543843, 0.35205354 } },
        { { -0.91385485, -0.16431053, -1.69438008 }, { -0.44649855, -0.33955423, -0.82785383 }, { -0.62960371, 0.54941029, -0.54931549 },  { -0.00000000, -0.00000000, -1.00000000 }, { -0.83561504, -0.00000000, -0.54931549 }, { -0.11316521, 0.54941029, -0.82785383 } },
        { { -0.27577644, -1.52093665, 0.48868236 },  { -0.10639218, -0.58676429, 0.80273805 },  { -0.88881113, -0.29338214, 0.35205354 },  { -0.83561504, -0.00000000, -0.54931549 }, { -0.00000000, -0.00000000, -1.00000000 }, { 0.78241895, -0.29338214, -0.54931549 },  { 0.72922286, -0.58676429, 0.35205354 } },
        { { 1.86994680, -0.38784141, 0.29313905 },   { 0.93523419, -0.03735400, 0.35205354 },   { 0.63477785, -0.74499838, -0.20502316 },  { 0.96811118, 0.14396613, -0.20502316 },   { 0.72922286, -0.58676429, 0.35205354 },   { 0.78241895, -0.29338214, -0.54931549 } },
        { { -1.41191978, 0.53947895, 0.58613683 },   { -0.47678847, 0.80543843, 0.35205354 },   { -0.62960371, 0.54941029, -0.54931549 },  { -0.44649855, -0.33955423, -0.82785383 }, { -0.11057815, -0.97249061, -0.20502316 }, { 0.04223709, -0.71646246, 0.69634587 },   { -0.14086807, 0.17250205, 0.97488421 } },
        { { -0.64288434, 1.36464195, -0.59377054 },  { -0.11316521, 0.54941029, -0.82785383 },  { -0.83561504, -0.00000000, -0.54931549 }, { -0.88881113, -0.29338214, 0.35205354 },  { -0.21955740, -0.03735400, 0.97488421 },  { 0.50289243, 0.51205628, 0.69634587 },    { 0.55608852, 0.80543843, -0.20502316 } }
    },
    ["小反屈扭棱二十面截半二十面体"] = {
        { { 0.69428772, 0.97754120, -0.58994342 },   { 0.87574654, 0.00000000, -0.48277116 },   { -0.81740448, -0.31429591, -0.48277116 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.71902976, -0.55013812, 1.42466959 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.22902040, -0.84527017, -0.48277116 },  { 0.73420415, 0.52240570, 0.43363181 },   { -0.31222073, -0.84527017, 0.43363181 },  { 0.87574654, 0.00000000, -0.48277116 } },
        { { 0.52019898, -0.84729400, 0.89282774 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.81740448, -0.31429591, -0.48277116 }, { 0.65015178, 0.58671516, -0.48277116 } },
        { { -0.78962803, 0.60415369, 0.89282774 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.65015178, 0.58671516, -0.48277116 },   { -0.39627311, -0.78096071, -0.48277116 } },
        { { 0.95384736, -0.28051618, 0.89282774 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.39627311, -0.78096071, -0.48277116 }, { 0.08959517, 0.87115137, -0.48277116 } },
        { { -0.99097644, -0.08049720, 0.89282774 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.08959517, 0.87115137, -0.48277116 },   { 0.22902040, -0.84527017, -0.48277116 } },
        { { 0.30347596, -0.08049720, -1.29887567 },  { 0.87574654, 0.00000000, -0.48277116 },   { -0.31222073, -0.84527017, 0.43363181 },  { -0.37953121, 0.87115137, 0.31153065 } },
        { { 1.24238080, -0.28051618, 0.40429704 },   { 0.87574654, 0.00000000, -0.48277116 },   { -0.37953121, 0.87115137, 0.31153065 },   { -0.61409440, -0.78096071, -0.11396681 } },
        { { 0.40068116, 0.60415369, -1.12254550 },   { 0.87574654, 0.00000000, -0.48277116 },   { -0.61409440, -0.78096071, -0.11396681 }, { -0.10891065, 0.58671516, 0.80243616 } },
        { { -0.59081205, 0.42010498, -1.12254550 },  { -0.81740448, -0.31429591, -0.48277116 }, { -0.10891065, 0.58671516, 0.80243616 },   { 0.85346186, -0.50854146, -0.11396681 } },
        { { -0.91952541, -1.30723776, -0.54308529 }, { -0.81740448, -0.31429591, -0.48277116 }, { 0.85346186, -0.50854146, -0.11396681 },  { -0.72043146, -0.38849111, 0.57450254 }, { 0.15531508, -0.38849111, -0.90826862 },  { 0.31222073, -0.50854146, 0.80243616 } },
        { { 0.70222338, -0.18008165, -1.12254550 },  { 0.65015178, 0.58671516, -0.48277116 },   { 0.31222073, -0.50854146, 0.80243616 },   { -0.97911440, 0.16836435, -0.11396681 } },
        { { 0.73440540, 1.04059987, 0.40429704 },    { 0.65015178, 0.58671516, -0.48277116 },   { -0.97911440, 0.16836435, -0.11396681 },  { 0.30187367, -0.90101107, 0.31153065 } },
        { { 0.22695341, -1.25779865, -1.10262138 },  { -0.39627311, -0.78096071, -0.48277116 }, { 0.65015178, 0.58671516, -0.48277116 },   { 0.30187367, -0.90101107, 0.31153065 },  { -0.18102540, 0.13850466, -0.97367667 },  { 0.94859981, -0.05574089, 0.31153065 } },
        { { -0.81232888, -0.98097969, 0.40429704 },  { -0.39627311, -0.78096071, -0.48277116 }, { 0.94859981, -0.05574089, 0.31153065 },   { -0.41855779, 0.90101107, -0.11396681 } },
        { { 0.35745631, -0.63069173, -1.12254550 },  { -0.39627311, -0.78096071, -0.48277116 }, { -0.41855779, 0.90101107, -0.11396681 },  { 0.57249423, -0.16836435, 0.80243616 } },
        { { 1.02127610, 1.22938712, -0.54308529 },   { 0.08959517, 0.87115137, -0.48277116 },   { 0.57249423, -0.16836435, 0.80243616 },   { 0.41558859, -0.04831400, -0.90826862 }, { 0.18656819, 0.79695617, 0.57450254 },    { 0.71403663, -0.69077005, -0.11396681 } },
        { { -0.55999104, 0.46038800, -1.12254550 },  { 0.08959517, 0.87115137, -0.48277116 },   { 0.71403663, -0.69077005, -0.11396681 },  { -0.59477892, -0.04831400, 0.80243616 } },
        { { -0.47834494, -0.54473222, -1.12254550 }, { 0.22902040, -0.84527017, -0.48277116 },  { -0.59477892, -0.04831400, 0.80243616 },  { 0.59318835, 0.79695617, -0.11396681 } },
        { { 0.59565465, -1.12578635, 0.40429704 },   { 0.22902040, -0.84527017, -0.48277116 },  { 0.59318835, 0.79695617, -0.11396681 },   { -0.94008782, 0.13850466, 0.31153065 } },
        { { 0.15705921, -0.27186368, -1.29887567 },  { 0.22902040, -0.84527017, -0.48277116 },  { -0.94008782, 0.13850466, 0.31153065 },   { 0.73420415, 0.52240570, 0.43363181 } },
        { { -1.06166222, -0.27186368, 0.76460378 },  { -0.31222073, -0.84527017, 0.43363181 },  { 0.73420415, 0.52240570, 0.43363181 },    { -0.18102540, 0.13850466, -0.97367667 } },
        { { 0.64162663, -1.12578635, 0.32645955 },   { -0.31222073, -0.84527017, 0.43363181 },  { -0.18102540, 0.13850466, -0.97367667 },  { 0.18656819, 0.79695617, 0.57450254 } },
        { { -1.21399648, -0.54473222, 0.12302366 },  { -0.31222073, -0.84527017, 0.43363181 },  { 0.18656819, 0.79695617, 0.57450254 },    { 0.41558859, -0.04831400, -0.90826862 } },
        { { -1.25341287, 0.46038800, 0.05152237 },   { -0.37953121, 0.87115137, 0.31153065 },   { 0.41558859, -0.04831400, -0.90826862 },  { 0.24491025, -0.69077005, 0.68033500 } },
        { { 0.01743758, 1.22938712, 1.15656493 },    { -0.37953121, 0.87115137, 0.31153065 },   { 0.24491025, -0.69077005, 0.68033500 },   { 0.59318835, 0.79695617, -0.11396681 },  { -0.59477892, -0.04831400, 0.80243616 },  { 0.97911440, -0.16836435, 0.11396681 } },
        { { -0.81049575, -0.63069173, 0.85497372 },  { -0.61409440, -0.78096071, -0.11396681 }, { 0.97911440, -0.16836435, 0.11396681 },   { -0.30187367, 0.90101107, -0.31153065 } },
        { { -0.03810722, -0.98097969, -0.90657716 }, { -0.61409440, -0.78096071, -0.11396681 }, { -0.30187367, 0.90101107, -0.31153065 },  { 0.73077852, -0.05574089, 0.68033500 } },
        { { -0.35086654, 0.10987722, 1.64747044 },   { -0.10891065, 0.58671516, 0.80243616 },   { -0.61409440, -0.78096071, -0.11396681 }, { 0.73077852, -0.05574089, 0.68033500 },  { -0.94008782, 0.13850466, 0.31153065 },   { 0.41855779, -0.90101107, 0.11396681 } },
        { { 0.70861148, 1.04059987, 0.44797004 },    { -0.10891065, 0.58671516, 0.80243616 },   { 0.41855779, -0.90101107, 0.11396681 },   { -0.57249423, 0.16836435, -0.80243616 } },
        { { 1.27216772, 0.39922796, -0.08866687 },   { 0.85346186, -0.50854146, -0.11396681 },  { -0.57249423, 0.16836435, -0.80243616 },  { -0.41558859, 0.04831400, 0.90826862 } },
        { { 0.25329717, -1.22558827, -0.46843294 },  { 0.85346186, -0.50854146, -0.11396681 },  { -0.41558859, 0.04831400, 0.90826862 },   { -0.24491025, 0.69077005, -0.68033500 } },
        { { 1.20143700, 0.13298809, 0.56966550 },    { 0.85346186, -0.50854146, -0.11396681 },  { -0.24491025, 0.69077005, -0.68033500 },  { -0.72043146, -0.38849111, 0.57450254 } },
        { { 1.07890173, 0.13298809, 0.77713622 },    { 0.31222073, -0.50854146, 0.80243616 },   { 0.15531508, -0.38849111, -0.90826862 },  { -0.71403663, 0.69077005, 0.11396681 } },
        { { -0.28794395, -1.22558827, 0.44797004 },  { 0.31222073, -0.50854146, 0.80243616 },   { -0.71403663, 0.69077005, 0.11396681 },   { 0.59477892, 0.04831400, -0.80243616 } },
        { { -1.37608319, -0.18987139, -0.95900109 }, { -0.97911440, 0.16836435, -0.11396681 },  { 0.59477892, 0.04831400, -0.80243616 },   { -0.59318835, -0.79695617, 0.11396681 }, { -0.24491025, 0.69077005, -0.68033500 },  { 0.37953121, -0.87115137, -0.31153065 } },
        { { -1.02424800, -0.07477596, 0.85497372 },  { -0.97911440, 0.16836435, -0.11396681 },  { 0.37953121, -0.87115137, -0.31153065 },  { 0.61409440, 0.78096071, 0.11396681 } },
        { { -0.27411351, -0.70099209, 1.10414100 },  { 0.30187367, -0.90101107, 0.31153065 },   { 0.61409440, 0.78096071, 0.11396681 },    { -0.73077852, 0.05574089, -0.68033500 } },
        { { 0.60491260, 0.44789382, 1.10414100 },    { 0.94859981, -0.05574089, 0.31153065 },   { -0.24491025, 0.69077005, -0.68033500 },  { -0.59318835, -0.79695617, 0.11396681 } },
        { { -0.19568196, 1.00815871, 0.85497372 },   { -0.41855779, 0.90101107, -0.11396681 },  { -0.59318835, -0.79695617, 0.11396681 },  { 0.94008782, -0.13850466, -0.31153065 } },
        { { -0.17660189, 1.37784900, -0.95900109 },  { -0.41855779, 0.90101107, -0.11396681 },  { 0.94008782, -0.13850466, -0.31153065 },  { -0.73077852, 0.05574089, -0.68033500 }, { 0.61409440, 0.78096071, 0.11396681 },    { 0.10891065, -0.58671516, -0.80243616 } },
        { { 1.10763573, 0.59843245, 0.44797004 },    { 0.57249423, -0.16836435, 0.80243616 },   { 0.10891065, -0.58671516, -0.80243616 },  { -0.85346186, 0.50854146, 0.11396681 } },
        { { 1.24917813, 0.07602675, -0.46843294 },   { 0.71403663, -0.69077005, -0.11396681 },  { -0.73077852, 0.05574089, -0.68033500 },  { -0.15531508, 0.38849111, 0.90826862 } },
        { { -0.05264437, -1.33229960, -0.08866687 }, { 0.71403663, -0.69077005, -0.11396681 },  { -0.15531508, 0.38849111, 0.90826862 },   { -0.31222073, 0.50854146, -0.80243616 } },
        { { 0.93687557, 0.29332146, -0.90657716 },   { 0.59318835, 0.79695617, -0.11396681 },   { 0.24491025, -0.69077005, 0.68033500 },   { -0.94859981, 0.05574089, -0.31153065 } },
        { { -0.10306489, -1.33229960, -0.00329732 }, { 0.24491025, -0.69077005, 0.68033500 },   { -0.85346186, 0.50854146, 0.11396681 },   { 0.72043146, 0.38849111, -0.57450254 } },
        { { 0.92704280, 0.59843245, 0.75374115 },    { 0.97911440, -0.16836435, 0.11396681 },   { -0.31222073, 0.50854146, -0.80243616 },  { -0.65015178, -0.58671516, 0.48277116 } },
        { { -0.92510019, 1.37784900, 0.30831957 },   { -0.30187367, 0.90101107, -0.31153065 },  { -0.65015178, -0.58671516, 0.48277116 },  { 0.39627311, 0.78096071, 0.48277116 },   { -0.94859981, 0.05574089, -0.31153065 },  { 0.18102540, -0.13850466, 0.97367667 } },
        { { 0.65427067, 1.00815871, -0.58412445 },   { -0.30187367, 0.90101107, -0.31153065 },  { 0.18102540, -0.13850466, 0.97367667 },   { -0.18656819, -0.79695617, -0.57450254 } },
        { { 0.83461357, -0.70099209, -0.77310139 },  { 0.41855779, -0.90101107, 0.11396681 },   { -0.94859981, 0.05574089, -0.31153065 },  { 0.39627311, 0.78096071, 0.48277116 } },
        { { 0.25426288, -0.07477596, -1.30973830 },  { -0.57249423, 0.16836435, -0.80243616 },  { 0.39627311, 0.78096071, 0.48277116 },    { -0.08959517, -0.87115137, 0.48277116 } },
        { { 0.48618717, -0.25222396, 1.21887677 },   { -0.41558859, 0.04831400, 0.90826862 },   { -0.18656819, -0.79695617, -0.57450254 }, { 0.31222073, 0.84527017, -0.43363181 } },
        { { -0.26416022, -0.02145778, -1.30973830 }, { 0.59477892, 0.04831400, -0.80243616 },   { -0.08959517, -0.87115137, 0.48277116 },  { -0.22902040, 0.84527017, 0.48277116 } },
        { { 0.95180180, -0.79065418, 0.50457387 },   { 0.37953121, -0.87115137, -0.31153065 },  { 0.31222073, 0.84527017, -0.43363181 },   { -0.87574654, 0.00000000, 0.48277116 } },
        { { 1.01204901, -0.71191116, 0.50457387 },   { 0.94008782, -0.13850466, -0.31153065 },  { -0.22902040, 0.84527017, 0.48277116 },   { -0.73420415, -0.52240570, -0.43363181 } },
        { { -0.04837068, 0.26057884, -1.30973830 },  { 0.10891065, -0.58671516, -0.80243616 },  { -0.87574654, 0.00000000, 0.48277116 },   { 0.81740448, 0.31429591, 0.48277116 } },
        { { -1.17035076, 0.26057884, 0.58994342 },   { -0.65015178, -0.58671516, 0.48277116 },  { 0.81740448, 0.31429591, 0.48277116 },    { 0.00000000, 0.00000000, -1.00000000 } },
        { { 1.03302787, -0.84729400, 0.02453098 },   { 0.87574654, 0.00000000, -0.48277116 },   { -0.10891065, 0.58671516, 0.80243616 },   { -0.81740448, -0.31429591, -0.48277116 } },
        { { -1.26829236, 0.42010498, 0.02453098 },   { -0.81740448, -0.31429591, -0.48277116 }, { 0.31222073, -0.50854146, 0.80243616 },   { 0.65015178, 0.58671516, -0.48277116 } },
        { { -1.22303022, -0.53782040, 0.02453098 },  { -0.39627311, -0.78096071, -0.48277116 }, { 0.57249423, -0.16836435, 0.80243616 },   { 0.08959517, 0.87115137, -0.48277116 } },
        { { 0.94853430, 0.94092315, 0.02453098 },    { 0.08959517, 0.87115137, -0.48277116 },   { -0.59477892, -0.04831400, 0.80243616 },  { 0.22902040, -0.84527017, -0.48277116 } },
        { { 0.54671841, -0.77549839, 0.94093395 },   { -0.31222073, -0.84527017, 0.43363181 },  { 0.41558859, -0.04831400, -0.90826862 },  { -0.37953121, 0.87115137, 0.31153065 } },
        { { -0.33439761, 1.11429169, -0.65740988 },  { -0.37953121, 0.87115137, 0.31153065 },   { 0.97911440, -0.16836435, 0.11396681 },   { -0.61409440, -0.78096071, -0.11396681 } },
        { { -0.64405215, -0.18008165, 1.15690229 },  { -0.10891065, 0.58671516, 0.80243616 },   { -0.57249423, 0.16836435, -0.80243616 },  { 0.85346186, -0.50854146, -0.11396681 } },
        { { 0.53651618, 0.39922796, 1.15690229 },    { 0.31222073, -0.50854146, 0.80243616 },   { 0.59477892, 0.04831400, -0.80243616 },   { -0.97911440, 0.16836435, -0.11396681 } },
        { { -0.78271306, 0.01809538, -1.08290734 },  { -0.97911440, 0.16836435, -0.11396681 },  { 0.61409440, 0.78096071, 0.11396681 },    { 0.30187367, -0.90101107, 0.31153065 } },
        { { -0.32765213, 1.08939541, -0.70108287 },  { -0.18102540, 0.13850466, -0.97367667 },  { -0.72043146, -0.38849111, 0.57450254 },  { 0.94859981, -0.05574089, 0.31153065 } },
        { { 1.14500116, -0.20600987, -0.65740988 },  { 0.94859981, -0.05574089, 0.31153065 },   { -0.59318835, -0.79695617, 0.11396681 },  { -0.41855779, 0.90101107, -0.11396681 } },
        { { -1.23607992, 0.44712636, 0.24049931 },   { -0.41855779, 0.90101107, -0.11396681 },  { 0.10891065, -0.58671516, -0.80243616 },  { 0.57249423, -0.16836435, 0.80243616 } },
        { { -0.34163531, 0.29332146, 1.25813485 },   { 0.18656819, 0.79695617, 0.57450254 },    { -0.73077852, 0.05574089, -0.68033500 },  { 0.71403663, -0.69077005, -0.11396681 } },
        { { 1.31420131, 0.02627675, 0.24049931 },    { 0.71403663, -0.69077005, -0.11396681 },  { -0.31222073, 0.50854146, -0.80243616 },  { -0.59477892, -0.04831400, 0.80243616 } },
        { { 0.37031252, 0.68980853, -1.08290734 },   { 0.59318835, 0.79695617, -0.11396681 },   { 0.41855779, -0.90101107, 0.11396681 },   { -0.94008782, 0.13850466, 0.31153065 } },
        { { -0.78280650, -0.70878934, 0.81883279 },  { -0.94008782, 0.13850466, 0.31153065 },   { 0.15531508, -0.38849111, -0.90826862 },  { 0.73420415, 0.52240570, 0.43363181 } },
        { { 1.25440313, -0.32488831, 0.32645955 },   { 0.73420415, 0.52240570, 0.43363181 },    { -0.72043146, -0.38849111, 0.57450254 },  { -0.18102540, 0.13850466, -0.97367667 } },
        { { -1.13716974, 0.03135702, -0.70108287 },  { -0.18102540, 0.13850466, -0.97367667 },  { 0.30187367, -0.90101107, 0.31153065 },   { 0.18656819, 0.79695617, 0.57450254 } },
        { { 1.01575327, 0.66873280, -0.55380249 },   { 0.41558859, -0.04831400, -0.90826862 },  { -0.85346186, 0.50854146, 0.11396681 },   { 0.24491025, -0.69077005, 0.68033500 } },
        { { -0.81907437, -0.95608342, 0.44797004 },  { -0.59477892, -0.04831400, 0.80243616 },  { -0.31222073, 0.50854146, -0.80243616 },  { 0.97911440, -0.16836435, 0.11396681 } },
        { { 0.89486078, -0.62224906, -0.77310139 },  { 0.97911440, -0.16836435, 0.11396681 },   { -0.65015178, -0.58671516, 0.48277116 },  { -0.30187367, 0.90101107, -0.31153065 } },
        { { -1.05560308, 0.75074209, 0.32824369 },   { -0.30187367, 0.90101107, -0.31153065 },  { -0.18656819, -0.79695617, -0.57450254 }, { 0.73077852, -0.05574089, 0.68033500 } },
        { { -0.33517162, -1.05128004, 0.75374115 },  { 0.41855779, -0.90101107, 0.11396681 },   { 0.39627311, 0.78096071, 0.48277116 },    { -0.57249423, 0.16836435, -0.80243616 } },
        { { -1.50417517, -0.18987139, -0.74212203 }, { -0.57249423, 0.16836435, -0.80243616 },  { -0.08959517, -0.87115137, 0.48277116 },  { -0.71403663, 0.69077005, 0.11396681 },  { -0.18656819, -0.79695617, -0.57450254 }, { -0.41558859, 0.04831400, 0.90826862 } },
        { { 0.45829307, 0.45907738, 1.16827689 },    { -0.41558859, 0.04831400, 0.90826862 },   { 0.37953121, -0.87115137, -0.31153065 },  { -0.24491025, 0.69077005, -0.68033500 } },
        { { -0.19283865, -0.07602675, -1.32010934 }, { -0.24491025, 0.69077005, -0.68033500 },  { 0.94859981, -0.05574089, 0.31153065 },   { -0.72043146, -0.38849111, 0.57450254 } },
        { { -1.24633798, 0.40330742, 0.26389439 },   { -0.72043146, -0.38849111, 0.57450254 },  { 0.73420415, 0.52240570, 0.43363181 },    { 0.15531508, -0.38849111, -0.90826862 } },
        { { -0.37982642, -1.15528791, -0.55380249 }, { 0.15531508, -0.38849111, -0.90826862 },  { 0.73077852, -0.05574089, 0.68033500 },   { -0.71403663, 0.69077005, 0.11396681 } },
        { { -0.06445042, 1.10153343, 0.75374115 },   { -0.71403663, 0.69077005, 0.11396681 },   { -0.08959517, -0.87115137, 0.48277116 },  { 0.59477892, 0.04831400, -0.80243616 } },
        { { 0.01289696, -0.59063520, -1.19859885 },  { 0.37953121, -0.87115137, -0.31153065 },  { -0.87574654, 0.00000000, 0.48277116 },   { 0.61409440, 0.78096071, 0.11396681 } },
        { { -0.95982261, -0.51644000, -0.77310139 }, { -0.59318835, -0.79695617, 0.11396681 },  { -0.22902040, 0.84527017, 0.48277116 },   { 0.94008782, -0.13850466, -0.31153065 } },
        { { 1.08915978, 0.17680702, 0.75374115 },    { 0.61409440, 0.78096071, 0.11396681 },    { -0.87574654, 0.00000000, 0.48277116 },   { 0.10891065, -0.58671516, -0.80243616 } },
        { { -0.11768178, -1.32111604, -0.16266182 }, { 0.10891065, -0.58671516, -0.80243616 },  { 0.81740448, 0.31429591, 0.48277116 },    { -0.85346186, 0.50854146, 0.11396681 } },
        { { -0.89871444, -0.89514986, -0.42032672 }, { -0.73077852, 0.05574089, -0.68033500 },  { 0.94008782, -0.13850466, -0.31153065 },  { -0.15531508, 0.38849111, 0.90826862 } },
        { { -0.05319415, 1.38143296, 0.96858275 },   { -0.15531508, 0.38849111, 0.90826862 },   { 0.72043146, 0.38849111, -0.57450254 },   { -0.85346186, 0.50854146, 0.11396681 },  { 0.81740448, 0.31429591, 0.48277116 },    { -0.31222073, 0.50854146, -0.80243616 } },
        { { 0.19283865, 0.07602675, 1.32010934 },    { 0.24491025, -0.69077005, 0.68033500 },   { 0.72043146, 0.38849111, -0.57450254 },   { -0.94859981, 0.05574089, -0.31153065 } },
        { { 0.13866715, -0.22585942, -1.30973830 },  { -0.31222073, 0.50854146, -0.80243616 },  { 0.81740448, 0.31429591, 0.48277116 },    { -0.65015178, -0.58671516, 0.48277116 } },
        { { -0.80197309, -0.89514986, -0.58412445 }, { -0.94859981, 0.05574089, -0.31153065 },  { 0.72043146, 0.38849111, -0.57450254 },   { 0.18102540, -0.13850466, 0.97367667 } },
        { { -0.77282196, 0.14201152, 1.08084894 },   { 0.18102540, -0.13850466, 0.97367667 },   { 0.31222073, 0.84527017, -0.43363181 },   { -0.18656819, -0.79695617, -0.57450254 } },
        { { -0.55757425, 1.06147689, 0.58994342 },   { 0.39627311, 0.78096071, 0.48277116 },    { 0.00000000, 0.00000000, -1.00000000 },   { -0.08959517, -0.87115137, 0.48277116 } },
        { { 0.90138128, -0.79065418, 0.58994342 },   { -0.08959517, -0.87115137, 0.48277116 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.22902040, 0.84527017, 0.48277116 } },
        { { -0.40680903, 1.39540829, -0.85830141 },  { 0.31222073, 0.84527017, -0.43363181 },   { -0.73420415, -0.52240570, -0.43363181 }, { -0.22902040, 0.84527017, 0.48277116 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.87574654, 0.00000000, 0.48277116 } },
        { { -0.69428772, -0.97754120, 0.58994342 },  { -0.87574654, 0.00000000, 0.48277116 },   { 0.00000000, 0.00000000, -1.00000000 },   { 0.81740448, 0.31429591, 0.48277116 } },
        { { 1.05560308, -0.75074209, -0.32824369 },  { 0.30187367, -0.90101107, 0.31153065 },   { -0.73077852, 0.05574089, -0.68033500 },  { 0.18656819, 0.79695617, 0.57450254 } },
        { { 0.15378838, -1.07613377, 0.77713622 },   { 0.57249423, -0.16836435, 0.80243616 },   { -0.85346186, 0.50854146, 0.11396681 },   { 0.41558859, -0.04831400, -0.90826862 } },
        { { 0.34163531, -0.29332146, -1.25813485 },  { -0.18656819, -0.79695617, -0.57450254 }, { -0.71403663, 0.69077005, 0.11396681 },   { 0.73077852, -0.05574089, 0.68033500 } },
        { { 0.39678701, 0.94722515, 0.85497372 },    { 0.59318835, 0.79695617, -0.11396681 },   { -0.94859981, 0.05574089, -0.31153065 },  { 0.41855779, -0.90101107, 0.11396681 } },
        { { -1.27452772, -0.02145778, 0.40096648 },  { -0.41558859, 0.04831400, 0.90826862 },   { 0.31222073, 0.84527017, -0.43363181 },   { 0.37953121, -0.87115137, -0.31153065 } },
        { { 1.30214426, -0.25222396, -0.16266182 },  { 0.59477892, 0.04831400, -0.80243616 },   { -0.22902040, 0.84527017, 0.48277116 },   { -0.59318835, -0.79695617, 0.11396681 } },
        { { 0.78280650, 0.70878934, -0.81883279 },   { 0.94008782, -0.13850466, -0.31153065 },  { -0.73420415, -0.52240570, -0.43363181 }, { -0.15531508, 0.38849111, 0.90826862 } },
        { { 0.37059143, -0.40330742, 1.21887677 },   { -0.15531508, 0.38849111, 0.90826862 },   { -0.73420415, -0.52240570, -0.43363181 }, { 0.72043146, 0.38849111, -0.57450254 } },
        { { 0.20023248, 1.23578511, -0.46733028 },   { 0.72043146, 0.38849111, -0.57450254 },   { -0.73420415, -0.52240570, -0.43363181 }, { 0.18102540, -0.13850466, 0.97367667 } },
        { { 0.13947625, -1.19086884, 0.58994342 },   { -0.65015178, -0.58671516, 0.48277116 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.39627311, 0.78096071, 0.48277116 } },
        { { 0.93046689, -0.71191116, 0.64270471 },   { 0.18102540, -0.13850466, 0.97367667 },   { -0.73420415, -0.52240570, -0.43363181 }, { 0.31222073, 0.84527017, -0.43363181 } },
        { { 0.89871444, 0.89514986, 0.42032672 },    { 0.73077852, -0.05574089, 0.68033500 },   { 0.15531508, -0.38849111, -0.90826862 },  { -0.94008782, 0.13850466, 0.31153065 } }
    },
    ["扭棱十二面体"] = {
        { { 0.68092928, 0.13765747, 1.85589073 },    { 0.45120883, 0.00000000, 0.89241840 },    { 0.21277909, 0.39788750, 0.89241840 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.21908391, -0.32817038, 1.91886149 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.17300834, -0.41672235, 0.89241840 },  { 0.17127546, -0.67427093, 0.71834771 },   { 0.55706288, -0.41672235, 0.71834771 },   { 0.45120883, 0.00000000, 0.89241840 } },
        { { -0.01305932, 0.26748929, 1.96347233 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.21277909, 0.39788750, 0.89241840 },    { -0.25052596, 0.37526810, 0.89241840 } },
        { { -0.24203737, 0.11462539, 1.96347233 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.25052596, 0.37526810, 0.89241840 },   { -0.44906296, -0.04395292, 0.89241840 } },
        { { -0.21521853, -0.15938021, 1.96347233 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.44906296, -0.04395292, 0.89241840 },  { -0.17300834, -0.41672235, 0.89241840 } },
        { { 1.07800102, -0.15938021, 1.65513033 },   { 0.45120883, 0.00000000, 0.89241840 },    { 0.55706288, -0.41672235, 0.71834771 },   { 0.80341911, -0.04395292, 0.59378942 } },
        { { 1.10193465, 0.11462539, 1.64302943 },    { 0.45120883, 0.00000000, 0.89241840 },    { 0.80341911, -0.04395292, 0.59378942 },   { 0.62624104, 0.37526810, 0.68337107 } },
        { { 0.62072513, 0.91765966, 1.64302943 },    { 0.21277909, 0.39788750, 0.89241840 },    { 0.62624104, 0.37526810, 0.68337107 },    { 0.34011406, 0.72920268, 0.59378942 } },
        { { -0.28353545, 1.05138944, 1.62846888 },   { -0.25052596, 0.37526810, 0.89241840 },   { 0.21277909, 0.39788750, 0.89241840 },    { 0.34011406, 0.72920268, 0.59378942 },    { -0.04449365, 0.91134732, 0.40922657 },   { -0.40952926, 0.69260372, 0.59378942 } },
        { { -0.70716367, 0.85282969, 1.64302943 },   { -0.25052596, 0.37526810, 0.89241840 },   { -0.40952926, 0.69260372, 0.59378942 },   { -0.65981818, 0.31248033, 0.68337107 } },
        { { -1.21214562, -0.11864114, 1.53438921 },  { -0.44906296, -0.04395292, 0.89241840 },  { -0.65981818, 0.31248033, 0.68337107 },   { -0.92771643, 0.14223464, 0.34512539 },   { -0.88253144, -0.31941622, 0.34512539 },  { -0.58670733, -0.43448647, 0.68337107 } },
        { { -0.52838249, -0.97376121, 1.64302943 },  { -0.17300834, -0.41672235, 0.89241840 },  { -0.58670733, -0.43448647, 0.68337107 },  { -0.26746382, -0.75886575, 0.59378942 } },
        { { -0.26614255, -1.05671964, 1.65513033 },  { -0.17300834, -0.41672235, 0.89241840 },  { -0.26746382, -0.75886575, 0.59378942 },  { 0.17127546, -0.67427093, 0.71834771 } },
        { { 0.98431992, -1.05671964, 1.35698289 },   { 0.55706288, -0.41672235, 0.71834771 },   { 0.17127546, -0.67427093, 0.71834771 },   { 0.50661267, -0.75886575, 0.40922657 } },
        { { 1.21288764, -0.97376121, 1.22785885 },   { 0.55706288, -0.41672235, 0.71834771 },   { 0.50661267, -0.75886575, 0.40922657 },   { 0.83193147, -0.43448647, 0.34512539 } },
        { { 1.71009474, -0.22142135, 0.97646978 },   { 0.80341911, -0.04395292, 0.59378942 },   { 0.83193147, -0.43448647, 0.34512539 },   { 0.98532008, -0.03451836, 0.16719098 } },
        { { 1.50432401, 0.66500184, 1.06419210 },    { 0.62624104, 0.37526810, 0.68337107 },    { 0.80341911, -0.04395292, 0.59378942 },   { 0.98532008, -0.03451836, 0.16719098 },   { 0.92056299, 0.39053354, -0.00687971 },   { 0.69863994, 0.64379550, 0.31213713 } },
        { { 0.82177989, 1.52240140, 0.96639353 },    { 0.34011406, 0.72920268, 0.59378942 },    { 0.69863994, 0.64379550, 0.31213713 },    { 0.35346110, 0.91967687, 0.17105470 } },
        { { 0.56467734, 1.61496652, 0.99998365 },    { 0.34011406, 0.72920268, 0.59378942 },    { 0.35346110, 0.91967687, 0.17105470 },    { -0.04449365, 0.91134732, 0.40922657 } },
        { { -0.71930813, 1.55227999, 0.99998365 },   { -0.40952926, 0.69260372, 0.59378942 },   { -0.04449365, 0.91134732, 0.40922657 },   { -0.44136720, 0.88087189, 0.17105470 } },
        { { -0.96617104, 1.43511035, 0.96639353 },   { -0.40952926, 0.69260372, 0.59378942 },   { -0.44136720, 0.88087189, 0.17105470 },   { -0.75803042, 0.57267818, 0.31213713 } },
        { { -1.47131528, 0.66792840, 1.14719120 },   { -0.65981818, 0.31248033, 0.68337107 },   { -0.75803042, 0.57267818, 0.31213713 },   { -0.92771643, 0.14223464, 0.34512539 } },
        { { -1.31388373, -0.94053524, 1.14719120 },  { -0.58670733, -0.43448647, 0.68337107 },  { -0.88253144, -0.31941622, 0.34512539 },  { -0.63260426, -0.70878929, 0.31213713 } },
        { { -0.57066406, -1.68396740, 0.82238636 },  { -0.26746382, -0.75886575, 0.59378942 },  { -0.63260426, -0.70878929, 0.31213713 },  { -0.50852148, -0.85391690, -0.11059759 }, { -0.06669367, -0.99368715, -0.09020973 }, { 0.08228816, -0.93494231, 0.34512539 } },
        { { 0.84325887, -1.66429024, 0.66783017 },   { 0.50661267, -0.75886575, 0.40922657 },   { 0.08228816, -0.93494231, 0.34512539 },   { 0.38414710, -0.92324627, -0.00687971 } },
        { { 1.54302738, -1.13436296, 0.41232288 },   { 0.83193147, -0.43448647, 0.34512539 },   { 0.50661267, -0.75886575, 0.40922657 },   { 0.38414710, -0.92324627, -0.00687971 },  { 0.63377802, -0.70045974, -0.32814871 },  { 0.91052398, -0.39838957, -0.11059759 } },
        { { 1.97202211, -0.17523131, 0.08583390 },   { 0.98532008, -0.03451836, 0.16719098 },   { 0.91052398, -0.39838957, -0.11059759 },  { 0.95613624, 0.02618881, -0.29174926 } },
        { { 1.97549531, 0.09771308, 0.12171727 },    { 0.98532008, -0.03451836, 0.16719098 },   { 0.95613624, 0.02618881, -0.29174926 },   { 0.92056299, 0.39053354, -0.00687971 } },
        { { 1.48447094, 1.25952580, 0.36998033 },    { 0.69863994, 0.64379550, 0.31213713 },    { 0.92056299, 0.39053354, -0.00687971 },   { 0.65217636, 0.74538825, -0.13806644 } },
        { { 0.65666133, 1.84477851, -0.05754224 },   { 0.35346110, 0.91967687, 0.17105470 },    { 0.65217636, 0.74538825, -0.13806644 },   { 0.43462043, 0.71572519, -0.54666493 },   { 0.00144821, 0.87168101, -0.49007154 },   { -0.04871102, 0.99773008, -0.04649642 } },
        { { -0.75544038, 1.82850695, 0.11321150 },   { -0.44136720, 0.88087189, 0.17105470 },   { -0.04871102, 0.99773008, -0.04649642 },  { -0.41772424, 0.86045850, -0.29174926 } },
        { { -1.46912632, 1.27255467, 0.24493964 },   { -0.75803042, 0.57267818, 0.31213713 },   { -0.44136720, 0.88087189, 0.17105470 },   { -0.41772424, 0.86045850, -0.29174926 },  { -0.71977530, 0.53964862, -0.43669541 },  { -0.93009608, 0.36179061, -0.06347310 } },
        { { -1.91441846, 0.28294760, 0.42648247 },   { -0.92771643, 0.14223464, 0.34512539 },   { -0.93009608, 0.36179061, -0.06347310 },  { -0.99416779, -0.09730613, -0.04649642 } },
        { { -1.82322410, -0.64877673, 0.42648247 },  { -0.88253144, -0.31941622, 0.34512539 },  { -0.99416779, -0.09730613, -0.04649642 }, { -0.84229482, -0.53526686, -0.06347310 } },
        { { -1.31880995, -1.43462679, 0.35990409 },  { -0.63260426, -0.70878929, 0.31213713 },  { -0.84229482, -0.53526686, -0.06347310 }, { -0.50852148, -0.85391690, -0.11059759 } },
        { { 0.56909337, -1.88848738, -0.19155370 },  { 0.38414710, -0.92324627, -0.00687971 },  { -0.06669367, -0.99368715, -0.09020973 }, { 0.21711844, -0.87301586, -0.43669541 } },
        { { 0.81143615, -1.78703924, -0.27387365 },  { 0.38414710, -0.92324627, -0.00687971 },  { 0.21711844, -0.87301586, -0.43669541 },  { 0.63377802, -0.70045974, -0.32814871 } },
        { { 1.71301195, -0.88806721, -0.45152115 },  { 0.91052398, -0.39838957, -0.11059759 },  { 0.63377802, -0.70045974, -0.32814871 },  { 0.77522286, -0.31652326, -0.54666493 } },
        { { 1.71921890, 0.10087703, -0.93372008 },   { 0.95613624, 0.02618881, -0.29174926 },   { 0.77522286, -0.31652326, -0.54666493 },  { 0.49196717, -0.12696920, -0.86130548 },  { 0.49781890, 0.33289372, -0.80084837 },   { 0.78469117, 0.42755057, -0.44884327 } },
        { { 1.29965663, 1.39881093, -0.53025021 },   { 0.65217636, 0.74538825, -0.13806644 },   { 0.78469117, 0.42755057, -0.44884327 },   { 0.43462043, 0.71572519, -0.54666493 } },
        { { -0.68072306, 1.67974478, -0.80126041 },  { -0.41772424, 0.86045850, -0.29174926 },  { 0.00144821, 0.87168101, -0.49007154 },   { -0.34390025, 0.63593948, -0.69087886 } },
        { { -0.93024537, 1.56487126, -0.78279382 },  { -0.41772424, 0.86045850, -0.29174926 },  { -0.34390025, 0.63593948, -0.69087886 },  { -0.71977530, 0.53964862, -0.43669541 } },
        { { -1.80783340, 0.71075529, -0.39180350 },  { -0.93009608, 0.36179061, -0.06347310 },  { -0.71977530, 0.53964862, -0.43669541 },  { -0.88715547, 0.10721422, -0.44884327 } },
        { { -1.72037779, -0.82500059, -0.44429413 }, { -0.84229482, -0.53526686, -0.06347310 }, { -0.99416779, -0.09730613, -0.04649642 }, { -0.88715547, 0.10721422, -0.44884327 },  { -0.66914524, -0.20434598, -0.71448399 }, { -0.64141983, -0.60142112, -0.47631212 } },
        { { -0.99018731, -1.64711562, -0.48320170 }, { -0.50852148, -0.85391690, -0.11059759 }, { -0.64141983, -0.60142112, -0.47631212 }, { -0.24227378, -0.83733703, -0.49007154 } },
        { { 0.25012793, -1.54913720, -1.17274589 },  { 0.21711844, -0.87301586, -0.43669541 },  { -0.24227378, -0.83733703, -0.49007154 }, { -0.32493526, -0.50304966, -0.80084837 }, { 0.08336936, -0.33212754, -0.93954289 },  { 0.41837697, -0.56077923, -0.71448399 } },
        { { 1.35837990, -0.66397198, -1.28097226 },  { 0.77522286, -0.31652326, -0.54666493 },  { 0.41837697, -0.56077923, -0.71448399 },  { 0.49196717, -0.12696920, -0.86130548 } },
        { { 0.78999458, 1.27276404, -1.29727596 },   { 0.43462043, 0.71572519, -0.54666493 },   { 0.49781890, 0.33289372, -0.80084837 },   { 0.09474016, 0.56145567, -0.82206559 } },
        { { -0.56298415, 0.96410986, -1.60974035 },  { -0.34390025, 0.63593948, -0.69087886 },  { 0.09474016, 0.56145567, -0.82206559 },   { 0.12425240, 0.12778156, -0.98398842 },   { -0.29614845, -0.06575997, -0.95287550 }, { -0.58548269, 0.24829890, -0.77172383 } },
        { { -1.62815008, 0.15951364, -1.11831453 },  { -0.88715547, 0.10721422, -0.44884327 },  { -0.58548269, 0.24829890, -0.77172383 },  { -0.66914524, -0.20434598, -0.71448399 } },
        { { -1.20725526, -1.05423355, -1.16536304 }, { -0.64141983, -0.60142112, -0.47631212 }, { -0.66914524, -0.20434598, -0.71448399 }, { -0.32493526, -0.50304966, -0.80084837 } },
        { { 0.73400454, -0.24159459, -1.82477781 },  { 0.49196717, -0.12696920, -0.86130548 },  { 0.08336936, -0.33212754, -0.93954289 },  { 0.12425240, 0.12778156, -0.98398842 } },
        { { 0.89759042, 0.26748929, 1.74634635 },    { 0.45120883, 0.00000000, 0.89241840 },    { 0.62624104, 0.37526810, 0.68337107 },    { 0.21277909, 0.39788750, 0.89241840 } },
        { { -0.72084118, 0.59800257, 1.74634635 },   { -0.25052596, 0.37526810, 0.89241840 },   { -0.65981818, 0.31248033, 0.68337107 },   { -0.44906296, -0.04395292, 0.89241840 } },
        { { -0.86726512, -0.35365278, 1.74634635 },  { -0.44906296, -0.04395292, 0.89241840 },  { -0.58670733, -0.43448647, 0.68337107 },  { -0.17300834, -0.41672235, 0.89241840 } },
        { { 1.31557401, -0.72642222, 1.29171222 },   { 0.55706288, -0.41672235, 0.71834771 },   { 0.83193147, -0.43448647, 0.34512539 },   { 0.80341911, -0.04395292, 0.59378942 } },
        { { 1.20228077, 0.98011726, 1.23322171 },    { 0.62624104, 0.37526810, 0.68337107 },    { 0.69863994, 0.64379550, 0.31213713 },    { 0.34011406, 0.72920268, 0.59378942 } },
        { { -1.04174871, 1.23846344, 1.14364006 },   { -0.40952926, 0.69260372, 0.59378942 },   { -0.75803042, 0.57267818, 0.31213713 },   { -0.65981818, 0.31248033, 0.68337107 } },
        { { -1.10108827, -1.09257196, 1.23322171 },  { -0.58670733, -0.43448647, 0.68337107 },  { -0.63260426, -0.70878929, 0.31213713 },  { -0.26746382, -0.75886575, 0.59378942 } },
        { { -0.27227289, -1.57815203, 1.16715393 },  { -0.26746382, -0.75886575, 0.59378942 },  { 0.08228816, -0.93494231, 0.34512539 },   { 0.17127546, -0.67427093, 0.71834771 } },
        { { 0.43427428, -1.49355721, 1.22785885 },   { 0.17127546, -0.67427093, 0.71834771 },   { 0.08228816, -0.93494231, 0.34512539 },   { 0.50661267, -0.75886575, 0.40922657 } },
        { { 1.77566227, -0.73457964, 0.48410837 },   { 0.83193147, -0.43448647, 0.34512539 },   { 0.91052398, -0.39838957, -0.11059759 },  { 0.98532008, -0.03451836, 0.16719098 } },
        { { 1.28827023, 1.44259396, 0.43154045 },    { 0.69863994, 0.64379550, 0.31213713 },    { 0.65217636, 0.74538825, -0.13806644 },   { 0.35346110, 0.91967687, 0.17105470 } },
        { { 0.44350224, 1.89834336, 0.35572869 },    { 0.35346110, 0.91967687, 0.17105470 },    { -0.04871102, 0.99773008, -0.04649642 },  { -0.04449365, 0.91134732, 0.40922657 } },
        { { -0.22943993, 1.87658842, 0.59390056 },   { -0.04449365, 0.91134732, 0.40922657 },   { -0.04871102, 0.99773008, -0.04649642 },  { -0.44136720, 0.88087189, 0.17105470 } },
        { { -1.66303580, 0.94518617, 0.51757096 },   { -0.75803042, 0.57267818, 0.31213713 },   { -0.93009608, 0.36179061, -0.06347310 },  { -0.92771643, 0.14223464, 0.34512539 } },
        { { -1.89796248, 0.04726990, 0.56784563 },   { -0.92771643, 0.14223464, 0.34512539 },   { -0.99416779, -0.09730613, -0.04649642 }, { -0.88253144, -0.31941622, 0.34512539 } },
        { { -1.69813366, -0.86033207, 0.55055922 },  { -0.88253144, -0.31941622, 0.34512539 },  { -0.84229482, -0.53526686, -0.06347310 }, { -0.63260426, -0.70878929, 0.31213713 } },
        { { 0.07160526, -1.98035300, -0.00439652 },  { -0.06669367, -0.99368715, -0.09020973 }, { 0.38414710, -0.92324627, -0.00687971 },  { 0.08228816, -0.93494231, 0.34512539 } },
        { { 1.82453850, -0.63666800, -0.43892800 },  { 0.91052398, -0.39838957, -0.11059759 },  { 0.77522286, -0.31652326, -0.54666493 },  { 0.95613624, 0.02618881, -0.29174926 } },
        { { 1.87689972, 0.31828262, -0.55035287 },   { 0.95613624, 0.02618881, -0.29174926 },   { 0.78469117, 0.42755057, -0.44884327 },   { 0.92056299, 0.39053354, -0.00687971 } },
        { { 1.73616521, 0.93144940, -0.21231354 },   { 0.92056299, 0.39053354, -0.00687971 },   { 0.78469117, 0.42755057, -0.44884327 },   { 0.65217636, 0.74538825, -0.13806644 } },
        { { -0.15942375, 1.81613630, -0.77664514 },  { 0.00144821, 0.87168101, -0.49007154 },   { -0.41772424, 0.86045850, -0.29174926 },  { -0.04871102, 0.99773008, -0.04649642 } },
        { { -1.90276520, 0.49038752, -0.25680603 },  { -0.93009608, 0.36179061, -0.06347310 },  { -0.88715547, 0.10721422, -0.44884327 },  { -0.99416779, -0.09730613, -0.04649642 } },
        { { -1.53155043, -1.22395810, -0.28848659 }, { -0.84229482, -0.53526686, -0.06347310 }, { -0.64141983, -0.60142112, -0.47631212 }, { -0.50852148, -0.85391690, -0.11059759 } },
        { { -0.79134882, -1.78282823, -0.34962153 }, { -0.50852148, -0.85391690, -0.11059759 }, { -0.24227378, -0.83733703, -0.49007154 }, { -0.06669367, -0.99368715, -0.09020973 } },
        { { -0.09847075, -1.92920617, -0.44205401 }, { -0.06669367, -0.99368715, -0.09020973 }, { -0.24227378, -0.83733703, -0.49007154 }, { 0.21711844, -0.87301586, -0.43669541 } },
        { { 0.65625004, -1.61140580, -0.94849981 },  { 0.21711844, -0.87301586, -0.43669541 },  { 0.41837697, -0.56077923, -0.71448399 },  { 0.63377802, -0.70045974, -0.32814871 } },
        { { 1.26599747, -1.24631947, -0.87799935 },  { 0.63377802, -0.70045974, -0.32814871 },  { 0.41837697, -0.56077923, -0.71448399 },  { 0.77522286, -0.31652326, -0.54666493 } },
        { { 1.09189598, 0.84360531, -1.42233537 },   { 0.49781890, 0.33289372, -0.80084837 },   { 0.43462043, 0.71572519, -0.54666493 },   { 0.78469117, 0.42755057, -0.44884327 } },
        { { 0.61826479, 1.45916873, -1.18975624 },   { 0.43462043, 0.71572519, -0.54666493 },   { 0.09474016, 0.56145567, -0.82206559 },   { 0.00144821, 0.87168101, -0.49007154 } },
        { { -0.08425288, 1.58752103, -1.18305667 },  { 0.00144821, 0.87168101, -0.49007154 },   { 0.09474016, 0.56145567, -0.82206559 },   { -0.34390025, 0.63593948, -0.69087886 } },
        { { -0.91446091, 1.12856286, -1.34798063 },  { -0.34390025, 0.63593948, -0.69087886 },  { -0.58548269, 0.24829890, -0.77172383 },  { -0.71977530, 0.53964862, -0.43669541 } },
        { { -1.47828643, 0.84934848, -1.01005992 },  { -0.71977530, 0.53964862, -0.43669541 },  { -0.58548269, 0.24829890, -0.77172383 },  { -0.88715547, 0.10721422, -0.44884327 } },
        { { -1.05957018, -1.27323000, -1.08772287 }, { -0.64141983, -0.60142112, -0.47631212 }, { -0.32493526, -0.50304966, -0.80084837 }, { -0.24227378, -0.83733703, -0.49007154 } },
        { { 0.42716526, -0.68497488, -1.80977455 },  { 0.08336936, -0.33212754, -0.93954289 },  { 0.49196717, -0.12696920, -0.86130548 },  { 0.41837697, -0.56077923, -0.71448399 } },
        { { 0.87739199, -0.01151663, -1.77679355 },  { 0.49196717, -0.12696920, -0.86130548 },  { 0.12425240, 0.12778156, -0.98398842 },   { 0.49781890, 0.33289372, -0.80084837 } },
        { { 0.74581477, 0.68652122, -1.70276059 },   { 0.49781890, 0.33289372, -0.80084837 },   { 0.12425240, 0.12778156, -0.98398842 },   { 0.09474016, 0.56145567, -0.82206559 } },
        { { -0.83267185, -0.07330457, -1.79672721 }, { -0.29614845, -0.06575997, -0.95287550 }, { -0.66914524, -0.20434598, -0.71448399 }, { -0.58548269, 0.24829890, -0.77172383 } },
        { { -1.11552683, -0.47183527, -1.56841194 }, { -0.66914524, -0.20434598, -0.71448399 }, { -0.29614845, -0.06575997, -0.95287550 }, { -0.32493526, -0.50304966, -0.80084837 } },
        { { -0.51096875, -0.81474765, -1.73264014 }, { -0.32493526, -0.50304966, -0.80084837 }, { -0.29614845, -0.06575997, -0.95287550 }, { 0.08336936, -0.33212754, -0.93954289 } },
        { { 0.05274171, -0.42557632, -1.93469578 },  { 0.08336936, -0.33212754, -0.93954289 },  { -0.29614845, -0.06575997, -0.95287550 }, { 0.12425240, 0.12778156, -0.98398842 } }
    },
    ["大二十面化截半二十面体"] = {
        { { 1.02312447, 0.85065081, 1.08323268 },    { 0.79136735, 0.00000000, 0.61134092 },    { 0.90073163, 0.40141511, -0.16597724 },   { 0.21872856, 0.80283022, -0.55463632 },   { -0.57263879, 0.80283022, -0.16597724 },  { -0.68200307, 0.40141511, 0.61134092 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.65406160, -0.26742880, -0.36925004 },  { 0.78604867, -0.61791621, -0.01752268 },  { 0.40428948, -0.45252409, -0.79484085 },  { 0.02784896, 0.33078424, -0.94329540 },   { 0.03316764, 0.94870045, -0.31443180 },   { 0.41492683, 0.78330833, 0.46288636 },    { 0.79136735, 0.00000000, 0.61134092 } },
        { { -1.56381843, 0.90145342, -0.25450059 },  { -0.57263879, 0.80283022, -0.16597724 },  { -0.57795747, 0.18491401, -0.79484085 },  { -0.69060887, -0.59839432, -0.40618176 }, { -0.75491259, -0.46458928, 0.46288636 },  { -0.68200307, 0.40141511, 0.61134092 } },
        { { -0.59778485, 0.22617141, 1.59225729 },   { -0.68200307, 0.40141511, 0.61134092 },   { -0.75491259, -0.46458928, 0.46288636 },  { -0.03316764, -0.94870045, 0.31443180 },  { 0.76148684, -0.56680723, 0.31443180 },   { 0.83439636, 0.29919716, 0.46288636 },    { 0.11265140, 0.78330833, 0.61134092 } },
        { { -0.00815686, -0.10203668, -0.51770460 }, { -0.87616979, -0.45252409, -0.16597724 }, { -0.87085111, 0.16539212, 0.46288636 },   { -0.49441060, -0.61791621, 0.61134092 } },
        { { -0.02459586, -0.45879397, 0.25961356 },  { 0.79136735, 0.00000000, 0.61134092 },    { 0.41492683, 0.78330833, 0.46288636 },    { 0.90073163, 0.40141511, -0.16597724 } },
        { { 1.11622512, -0.67597347, 1.27279938 },   { 0.79136735, 0.00000000, 0.61134092 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.49441060, -0.61791621, 0.61134092 },  { -0.00860580, -0.99980943, -0.01752268 }, { 0.78604867, -0.61791621, -0.01752268 } },
        { { 0.65488864, 1.61885749, 0.52281758 },    { 0.11265140, 0.78330833, 0.61134092 },    { 0.83439636, 0.29919716, 0.46288636 },    { 0.89870007, 0.16539212, -0.40618176 },   { 0.21669700, 0.56680723, -0.79484085 },   { -0.26910779, 0.94870045, -0.16597724 } },
        { { -1.31037381, -1.07671018, 0.25961356 },  { -0.49441060, -0.61791621, 0.61134092 },  { -0.87085111, 0.16539212, 0.46288636 },   { -0.76148684, 0.56680723, -0.31443180 },  { -0.27568204, 0.18491401, -0.94329540 },  { 0.10075848, -0.59839432, -0.79484085 },  { -0.00860580, -0.99980943, -0.01752268 } },
        { { -1.30340796, -0.26742880, 1.08323268 },  { -0.49441060, -0.61791621, 0.61134092 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.11265140, 0.78330833, 0.61134092 },    { -0.26910779, 0.94870045, -0.16597724 },  { -0.76351839, 0.33078424, -0.55463632 },  { -0.87616979, -0.45252409, -0.16597724 } },
        { { -0.45136623, -0.27329335, 0.00867999 },  { 0.26910779, -0.94870045, 0.16597724 },   { 0.76351839, -0.33078424, 0.55463632 },   { 0.82782211, -0.46458928, -0.31443180 } },
        { { -0.99615606, 0.86032112, -1.10059266 },  { -0.27568204, 0.18491401, -0.94329540 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.89870007, -0.16539212, 0.40618176 },  { -0.40428948, 0.45252409, 0.79484085 },   { 0.15442484, 0.93663526, 0.31443180 },    { 0.21872856, 0.80283022, -0.55463632 } },
        { { -0.28812638, -0.34462286, -0.27697354 }, { 0.02784896, 0.33078424, -0.94329540 },   { 0.75491259, 0.46458928, -0.46288636 },   { 0.03316764, 0.94870045, -0.31443180 } },
        { { -1.18682645, -0.51001498, 1.12920823 },  { -0.87085111, 0.16539212, 0.46288636 },   { -0.87616979, -0.45252409, -0.16597724 }, { -0.15442484, -0.93663526, -0.31443180 }, { 0.57263879, -0.80283022, 0.16597724 },   { 0.57795747, -0.18491401, 0.79484085 },   { -0.14378748, 0.29919716, 0.94329540 } },
        { { 1.61917409, -0.51001498, -0.24888451 },  { 0.89870007, 0.16539212, -0.40618176 },   { 0.83439636, 0.29919716, 0.46288636 },    { 0.27568204, -0.18491401, 0.94329540 },   { -0.21872856, -0.80283022, 0.55463632 },  { -0.15442484, -0.93663526, -0.31443180 }, { 0.40428948, -0.45252409, -0.79484085 } },
        { { -0.35747132, -0.27387996, -1.65559281 }, { -0.57795747, 0.18491401, -0.79484085 },  { 0.21669700, 0.56680723, -0.79484085 },   { 0.89870007, 0.16539212, -0.40618176 },   { 0.78604867, -0.61791621, -0.01752268 },  { -0.00860580, -0.99980943, -0.01752268 }, { -0.69060887, -0.59839432, -0.40618176 } },
        { { 1.17532795, 0.02603785, 1.39314147 },    { 0.76351839, -0.33078424, 0.55463632 },   { 0.87616979, 0.45252409, 0.16597724 },    { 0.15442484, 0.93663526, 0.31443180 },    { -0.40428948, 0.45252409, 0.79484085 },   { -0.02784896, -0.33078424, 0.94329540 } },
        { { -0.89586189, -0.68127165, 1.29502276 },  { -0.02784896, -0.33078424, 0.94329540 },  { -0.40428948, 0.45252409, 0.79484085 },   { -0.78604867, 0.61791621, 0.01752268 },   { -0.79136735, 0.00000000, -0.61134092 },  { -0.41492683, -0.78330833, -0.46288636 }, { -0.03316764, -0.94870045, 0.31443180 } },
        { { 0.22800570, -0.47444086, 0.03762097 },   { 0.14378748, -0.29919716, -0.94329540 },  { 0.21669700, 0.56680723, -0.79484085 },   { -0.57795747, 0.18491401, -0.79484085 } },
        { { -1.43662582, -0.50003831, 1.00448239 },  { -0.90073163, -0.40141511, 0.16597724 },  { -0.21872856, -0.80283022, 0.55463632 },  { 0.27568204, -0.18491401, 0.94329540 },   { -0.10075848, 0.59839432, 0.79484085 },   { -0.82782211, 0.46458928, 0.31443180 } },
        { { -0.90507448, 1.44911437, 0.15713455 },   { -0.82782211, 0.46458928, 0.31443180 },   { -0.10075848, 0.59839432, 0.79484085 },   { 0.69060887, 0.59839432, 0.40618176 },    { 0.75491259, 0.46458928, -0.46288636 },   { 0.02784896, 0.33078424, -0.94329540 },   { -0.76351839, 0.33078424, -0.55463632 } },
        { { 0.36837866, -1.78424961, -0.06055910 },  { -0.03316764, -0.94870045, 0.31443180 },  { -0.41492683, -0.78330833, -0.46288636 }, { 0.14378748, -0.29919716, -0.94329540 },  { 0.87085111, -0.16539212, -0.46288636 },  { 0.76148684, -0.56680723, 0.31443180 } },
        { { 1.57745005, -0.10801326, 0.66615916 },   { 0.76148684, -0.56680723, 0.31443180 },   { 0.87085111, -0.16539212, -0.46288636 },  { 0.49441060, 0.61791621, -0.61134092 },   { 0.00860580, 0.99980943, 0.01752268 },    { -0.10075848, 0.59839432, 0.79484085 },   { 0.27568204, -0.18491401, 0.94329540 } },
        { { 0.26021215, 0.28353721, -1.78180055 },   { -0.27568204, 0.18491401, -0.94329540 },  { 0.21872856, 0.80283022, -0.55463632 },   { 0.90073163, 0.40141511, -0.16597724 },   { 0.82782211, -0.46458928, -0.31443180 },  { 0.10075848, -0.59839432, -0.79484085 } },
        { { -0.05105058, 1.12394416, -1.29534818 },  { 0.03316764, 0.94870045, -0.31443180 },   { 0.75491259, 0.46458928, -0.46288636 },   { 0.68200307, -0.40141511, -0.61134092 },  { -0.11265140, -0.78330833, -0.61134092 }, { -0.83439636, -0.29919716, -0.46288636 }, { -0.76148684, 0.56680723, -0.31443180 } },
        { { 1.55260126, -0.63983298, 0.35189006 },   { 0.82782211, -0.46458928, -0.31443180 },  { 0.90073163, 0.40141511, -0.16597724 },   { 0.41492683, 0.78330833, 0.46288636 },    { -0.14378748, 0.29919716, 0.94329540 },   { -0.21669700, -0.56680723, 0.79484085 },  { 0.26910779, -0.94870045, 0.16597724 } },
        { { -0.22800570, 0.47444086, -0.03762097 },  { -0.14378748, 0.29919716, 0.94329540 },   { 0.57795747, -0.18491401, 0.79484085 },   { -0.21669700, -0.56680723, 0.79484085 } },
        { { -0.26198213, 0.86032112, -1.46116271 },  { -0.57795747, 0.18491401, -0.79484085 },  { -0.57263879, 0.80283022, -0.16597724 },  { 0.15442484, 0.93663526, 0.31443180 },    { 0.87616979, 0.45252409, 0.16597724 },    { 0.87085111, -0.16539212, -0.46288636 },  { 0.14378748, -0.29919716, -0.94329540 } },
        { { -1.55260126, 0.63983298, -0.35189006 },  { -0.82782211, 0.46458928, 0.31443180 },   { -0.26910779, 0.94870045, -0.16597724 },  { 0.21669700, 0.56680723, -0.79484085 },   { 0.14378748, -0.29919716, -0.94329540 },  { -0.41492683, -0.78330833, -0.46288636 }, { -0.90073163, -0.40141511, 0.16597724 } },
        { { -0.23167721, 0.04788982, -0.47172906 },  { -0.15442484, -0.93663526, -0.31443180 }, { -0.21872856, -0.80283022, 0.55463632 },  { 0.57263879, -0.80283022, 0.16597724 } },
        { { -0.33251560, -0.25225649, 0.32294908 },  { -0.10075848, 0.59839432, 0.79484085 },   { 0.00860580, 0.99980943, 0.01752268 },    { 0.69060887, 0.59839432, 0.40618176 } },
        { { 0.34088167, -1.65348103, -0.30591452 },  { 0.57263879, -0.80283022, 0.16597724 },   { -0.21872856, -0.80283022, 0.55463632 },  { -0.90073163, -0.40141511, 0.16597724 },  { -0.79136735, 0.00000000, -0.61134092 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.68200307, -0.40141511, -0.61134092 } },
        { { 0.02294870, 0.26742880, -0.45436908 },   { -0.78604867, 0.61791621, 0.01752268 },   { -0.40428948, 0.45252409, 0.79484085 },   { -0.89870007, -0.16539212, 0.40618176 } },
        { { -1.11918623, 0.29340185, 1.26693373 },   { -0.89870007, -0.16539212, 0.40618176 },  { -0.21669700, -0.56680723, 0.79484085 },  { 0.57795747, -0.18491401, 0.79484085 },   { 0.69060887, 0.59839432, 0.40618176 },    { 0.00860580, 0.99980943, 0.01752268 },    { -0.78604867, 0.61791621, 0.01752268 } },
        { { -1.11090645, 1.29388968, -0.64393578 },  { -0.78604867, 0.61791621, 0.01752268 },   { 0.00860580, 0.99980943, 0.01752268 },    { 0.49441060, 0.61791621, -0.61134092 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.79136735, 0.00000000, -0.61134092 } },
        { { -0.33313755, -0.32451436, 0.24941105 },  { -0.11265140, -0.78330833, -0.61134092 }, { 0.68200307, -0.40141511, -0.61134092 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { -0.46151692, -0.05737886, -0.24941105 }, { -0.68200307, 0.40141511, 0.61134092 },   { 0.11265140, 0.78330833, 0.61134092 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.36837866, 1.78424961, 0.06055910 },   { 0.03316764, 0.94870045, -0.31443180 },   { -0.76148684, 0.56680723, -0.31443180 },  { -0.87085111, 0.16539212, 0.46288636 },   { -0.14378748, 0.29919716, 0.94329540 },   { 0.41492683, 0.78330833, 0.46288636 } },
        { { -0.61335650, -1.58291940, -0.24888451 }, { -0.69060887, -0.59839432, -0.40618176 }, { 0.10075848, -0.59839432, -0.79484085 },  { 0.82782211, -0.46458928, -0.31443180 },  { 0.76351839, -0.33078424, 0.55463632 },   { -0.02784896, -0.33078424, 0.94329540 },  { -0.75491259, -0.46458928, 0.46288636 } },
        { { 0.29598093, -0.18169486, -0.39733907 },  { 0.21872856, 0.80283022, -0.55463632 },   { 0.15442484, 0.93663526, 0.31443180 },    { -0.57263879, 0.80283022, -0.16597724 } },
        { { 0.03670769, -0.39156353, -0.35189006 },  { 0.76148684, -0.56680723, 0.31443180 },   { 0.27568204, -0.18491401, 0.94329540 },   { 0.83439636, 0.29919716, 0.46288636 } },
        { { 0.33251560, 0.25225649, -0.32294908 },   { 0.10075848, -0.59839432, -0.79484085 },  { -0.69060887, -0.59839432, -0.40618176 }, { -0.00860580, -0.99980943, -0.01752268 } },
        { { -1.17532795, -0.02603785, -1.39314147 }, { -0.76351839, 0.33078424, -0.55463632 },  { 0.02784896, 0.33078424, -0.94329540 },   { 0.40428948, -0.45252409, -0.79484085 },  { -0.15442484, -0.93663526, -0.31443180 }, { -0.87616979, -0.45252409, -0.16597724 } },
        { { -0.10961721, -0.47444086, 0.20343551 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.27568204, 0.18491401, -0.94329540 },  { -0.76148684, 0.56680723, -0.31443180 } },
        { { 1.07810516, -1.29918786, -0.30591452 },  { 0.26910779, -0.94870045, 0.16597724 },   { -0.11265140, -0.78330833, -0.61134092 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.49441060, 0.61791621, -0.61134092 },   { 0.87616979, 0.45252409, 0.16597724 },    { 0.76351839, -0.33078424, 0.55463632 } },
        { { -0.75893424, -1.40235639, 0.88336419 },  { -0.21669700, -0.56680723, 0.79484085 },  { -0.89870007, -0.16539212, 0.40618176 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.11265140, -0.78330833, -0.61134092 }, { 0.26910779, -0.94870045, 0.16597724 } },
        { { 1.56381843, -0.90145342, 0.25450059 },   { 0.57263879, -0.80283022, 0.16597724 },   { 0.68200307, -0.40141511, -0.61134092 },  { 0.75491259, 0.46458928, -0.46288636 },   { 0.69060887, 0.59839432, 0.40618176 },    { 0.57795747, -0.18491401, 0.79484085 } },
        { { 0.02459586, 0.45879397, -0.25961356 },   { -0.79136735, 0.00000000, -0.61134092 },  { -0.90073163, -0.40141511, 0.16597724 },  { -0.41492683, -0.78330833, -0.46288636 } },
        { { 0.08970271, 0.51587953, 0.06571000 },    { 0.89870007, 0.16539212, -0.40618176 },   { 0.40428948, -0.45252409, -0.79484085 },  { 0.78604867, -0.61791621, -0.01752268 } },
        { { 0.28812638, 0.34462286, 0.27697354 },    { -0.02784896, -0.33078424, 0.94329540 },  { -0.03316764, -0.94870045, 0.31443180 },  { -0.75491259, -0.46458928, 0.46288636 } },
        { { -0.10734809, -0.21081782, 0.47172906 },  { -0.82782211, 0.46458928, 0.31443180 },   { -0.76351839, 0.33078424, -0.55463632 },  { -0.26910779, 0.94870045, -0.16597724 } },
        { { -0.37360233, 0.26742880, -0.25961356 },  { 0.49441060, 0.61791621, -0.61134092 },   { 0.87085111, -0.16539212, -0.46288636 },  { 0.87616979, 0.45252409, 0.16597724 } }
    },
    ["大十二面截半二十面体"] = {
        { { 1.49280876, 0.70710678, 0.53384054 },    { 0.99963249, 0.00000000, 0.02710869 },    { 0.03646110, 0.93807700, -0.34450273 },   { -0.36789873, 0.35831353, 0.85805707 },  { 0.84518078, -0.22144994, 0.48644566 },   { 0.49981625, 0.71662706, -0.48644566 },   { -0.49981625, 0.71662706, 0.48644566 },   { 0.46335514, -0.22144994, 0.85805707 },   { 0.86771498, 0.35831353, -0.34450273 },   { -0.34536453, 0.93807700, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.55173833, -1.51095153, -0.65274344 },  { 0.02638350, -0.99928426, 0.02710869 },   { -0.31898103, -0.06120726, -0.94578263 }, { 0.86771498, 0.35831353, -0.34450273 },  { 0.47966104, -0.83904158, 0.25677717 },   { -0.46720444, -0.51855621, -0.71611414 }, { 0.50604455, 0.48072805, -0.71611414 },   { 0.85140908, -0.45734895, 0.25677717 },   { -0.33528693, -0.87686974, -0.34450273 }, { 0.05276701, 0.32048536, -0.94578263 },   { 0.99963249, 0.00000000, 0.02710869 } },
        { { 0.98207124, 1.05286701, -1.05479711 },   { 0.86771498, 0.35831353, -0.34450273 },   { -0.31898103, -0.06120726, -0.94578263 }, { -0.34536453, 0.93807700, 0.02710869 } },
        { { 0.01927539, 1.68868945, 0.40177121 },    { 0.23983052, 0.74000615, 0.62838859 },    { 0.50604455, 0.48072805, -0.71611414 },   { -0.84518078, 0.22144994, -0.48644566 }, { -0.27629163, 0.64097073, 0.71611414 },   { 0.72334087, 0.64097073, -0.25677717 },   { -0.46335514, 0.22144994, -0.85805707 },  { -0.72956917, 0.48072805, 0.48644566 },   { 0.62165616, 0.74000615, 0.25677717 },    { 0.05276701, 0.32048536, -0.94578263 },   { -0.94686549, 0.32048536, 0.02710869 } },
        { { -1.42996415, -0.76831404, -0.85123458 }, { -0.93678789, -0.06120726, -0.34450273 }, { 0.27629163, -0.64097073, -0.71611414 },  { -0.72334087, -0.64097073, 0.25677717 }, { -0.31898103, -0.06120726, -0.94578263 }, { 0.02638350, -0.99928426, 0.02710869 } },
        { { 1.69347644, 0.51166727, -0.47962317 },   { 0.99963249, 0.00000000, 0.02710869 },    { 0.05276701, 0.32048536, -0.94578263 },   { 0.62165616, 0.74000615, 0.25677717 },   { 0.64803966, -0.25927811, -0.71611414 },  { 0.03646110, 0.93807700, -0.34450273 } },
        { { -1.29953850, 1.13351651, -0.19950869 },  { -0.34536453, 0.93807700, 0.02710869 },   { -0.31898103, -0.06120726, -0.94578263 }, { -0.72334087, -0.64097073, 0.25677717 }, { -0.49981625, 0.71662706, 0.48644566 },   { -0.23360222, 0.45734895, -0.85805707 },  { -0.62165616, -0.74000615, -0.25677717 }, { -0.64803966, 0.25927811, 0.71611414 },   { -0.24367982, 0.83904158, -0.48644566 },  { -0.46720444, -0.51855621, -0.71611414 }, { -0.73341847, -0.25927811, 0.62838859 } },
        { { -1.63815878, 0.18783745, -0.68318570 },  { -0.94686549, 0.32048536, 0.02710869 },   { 0.05276701, 0.32048536, -0.94578263 },   { -0.33528693, -0.87686974, -0.34450273 } },
        { { -1.47222031, 0.83215264, 0.70696081 },   { -0.94686549, 0.32048536, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.34536453, 0.93807700, 0.02710869 },  { -0.73341847, -0.25927811, 0.62838859 },  { 0.23983052, 0.74000615, 0.62838859 } },
        { { -0.66746045, -1.51095153, 0.53384054 },  { 0.02638350, -0.99928426, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.94686549, 0.32048536, 0.02710869 },  { -0.33528693, -0.87686974, -0.34450273 }, { 0.23360222, -0.45734895, 0.85805707 },   { -0.72956917, 0.48072805, 0.48644566 },   { -0.70318566, -0.51855621, -0.48644566 }, { 0.24367982, -0.83904158, 0.48644566 },   { -0.36789873, 0.35831353, 0.85805707 },   { -0.93678789, -0.06120726, -0.34450273 } },
        { { 1.57583013, 0.54456665, 0.48339455 },    { 0.62165616, 0.74000615, 0.25677717 },    { 0.23360222, -0.45734895, 0.85805707 },   { 0.49981625, -0.71662706, -0.48644566 }, { 0.72334087, 0.64097073, -0.25677717 },   { 0.31898103, 0.06120726, 0.94578263 },    { 0.34536453, -0.93807700, -0.02710869 },  { 0.73341847, 0.25927811, -0.62838859 },   { 0.46720444, 0.51855621, 0.71611414 },    { 0.24367982, -0.83904158, 0.48644566 },   { 0.64803966, -0.25927811, -0.71611414 } },
        { { -0.65889311, 0.90998570, 1.38685821 },   { -0.72956917, 0.48072805, 0.48644566 },   { 0.23360222, -0.45734895, 0.85805707 },   { 0.62165616, 0.74000615, 0.25677717 } },
        { { -0.44434751, 1.03448108, -1.44641226 },  { -0.24367982, 0.83904158, -0.48644566 },  { 0.36789873, -0.35831353, -0.85805707 },  { -0.84518078, 0.22144994, -0.48644566 }, { 0.50604455, 0.48072805, -0.71611414 },   { -0.46720444, -0.51855621, -0.71611414 } },
        { { 0.49684676, -1.58965403, -0.48949677 },  { 0.27629163, -0.64097073, -0.71611414 },  { 0.84518078, -0.22144994, 0.48644566 },   { -0.50604455, -0.48072805, 0.71611414 }, { -0.23983052, -0.74000615, -0.62838859 }, { 0.94686549, -0.32048536, -0.02710869 },  { -0.05276701, -0.32048536, 0.94578263 },  { -0.62165616, -0.74000615, -0.25677717 }, { 0.72956917, -0.48072805, -0.48644566 },  { 0.46335514, -0.22144994, 0.85805707 },   { -0.72334087, -0.64097073, 0.25677717 } },
        { { -0.92705900, 0.63464614, 1.38685821 },   { -0.49981625, 0.71662706, 0.48644566 },   { -0.72334087, -0.64097073, 0.25677717 },  { 0.46335514, -0.22144994, 0.85805707 } },
        { { 1.40421025, 0.90998570, -0.62105506 },   { 0.50604455, 0.48072805, -0.71611414 },   { 0.23983052, 0.74000615, 0.62838859 },    { 0.85140908, -0.45734895, 0.25677717 } },
        { { 1.41147988, 0.63464614, -0.88912239 },   { 0.49981625, 0.71662706, -0.48644566 },   { 0.84518078, -0.22144994, 0.48644566 },   { 0.27629163, -0.64097073, -0.71611414 } },
        { { 0.75405374, -1.16846041, -1.11879087 },  { 0.64803966, -0.25927811, -0.71611414 },  { 0.24367982, -0.83904158, 0.48644566 },   { -0.70318566, -0.51855621, -0.48644566 } },
        { { -0.16723105, 0.16287402, 1.81802367 },   { -0.36789873, 0.35831353, 0.85805707 },   { 0.24367982, -0.83904158, 0.48644566 },   { 0.46720444, 0.51855621, 0.71611414 },   { -0.50604455, -0.48072805, 0.71611414 },  { 0.84518078, -0.22144994, 0.48644566 } },
        { { 1.43383501, -1.03448108, 0.48339455 },   { 0.47966104, -0.83904158, 0.25677717 },   { 0.86771498, 0.35831353, -0.34450273 },   { 0.46335514, -0.22144994, 0.85805707 },  { 0.72956917, -0.48072805, -0.48644566 },  { 0.70318566, 0.51855621, 0.48644566 } },
        { { 1.05207676, -0.65278846, 1.21674377 },   { 0.85140908, -0.45734895, 0.25677717 },   { 0.23983052, 0.74000615, 0.62838859 },    { -0.73341847, -0.25927811, 0.62838859 }, { 0.47966104, -0.83904158, 0.25677717 },   { 0.70318566, 0.51855621, 0.48644566 },    { -0.64803966, 0.25927811, 0.71611414 },   { -0.03646110, -0.93807700, 0.34450273 },  { 0.93678789, 0.06120726, 0.34450273 },    { -0.27629163, 0.64097073, 0.71611414 },   { -0.49981625, -0.71662706, 0.48644566 } },
        { { 0.45415735, -1.40603225, 1.08467444 },   { 0.23360222, -0.45734895, 0.85805707 },   { -0.33528693, -0.87686974, -0.34450273 }, { 0.85140908, -0.45734895, 0.25677717 },  { -0.49981625, -0.71662706, 0.48644566 },  { 0.49981625, -0.71662706, -0.48644566 } },
        { { 0.07562394, -0.44553122, -1.67608074 },  { 0.27629163, -0.64097073, -0.71611414 },  { -0.93678789, -0.06120726, -0.34450273 }, { 0.03646110, 0.93807700, -0.34450273 },  { 0.64803966, -0.25927811, -0.71611414 },  { -0.70318566, -0.51855621, -0.48644566 }, { -0.47966104, 0.83904158, -0.25677717 },  { 0.73341847, 0.25927811, -0.62838859 },   { -0.23983052, -0.74000615, -0.62838859 }, { -0.85140908, 0.45734895, -0.25677717 },  { 0.49981625, 0.71662706, -0.48644566 } },
        { { -1.39306980, 0.15335374, 1.02435485 },   { -0.86771498, -0.35831353, 0.34450273 },  { 0.31898103, 0.06120726, 0.94578263 },    { -0.02638350, 0.99928426, -0.02710869 }, { -0.99963249, 0.00000000, -0.02710869 },  { -0.05276701, -0.32048536, 0.94578263 },  { 0.33528693, 0.87686974, 0.34450273 },    { -0.85140908, 0.45734895, -0.25677717 },  { -0.50604455, -0.48072805, 0.71611414 },  { 0.46720444, 0.51855621, 0.71611414 },    { -0.47966104, 0.83904158, -0.25677717 } },
        { { 1.13882112, 1.16846041, -0.72344767 },   { 0.73341847, 0.25927811, -0.62838859 },   { -0.47966104, 0.83904158, -0.25677717 },  { 0.46720444, 0.51855621, 0.71611414 } },
        { { 1.15058362, 0.72295165, -1.15718972 },   { 0.72334087, 0.64097073, -0.25677717 },   { 0.49981625, -0.71662706, -0.48644566 },  { -0.46335514, 0.22144994, -0.85805707 } },
        { { -1.31550011, -1.25167343, 0.24995468 },  { -0.62165616, -0.74000615, -0.25677717 }, { -0.05276701, -0.32048536, 0.94578263 },  { -0.99963249, 0.00000000, -0.02710869 }, { -0.03646110, -0.93807700, 0.34450273 },  { -0.64803966, 0.25927811, 0.71611414 } },
        { { 1.64992128, -0.63334622, 0.24944364 },   { 0.93678789, 0.06120726, 0.34450273 },    { -0.03646110, -0.93807700, 0.34450273 },  { 0.36789873, -0.35831353, -0.85805707 } },
        { { 1.02913088, 1.38853702, -0.16222913 },   { 0.33528693, 0.87686974, 0.34450273 },    { 0.94686549, -0.32048536, -0.02710869 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.02638350, 0.99928426, -0.02710869 },  { 0.93678789, 0.06120726, 0.34450273 },    { 0.36789873, -0.35831353, -0.85805707 },  { -0.24367982, 0.83904158, -0.48644566 },  { 0.70318566, 0.51855621, 0.48644566 },    { 0.72956917, -0.48072805, -0.48644566 },  { -0.23360222, 0.45734895, -0.85805707 } },
        { { 1.42996415, 0.76831404, 0.85123458 },    { 0.93678789, 0.06120726, 0.34450273 },    { -0.02638350, 0.99928426, -0.02710869 },  { 0.31898103, 0.06120726, 0.94578263 },   { 0.72334087, 0.64097073, -0.25677717 },   { -0.27629163, 0.64097073, 0.71611414 } },
        { { -1.13799623, -1.16926381, -0.72344767 }, { -0.23983052, -0.74000615, -0.62838859 }, { -0.50604455, -0.48072805, 0.71611414 },  { -0.85140908, 0.45734895, -0.25677717 } },
        { { -1.43383501, 1.03448108, -0.48339455 },  { -0.47966104, 0.83904158, -0.25677717 },  { -0.70318566, -0.51855621, -0.48644566 }, { -0.72956917, 0.48072805, 0.48644566 },  { -0.46335514, 0.22144994, -0.85805707 },  { -0.86771498, -0.35831353, 0.34450273 } },
        { { -0.45415735, 1.40603225, -1.08467444 },  { -0.23360222, 0.45734895, -0.85805707 },  { -0.49981625, 0.71662706, 0.48644566 },   { 0.49981625, 0.71662706, -0.48644566 },  { -0.85140908, 0.45734895, -0.25677717 },  { 0.33528693, 0.87686974, 0.34450273 } },
        { { 0.20462477, -0.63334622, 1.65607701 },   { 0.31898103, 0.06120726, 0.94578263 },    { -0.86771498, -0.35831353, 0.34450273 },  { 0.34536453, -0.93807700, -0.02710869 } },
        { { -0.57693704, 0.56190557, -1.59279490 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.99963249, 0.00000000, -0.02710869 },  { -0.02638350, 0.99928426, -0.02710869 } },
        { { -0.14781173, -1.64518378, -0.53384054 }, { 0.34536453, -0.93807700, -0.02710869 },  { -0.86771498, -0.35831353, 0.34450273 },  { -0.46335514, 0.22144994, -0.85805707 }, { 0.49981625, -0.71662706, -0.48644566 },  { -0.49981625, -0.71662706, 0.48644566 },  { -0.84518078, 0.22144994, -0.48644566 },  { 0.36789873, -0.35831353, -0.85805707 },  { -0.03646110, -0.93807700, 0.34450273 },  { -0.99963249, 0.00000000, -0.02710869 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { -0.87260709, -1.42773852, -0.62105506 }, { -0.46720444, -0.51855621, -0.71611414 }, { 0.47966104, -0.83904158, 0.25677717 },   { -0.73341847, -0.25927811, 0.62838859 } },
        { { -1.08103213, 1.05286701, 0.95311615 },   { -0.36789873, 0.35831353, 0.85805707 },   { 0.03646110, 0.93807700, -0.34450273 },   { -0.93678789, -0.06120726, -0.34450273 } },
        { { -0.75405374, 1.16846041, 1.11879087 },   { -0.64803966, 0.25927811, 0.71611414 },   { 0.70318566, 0.51855621, 0.48644566 },    { -0.24367982, 0.83904158, -0.48644566 } },
        { { -0.69233221, -1.16926381, -1.15718972 }, { -0.62165616, -0.74000615, -0.25677717 }, { -0.23360222, 0.45734895, -0.85805707 },  { 0.72956917, -0.48072805, -0.48644566 } },
        { { -1.18795526, 0.72295165, 1.11879087 },   { -0.27629163, 0.64097073, 0.71611414 },   { -0.84518078, 0.22144994, -0.48644566 },  { -0.49981625, -0.71662706, 0.48644566 } },
        { { 1.63815878, -0.18783745, 0.68318570 },   { 0.94686549, -0.32048536, -0.02710869 },  { 0.33528693, 0.87686974, 0.34450273 },    { -0.05276701, -0.32048536, 0.94578263 } },
        { { 1.57656953, -0.56190557, 0.61990359 },   { 0.99963249, 0.00000000, 0.02710869 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.02638350, -0.99928426, 0.02710869 } },
        { { 0.87071936, -1.44974427, -0.70696081 },  { 0.34536453, -0.93807700, -0.02710869 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.94686549, -0.32048536, -0.02710869 }, { -0.23983052, -0.74000615, -0.62838859 }, { 0.73341847, 0.25927811, -0.62838859 } }
    },
    ["大立方截半立方体"] = {
        { { 1.62381706, 0.38268343, 0.75760692 },    { 0.99687394, 0.00000000, 0.07900857 },    { 0.04275913, 0.88663147, 0.46049571 },    { 0.39520729, -0.36725478, 0.84198285 },   { 0.85088513, 0.51937669, -0.07900857 },   { -0.14598881, 0.51937669, 0.84198285 },   { 0.80812600, -0.36725478, 0.46049571 },   { 0.45567784, 0.88663147, 0.07900857 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.88049836, -0.51937669, -1.52058120 },  { 0.14598881, -0.51937669, -0.84198285 },  { 0.49843697, 0.73450956, -0.46049571 },   { 0.85088513, -0.51937669, -0.07900857 },  { -0.00000000, -0.00000000, -1.00000000 }, { 0.85088513, 0.51937669, -0.07900857 },   { 0.49843697, -0.73450956, -0.46049571 },  { 0.14598881, 0.51937669, -0.84198285 },   { 0.99687394, 0.00000000, 0.07900857 } },
        { { 1.54263555, -0.36725478, -0.21810263 },  { 0.80812600, -0.36725478, 0.46049571 },   { -0.04275913, -0.88663146, -0.46049571 }, { -0.39520729, 0.36725478, -0.84198285 },  { 0.45567784, 0.88663147, 0.07900857 } },
        { { 0.19598949, 1.81051100, -0.20207606 },   { 0.45567784, 0.88663147, 0.07900857 },    { -0.39520729, 0.36725478, -0.84198285 },  { -0.49843697, 0.73450956, 0.46049571 },   { 0.49843697, 0.73450956, -0.46049571 },   { -0.80812600, 0.36725478, -0.46049571 },  { 0.04275913, 0.88663147, 0.46049571 },    { 0.14598881, 0.51937669, -0.84198285 },   { -0.85088513, 0.51937669, 0.07900857 } },
        { { -1.43440317, 1.04696927, 0.29821142 },   { -0.49843697, 0.73450956, 0.46049571 },   { -0.39520729, 0.36725478, -0.84198285 },  { -0.85088513, -0.51937669, 0.07900857 } },
        { { 1.63297787, 0.75434448, -0.08327572 },   { 0.99687394, 0.00000000, 0.07900857 },    { 0.14598881, 0.51937669, -0.84198285 },   { 0.04275913, 0.88663147, 0.46049571 } },
        { { 1.25656228, -0.92387953, 0.36009321 },   { 0.99687394, 0.00000000, 0.07900857 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.85088513, -0.51937669, 0.07900857 },  { 0.14598881, -0.51937669, -0.84198285 } },
        { { -1.47782825, 0.13669326, -0.59958977 },  { -0.85088513, 0.51937669, 0.07900857 },   { 0.14598881, 0.51937669, -0.84198285 },   { 0.49843697, -0.73450956, -0.46049571 },  { -0.49843697, -0.73450956, 0.46049571 } },
        { { -1.58539468, -0.51937669, 0.75760692 },  { -0.85088513, -0.51937669, 0.07900857 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.85088513, 0.51937669, 0.07900857 },   { -0.49843697, -0.73450956, 0.46049571 },  { -0.14598881, 0.51937669, 0.84198285 },   { -0.99687394, -0.00000000, -0.07900857 }, { -0.14598881, -0.51937669, 0.84198285 },  { -0.49843697, 0.73450956, 0.46049571 } },
        { { 0.41060934, 1.04696927, -1.40635788 },   { 0.49843697, 0.73450956, -0.46049571 },   { 0.14598881, -0.51937669, -0.84198285 },  { -0.80812600, 0.36725478, -0.46049571 } },
        { { -0.19598949, -1.81051100, 0.20207606 },  { -0.45567784, -0.88663146, -0.07900857 }, { 0.85088513, -0.51937669, -0.07900857 },  { -0.14598881, -0.51937669, 0.84198285 },  { -0.04275913, -0.88663146, -0.46049571 }, { 0.80812600, -0.36725478, 0.46049571 },   { -0.49843697, -0.73450956, 0.46049571 },  { 0.49843697, -0.73450956, -0.46049571 },  { 0.39520729, -0.36725478, 0.84198285 } },
        { { 1.78685133, 0.20691697, 0.08327572 },    { 0.85088513, 0.51937669, -0.07900857 },   { 0.39520729, -0.36725478, 0.84198285 },   { 0.49843697, -0.73450956, -0.46049571 } },
        { { 0.59119678, 1.44325622, -0.36009321 },   { 0.85088513, 0.51937669, -0.07900857 },   { -0.00000000, -0.00000000, -1.00000000 }, { -0.99687394, -0.00000000, -0.07900857 }, { -0.14598881, 0.51937669, 0.84198285 } },
        { { -1.63297787, -0.75434448, 0.08327572 },  { -0.99687394, -0.00000000, -0.07900857 }, { -0.04275913, -0.88663146, -0.46049571 }, { -0.14598881, -0.51937669, 0.84198285 } },
        { { -1.43506912, -0.01542865, -1.13909406 }, { -0.80812600, 0.36725478, -0.46049571 },  { 0.14598881, -0.51937669, -0.84198285 },  { -0.85088513, -0.51937669, 0.07900857 },  { -0.39520729, 0.36725478, -0.84198285 },  { -0.04275913, -0.88663146, -0.46049571 }, { -0.99687394, -0.00000000, -0.07900857 }, { -0.00000000, -0.00000000, -1.00000000 }, { -0.45567784, -0.88663146, -0.07900857 } },
        { { 1.12538009, 1.11719299, 0.21810263 },    { 0.49843697, 0.73450956, -0.46049571 },   { -0.49843697, 0.73450956, 0.46049571 },   { -0.14598881, -0.51937669, 0.84198285 },  { 0.85088513, -0.51937669, -0.07900857 } },
        { { 0.24364319, 1.64097594, 0.70030216 },    { 0.45567784, 0.88663147, 0.07900857 },    { -0.85088513, 0.51937669, 0.07900857 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.05816118, 0.20691697, 1.78784502 },   { -0.14598881, 0.51937669, 0.84198285 },   { -0.49843697, -0.73450956, 0.46049571 },  { 0.80812600, -0.36725478, 0.46049571 } },
        { { 0.21203464, -0.75434448, -1.62129358 },  { -0.00000000, -0.00000000, -1.00000000 }, { 0.85088513, -0.51937669, -0.07900857 },  { -0.45567784, -0.88663146, -0.07900857 } },
        { { -1.54263555, 0.36725478, 0.21810263 },   { -0.80812600, 0.36725478, -0.46049571 },  { -0.45567784, -0.88663146, -0.07900857 }, { 0.39520729, -0.36725478, 0.84198285 },   { 0.04275913, 0.88663147, 0.46049571 } }
    },
    ["八面半八面体"] = {
        { { 0.86602540, 1.00000000, 0.50000000 },    { 0.86602540, 0.00000000, 0.50000000 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },  { -0.86602540, 0.00000000, -0.50000000 }, { -0.86602540, 0.00000000, 0.50000000 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.76007966, -1.14982991, -0.31649658 },  { 0.28867513, -0.81649658, 0.50000000 },  { -0.57735027, -0.81649658, -0.00000000 }, { -0.86602540, 0.00000000, -0.50000000 }, { -0.28867513, 0.81649658, -0.50000000 }, { 0.57735027, 0.81649658, -0.00000000 }, { 0.86602540, 0.00000000, 0.50000000 } },
        { { -1.80883445, -0.33333333, -0.50000000 }, { -0.86602540, 0.00000000, -0.50000000 }, { -0.57735027, -0.81649658, -0.00000000 }, { -0.86602540, 0.00000000, 0.50000000 } },
        { { -0.39462088, -0.33333333, 1.31649658 },  { -0.86602540, 0.00000000, 0.50000000 },  { -0.57735027, -0.81649658, -0.00000000 }, { 0.28867513, -0.81649658, -0.50000000 }, { 0.86602540, 0.00000000, -0.50000000 },  { 0.57735027, 0.81649658, -0.00000000 }, { -0.28867513, 0.81649658, 0.50000000 } },
        { { 0.28867513, 0.18350342, -0.50000000 },   { 0.28867513, -0.81649658, -0.50000000 }, { -0.57735027, -0.81649658, -0.00000000 }, { 0.28867513, -0.81649658, 0.50000000 } },
        { { -0.07678364, -0.33333333, 0.50000000 },  { 0.86602540, 0.00000000, 0.50000000 },   { 0.57735027, 0.81649658, -0.00000000 },   { 0.86602540, 0.00000000, -0.50000000 } },
        { { -0.28867513, 1.81649658, 0.50000000 },   { -0.28867513, 0.81649658, 0.50000000 },  { 0.57735027, 0.81649658, -0.00000000 },   { -0.28867513, 0.81649658, -0.50000000 } },
        { { -0.65413391, -1.14982991, 0.50000000 },  { 0.28867513, -0.81649658, 0.50000000 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.28867513, 0.81649658, 0.50000000 },  { -0.28867513, 0.81649658, -0.50000000 }, { 0.00000000, 0.00000000, -1.00000000 }, { 0.28867513, -0.81649658, -0.50000000 } },
        { { -0.39462088, -0.33333333, -0.31649658 }, { -0.86602540, 0.00000000, 0.50000000 },  { -0.28867513, 0.81649658, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.47140452, -0.33333333, -0.18350342 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.28867513, 0.81649658, -0.50000000 },  { -0.86602540, 0.00000000, -0.50000000 } },
        { { 0.47140452, -0.33333333, -1.81649658 },  { 0.00000000, 0.00000000, -1.00000000 },  { 0.86602540, 0.00000000, -0.50000000 },   { 0.28867513, -0.81649658, -0.50000000 } },
        { { 1.33742992, -0.33333333, 1.31649658 },   { 0.86602540, 0.00000000, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.28867513, -0.81649658, 0.50000000 } }
    },
    ["四角反棱柱"] = {
        { { 1.51050710, 0.44188477, 0.97357263 },    { 0.96528366, 0.00000000, 0.26120387 },   { 0.19991679, 0.94435471, 0.26120387 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.39116453, -0.76536686, 1.51108108 },   { 0.00000000, 0.00000000, 1.00000000 },   { -0.56545007, -0.78232905, 0.26120387 },  { 0.39983358, -0.78232905, -0.47759225 }, { 0.96528366, 0.00000000, 0.26120387 } },
        { { -0.31938450, 0.62491943, 1.71236876 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.19991679, 0.94435471, 0.26120387 },    { -0.88247541, 0.39116453, 0.26120387 } },
        { { -0.67751684, -0.18303466, 1.71236876 },  { 0.00000000, 0.00000000, 1.00000000 },   { -0.88247541, 0.39116453, 0.26120387 },   { -0.56545007, -0.78232905, 0.26120387 } },
        { { 1.82989160, -0.18303466, -0.20671857 },  { 0.96528366, 0.00000000, 0.26120387 },   { 0.39983358, -0.78232905, -0.47759225 },  { 0.48264183, 0.39116453, -0.78361162 } },
        { { -1.27363994, 1.15653139, -0.24987721 },  { -0.88247541, 0.39116453, 0.26120387 },  { 0.19991679, 0.94435471, 0.26120387 },    { 0.48264183, 0.39116453, -0.78361162 },  { -0.59975037, -0.16202565, -0.78361162 } },
        { { 1.73634604, 0.62491943, 0.13898072 },    { 0.96528366, 0.00000000, 0.26120387 },   { 0.48264183, 0.39116453, -0.78361162 },   { 0.19991679, 0.94435471, 0.26120387 } },
        { { -1.84062891, 0.13231442, 0.13898072 },   { -0.88247541, 0.39116453, 0.26120387 },  { -0.59975037, -0.16202565, -0.78361162 }, { -0.56545007, -0.78232905, 0.26120387 } },
        { { -0.92358241, -1.59028315, -0.20671857 }, { -0.56545007, -0.78232905, 0.26120387 }, { -0.59975037, -0.16202565, -0.78361162 }, { 0.39983358, -0.78232905, -0.47759225 } },
        { { 0.53212697, -1.04117916, -1.43440732 },  { 0.39983358, -0.78232905, -0.47759225 }, { -0.59975037, -0.16202565, -0.78361162 }, { 0.48264183, 0.39116453, -0.78361162 } }
    },
    ["小斜方立方体"] = {
        { { 0.53082558, 0.92387953, 0.38711409 },    { 0.66759922, 0.00000000, 0.74452084 },    { 0.97276335, -0.19342714, 0.12773958 },   { 0.73673139, -0.46697442, -0.48904168 }, { 0.09776764, -0.66040155, -0.74452084 },  { -0.56983158, -0.66040155, -0.48904168 }, { -0.87499571, -0.46697442, 0.12773958 }, { -0.63896374, -0.19342714, 0.74452084 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.14291724, 0.93099960, 1.35189789 },    { 0.56983158, 0.66040155, 0.48904168 },    { 0.04888382, 0.99060233, 0.12773958 },    { -0.59007992, 0.79717519, -0.12773958 }, { -0.97276335, 0.19342714, -0.12773958 },  { -0.87499571, -0.46697442, 0.12773958 },  { -0.35404795, -0.79717519, 0.48904168 }, { 0.28491579, -0.60374806, 0.74452084 },  { 0.66759922, 0.00000000, 0.74452084 } },
        { { 0.05895312, -0.46697442, -0.22966716 },  { -0.87499571, -0.46697442, 0.12773958 },  { -0.97276335, 0.19342714, -0.12773958 },  { -0.73673139, 0.46697442, 0.48904168 },  { -0.63896374, -0.19342714, 0.74452084 } },
        { { -0.14888749, -0.33523543, -0.37381453 }, { -0.35404795, -0.79717519, 0.48904168 },  { -0.63896374, -0.19342714, 0.74452084 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.28491579, -0.60374806, 0.74452084 } },
        { { -0.34970377, 1.83522553, 0.48514633 },   { 0.04888382, 0.99060233, 0.12773958 },    { -0.59007992, 0.79717519, -0.12773958 },  { -0.73673139, 0.46697442, 0.48904168 },  { -0.09776764, 0.66040155, 0.74452084 } },
        { { 1.39638759, -0.46193977, 1.24997030 },   { 0.66759922, 0.00000000, 0.74452084 },    { 0.28491579, -0.60374806, 0.74452084 },   { 0.59007992, -0.79717519, 0.12773958 },  { 0.97276335, -0.19342714, 0.12773958 } },
        { { 0.33739845, -0.38268343, -0.11833537 },  { 0.66759922, 0.00000000, 0.74452084 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.09776764, 0.66040155, 0.74452084 },  { 0.56983158, 0.66040155, 0.48904168 } },
        { { -0.60897297, -0.87434611, 0.38711409 },  { 0.28491579, -0.60374806, 0.74452084 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.09776764, 0.66040155, 0.74452084 },  { 0.04888382, 0.99060233, 0.12773958 },    { 0.35404795, 0.79717519, -0.48904168 },   { 0.63896374, 0.19342714, -0.74452084 },  { 0.73673139, -0.46697442, -0.48904168 }, { 0.59007992, -0.79717519, 0.12773958 } },
        { { -0.07286639, 1.06777324, 0.37381453 },   { 0.35404795, 0.79717519, -0.48904168 },   { -0.28491579, 0.60374806, -0.74452084 },  { -0.66759922, 0.00000000, -0.74452084 }, { -0.56983158, -0.66040155, -0.48904168 }, { -0.04888382, -0.99060233, -0.12773958 }, { 0.59007992, -0.79717519, 0.12773958 },  { 0.97276335, -0.19342714, 0.12773958 },  { 0.87499571, 0.46697442, -0.12773958 } },
        { { 1.57291257, 0.19342714, -1.10192758 },   { 0.63896374, 0.19342714, -0.74452084 },   { 0.87499571, 0.46697442, -0.12773958 },   { 0.97276335, -0.19342714, 0.12773958 },  { 0.73673139, -0.46697442, -0.48904168 } },
        { { 0.49635524, -1.50502475, -1.10192758 },  { 0.09776764, -0.66040155, -0.74452084 },  { 0.73673139, -0.46697442, -0.48904168 },  { 0.59007992, -0.79717519, 0.12773958 },  { -0.04888382, -0.99060233, -0.12773958 } },
        { { 0.42796842, -0.27771812, 0.11833537 },   { 0.09776764, -0.66040155, -0.74452084 },  { -0.00000000, 0.00000000, -1.00000000 },  { -0.66759922, 0.00000000, -0.74452084 }, { -0.56983158, -0.66040155, -0.48904168 } },
        { { -1.70155173, 0.65536690, -0.63318905 },  { -0.97276335, 0.19342714, -0.12773958 },  { -0.59007992, 0.79717519, -0.12773958 },  { -0.28491579, 0.60374806, -0.74452084 }, { -0.66759922, 0.00000000, -0.74452084 } },
        { { 0.30380884, 1.06777324, 0.22966716 },    { -0.59007992, 0.79717519, -0.12773958 },  { -0.73673139, 0.46697442, 0.48904168 },   { -0.63896374, -0.19342714, 0.74452084 }, { -0.35404795, -0.79717519, 0.48904168 },  { -0.04888382, -0.99060233, -0.12773958 }, { 0.09776764, -0.66040155, -0.74452084 }, { -0.00000000, 0.00000000, -1.00000000 }, { -0.28491579, 0.60374806, -0.74452084 } },
        { { -0.59995775, -0.45690512, 0.84644842 },  { -0.73673139, 0.46697442, 0.48904168 },   { -0.97276335, 0.19342714, -0.12773958 },  { -0.66759922, 0.00000000, -0.74452084 }, { -0.00000000, 0.00000000, -1.00000000 },  { 0.63896374, 0.19342714, -0.74452084 },   { 0.87499571, 0.46697442, -0.12773958 },  { 0.56983158, 0.66040155, 0.48904168 },   { -0.09776764, 0.66040155, 0.74452084 } },
        { { -1.10519282, -1.50502475, -0.48904168 }, { -0.56983158, -0.66040155, -0.48904168 }, { -0.04888382, -0.99060233, -0.12773958 }, { -0.35404795, -0.79717519, 0.48904168 }, { -0.87499571, -0.46697442, 0.12773958 } },
        { { 0.20516046, 0.46193977, -1.86285621 },   { -0.00000000, 0.00000000, -1.00000000 },  { -0.28491579, 0.60374806, -0.74452084 },  { 0.35404795, 0.79717519, -0.48904168 },  { 0.63896374, 0.19342714, -0.74452084 } },
        { { 1.41035695, 1.31159761, -0.12773958 },   { 0.87499571, 0.46697442, -0.12773958 },   { 0.35404795, 0.79717519, -0.48904168 },   { 0.04888382, 0.99060233, 0.12773958 },   { 0.56983158, 0.66040155, 0.48904168 } }
    },
    ["十二面体"] = {
        { { 0.97019767, 0.52573111, 1.54001046 },    { 0.66666667, 0.00000000, 0.74535599 },    { 0.74535599, 0.57735027, 0.33333333 },    { 0.12732200, 0.93417236, 0.33333333 },    { -0.33333333, 0.57735027, 0.74535599 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.72760294, -0.57735027, 0.52092581 },   { 0.74535599, -0.57735027, 0.33333333 },   { 0.87267800, -0.35682209, -0.33333333 },  { 0.87267800, 0.35682209, -0.33333333 },   { 0.74535599, 0.57735027, 0.33333333 },    { 0.66666667, 0.00000000, 0.74535599 } },
        { { -0.36380147, 1.78482317, 0.52092581 },   { 0.12732200, 0.93417236, 0.33333333 },    { -0.12732200, 0.93417236, -0.33333333 },  { -0.74535599, 0.57735027, -0.33333333 },  { -0.87267800, 0.35682209, 0.33333333 },   { -0.33333333, 0.57735027, 0.74535599 } },
        { { -1.36380147, -1.20747290, 0.52092581 },  { -0.87267800, -0.35682209, 0.33333333 },  { -0.74535599, -0.57735027, -0.33333333 }, { -0.12732200, -0.93417236, -0.33333333 }, { 0.12732200, -0.93417236, 0.33333333 },   { -0.33333333, -0.57735027, 0.74535599 } },
        { { 0.97019767, -0.52573111, 1.54001046 },   { 0.66666667, 0.00000000, 0.74535599 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.33333333, -0.57735027, 0.74535599 },  { 0.12732200, -0.93417236, 0.33333333 },   { 0.74535599, -0.57735027, 0.33333333 } },
        { { -0.94039533, -0.57735027, 1.54001046 },  { -0.33333333, -0.57735027, 0.74535599 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.33333333, 0.57735027, 0.74535599 },   { -0.87267800, 0.35682209, 0.33333333 },   { -0.87267800, -0.35682209, 0.33333333 } },
        { { 1.47973999, -0.35682209, -1.12798781 },  { 0.87267800, -0.35682209, -0.33333333 },  { 0.33333333, -0.57735027, -0.74535599 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.33333333, 0.57735027, -0.74535599 },   { 0.87267800, 0.35682209, -0.33333333 } },
        { { -0.43085300, 1.45990347, -1.12798781 },  { -0.12732200, 0.93417236, -0.33333333 },  { 0.33333333, 0.57735027, -0.74535599 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.66666667, 0.00000000, -0.74535599 },  { -0.74535599, 0.57735027, -0.33333333 } },
        { { -1.04888699, -1.10308138, -1.12798781 }, { -0.74535599, -0.57735027, -0.33333333 }, { -0.66666667, 0.00000000, -0.74535599 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.33333333, -0.57735027, -0.74535599 },  { -0.12732200, -0.93417236, -0.33333333 } },
        { { 1.36380147, -1.20747290, -0.52092581 },  { 0.87267800, -0.35682209, -0.33333333 },  { 0.74535599, -0.57735027, 0.33333333 },   { 0.12732200, -0.93417236, 0.33333333 },   { -0.12732200, -0.93417236, -0.33333333 }, { 0.33333333, -0.57735027, -0.74535599 } },
        { { 1.36380147, 1.20747290, -0.52092581 },   { 0.87267800, 0.35682209, -0.33333333 },   { 0.33333333, 0.57735027, -0.74535599 },   { -0.12732200, 0.93417236, -0.33333333 },  { 0.12732200, 0.93417236, 0.33333333 },    { 0.74535599, 0.57735027, 0.33333333 } },
        { { -1.72760294, 0.57735027, -0.52092581 },  { -0.74535599, 0.57735027, -0.33333333 },  { -0.66666667, 0.00000000, -0.74535599 },  { -0.74535599, -0.57735027, -0.33333333 }, { -0.87267800, -0.35682209, 0.33333333 },  { -0.87267800, 0.35682209, 0.33333333 } }
    },
    ["三角反棱柱"] = {
        { { 1.57735027, 0.57735027, 0.57735027 },    { 1.00000000, 0.00000000, 0.00000000 },  { 0.00000000, 1.00000000, 0.00000000 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.57735027, -0.57735027, 1.57735027 },   { 0.00000000, 0.00000000, 1.00000000 },  { -0.00000000, -1.00000000, 0.00000000 }, { 1.00000000, 0.00000000, 0.00000000 } },
        { { -0.57735027, 0.57735027, 1.57735027 },   { 0.00000000, 0.00000000, 1.00000000 },  { 0.00000000, 1.00000000, 0.00000000 },   { -1.00000000, 0.00000000, 0.00000000 } },
        { { -0.57735027, -0.57735027, 1.57735027 },  { 0.00000000, 0.00000000, 1.00000000 },  { -1.00000000, 0.00000000, 0.00000000 },  { -0.00000000, -1.00000000, 0.00000000 } },
        { { 1.57735027, -0.57735027, -0.57735027 },  { 1.00000000, 0.00000000, 0.00000000 },  { -0.00000000, -1.00000000, 0.00000000 }, { 0.00000000, -0.00000000, -1.00000000 } },
        { { 1.57735027, 0.57735027, -0.57735027 },   { 1.00000000, 0.00000000, 0.00000000 },  { 0.00000000, -0.00000000, -1.00000000 }, { 0.00000000, 1.00000000, 0.00000000 } },
        { { -0.57735027, 1.57735027, -0.57735027 },  { 0.00000000, 1.00000000, 0.00000000 },  { 0.00000000, -0.00000000, -1.00000000 }, { -1.00000000, 0.00000000, 0.00000000 } },
        { { -1.57735027, -0.57735027, -0.57735027 }, { -1.00000000, 0.00000000, 0.00000000 }, { 0.00000000, -0.00000000, -1.00000000 }, { -0.00000000, -1.00000000, 0.00000000 } }
    },
    ["大斜方十二面体 "] = {
        { { 1.15987517, 0.97324899, 0.19175585 },    { 0.99963249, 0.00000000, 0.02710869 },    { 0.05276701, 0.32048536, -0.94578263 },   { -0.94686549, 0.32048536, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.15438521, 1.12395102, 0.61935854 },   { 0.03646110, 0.93807700, -0.34450273 },   { -0.93678789, -0.06120726, -0.34450273 }, { 0.02638350, -0.99928426, 0.02710869 },   { 0.99963249, 0.00000000, 0.02710869 } },
        { { 0.27332214, -0.62819793, -0.71916525 },  { 0.05276701, 0.32048536, -0.94578263 },   { 0.62165616, 0.74000615, 0.25677717 },    { -0.72956917, 0.48072805, 0.48644566 },   { -0.46335514, 0.22144994, -0.85805707 },  { 0.72334087, 0.64097073, -0.25677717 },   { -0.27629163, 0.64097073, 0.71611414 },   { -0.84518078, 0.22144994, -0.48644566 },  { 0.50604455, 0.48072805, -0.71611414 },   { 0.23983052, 0.74000615, 0.62838859 },    { -0.94686549, 0.32048536, 0.02710869 } },
        { { -0.24294393, 0.45046002, -0.85123458 },  { -0.93678789, -0.06120726, -0.34450273 }, { -0.36789873, 0.35831353, 0.85805707 },   { 0.24367982, -0.83904158, 0.48644566 },   { -0.70318566, -0.51855621, -0.48644566 }, { -0.72956917, 0.48072805, 0.48644566 },   { 0.23360222, -0.45734895, 0.85805707 },   { -0.33528693, -0.87686974, -0.34450273 }, { -0.94686549, 0.32048536, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.02638350, -0.99928426, 0.02710869 } },
        { { -1.27315500, 0.13423225, -1.17240000 },  { -0.31898103, -0.06120726, -0.94578263 }, { -0.72334087, -0.64097073, 0.25677717 },  { -0.49981625, 0.71662706, 0.48644566 },   { -0.23360222, 0.45734895, -0.85805707 },  { -0.62165616, -0.74000615, -0.25677717 }, { -0.64803966, 0.25927811, 0.71611414 },   { -0.24367982, 0.83904158, -0.48644566 },  { -0.46720444, -0.51855621, -0.71611414 }, { -0.73341847, -0.25927811, 0.62838859 },  { -0.34536453, 0.93807700, 0.02710869 } },
        { { 1.52498732, -0.51166727, -0.65274344 },  { 0.99963249, 0.00000000, 0.02710869 },    { 0.02638350, -0.99928426, 0.02710869 },   { -0.31898103, -0.06120726, -0.94578263 }, { 0.86771498, 0.35831353, -0.34450273 },   { 0.47966104, -0.83904158, 0.25677717 },   { -0.46720444, -0.51855621, -0.71611414 }, { 0.50604455, 0.48072805, -0.71611414 },   { 0.85140908, -0.45734895, 0.25677717 },   { -0.33528693, -0.87686974, -0.34450273 }, { 0.05276701, 0.32048536, -0.94578263 } },
        { { 0.50645623, -0.70710678, -0.47962317 },  { 0.99963249, 0.00000000, 0.02710869 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.34536453, 0.93807700, 0.02710869 },   { 0.86771498, 0.35831353, -0.34450273 },   { 0.46335514, -0.22144994, 0.85805707 },   { -0.49981625, 0.71662706, 0.48644566 },   { 0.49981625, 0.71662706, -0.48644566 },   { 0.84518078, -0.22144994, 0.48644566 },   { -0.36789873, 0.35831353, 0.85805707 },   { 0.03646110, 0.93807700, -0.34450273 } },
        { { -0.94229713, -1.18515828, 0.19175585 },  { 0.02638350, -0.99928426, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.34536453, 0.93807700, 0.02710869 },   { -0.31898103, -0.06120726, -0.94578263 } },
        { { 0.06246671, 1.23882748, 0.88921241 },    { -0.34536453, 0.93807700, 0.02710869 },   { -0.73341847, -0.25927811, 0.62838859 },  { 0.47966104, -0.83904158, 0.25677717 },   { 0.86771498, 0.35831353, -0.34450273 } },
        { { 1.10324743, -0.87297589, 0.59165237 },   { 0.23360222, -0.45734895, 0.85805707 },   { -0.33528693, -0.87686974, -0.34450273 }, { 0.05276701, 0.32048536, -0.94578263 },   { 0.62165616, 0.74000615, 0.25677717 } },
        { { 1.12337297, 0.63692259, 0.05539380 },    { 0.84518078, -0.22144994, 0.48644566 },   { 0.27629163, -0.64097073, -0.71611414 },  { -0.93678789, -0.06120726, -0.34450273 }, { -0.36789873, 0.35831353, 0.85805707 } },
        { { -0.71049415, -0.64360207, 0.25982828 },  { 0.24367982, -0.83904158, 0.48644566 },   { 0.46720444, 0.51855621, 0.71611414 },    { 0.73341847, 0.25927811, -0.62838859 },   { 0.34536453, -0.93807700, -0.02710869 },  { 0.31898103, 0.06120726, 0.94578263 },    { 0.72334087, 0.64097073, -0.25677717 },   { 0.49981625, -0.71662706, -0.48644566 },  { 0.23360222, -0.45734895, 0.85805707 },   { 0.62165616, 0.74000615, 0.25677717 },    { 0.64803966, -0.25927811, -0.71611414 } },
        { { 0.44049821, 0.54456665, 1.58835519 },    { 0.23983052, 0.74000615, 0.62838859 },    { -0.73341847, -0.25927811, 0.62838859 },  { 0.47966104, -0.83904158, 0.25677717 },   { 0.70318566, 0.51855621, 0.48644566 },    { -0.64803966, 0.25927811, 0.71611414 },   { -0.03646110, -0.93807700, 0.34450273 },  { 0.93678789, 0.06120726, 0.34450273 },    { -0.27629163, 0.64097073, 0.71611414 },   { -0.49981625, -0.71662706, 0.48644566 },  { 0.85140908, -0.45734895, 0.25677717 } },
        { { -0.86409486, 0.93782736, 0.21101091 },   { -0.84518078, 0.22144994, -0.48644566 },  { -0.49981625, -0.71662706, 0.48644566 },  { 0.85140908, -0.45734895, 0.25677717 },   { 0.50604455, 0.48072805, -0.71611414 } },
        { { 0.02492027, 0.63692259, 1.12446177 },    { 0.46335514, -0.22144994, 0.85805707 },   { 0.86771498, 0.35831353, -0.34450273 },   { -0.31898103, -0.06120726, -0.94578263 }, { -0.72334087, -0.64097073, 0.25677717 } },
        { { 1.06573591, -1.17013324, 0.71306303 },   { 0.84518078, -0.22144994, 0.48644566 },   { -0.50604455, -0.48072805, 0.71611414 },  { -0.23983052, -0.74000615, -0.62838859 }, { 0.94686549, -0.32048536, -0.02710869 },  { -0.05276701, -0.32048536, 0.94578263 },  { -0.62165616, -0.74000615, -0.25677717 }, { 0.72956917, -0.48072805, -0.48644566 },  { 0.46335514, -0.22144994, 0.85805707 },   { -0.72334087, -0.64097073, 0.25677717 },  { 0.27629163, -0.64097073, -0.71611414 } },
        { { 0.47294724, 0.83904158, -1.18390222 },   { -0.24367982, 0.83904158, -0.48644566 },  { 0.70318566, 0.51855621, 0.48644566 },    { 0.47966104, -0.83904158, 0.25677717 },   { -0.46720444, -0.51855621, -0.71611414 } },
        { { 0.37406760, 1.41250466, -0.44067939 },   { 0.62165616, 0.74000615, 0.25677717 },    { 0.64803966, -0.25927811, -0.71611414 },  { -0.70318566, -0.51855621, -0.48644566 }, { -0.72956917, 0.48072805, 0.48644566 } },
        { { -1.21862986, 0.05756305, 0.42700521 },   { -0.36789873, 0.35831353, 0.85805707 },   { 0.03646110, 0.93807700, -0.34450273 },   { 0.64803966, -0.25927811, -0.71611414 },  { 0.24367982, -0.83904158, 0.48644566 } },
        { { 0.84870735, -0.45471761, 0.24385246 },   { 0.64803966, -0.25927811, -0.71611414 },  { 0.03646110, 0.93807700, -0.34450273 },   { -0.93678789, -0.06120726, -0.34450273 }, { 0.27629163, -0.64097073, -0.71611414 },  { 0.49981625, 0.71662706, -0.48644566 },   { -0.85140908, 0.45734895, -0.25677717 },  { -0.23983052, -0.74000615, -0.62838859 }, { 0.73341847, 0.25927811, -0.62838859 },   { -0.47966104, 0.83904158, -0.25677717 },  { -0.70318566, -0.51855621, -0.48644566 } },
        { { -0.04454197, -0.87072365, 0.95423373 },  { -0.72334087, -0.64097073, 0.25677717 },  { 0.27629163, -0.64097073, -0.71611414 },  { 0.49981625, 0.71662706, -0.48644566 },   { -0.49981625, 0.71662706, 0.48644566 } },
        { { 0.00663998, -1.42373384, -0.99317751 },  { 0.49981625, -0.71662706, -0.48644566 },  { -0.49981625, -0.71662706, 0.48644566 },  { -0.84518078, 0.22144994, -0.48644566 },  { 0.36789873, -0.35831353, -0.85805707 },  { -0.03646110, -0.93807700, 0.34450273 },  { -0.99963249, -0.00000000, -0.02710869 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.34536453, -0.93807700, -0.02710869 },  { -0.86771498, -0.35831353, 0.34450273 },  { -0.46335514, 0.22144994, -0.85805707 } },
        { { -1.19628810, 0.83904158, 0.44067939 },   { -0.47966104, 0.83904158, -0.25677717 },  { -0.70318566, -0.51855621, -0.48644566 }, { 0.24367982, -0.83904158, 0.48644566 },   { 0.46720444, 0.51855621, 0.71611414 } },
        { { -0.83249500, -0.25902846, -0.95423373 }, { -0.85140908, 0.45734895, -0.25677717 },  { 0.49981625, 0.71662706, -0.48644566 },   { 0.84518078, -0.22144994, 0.48644566 },   { -0.50604455, -0.48072805, 0.71611414 } },
        { { 0.99255927, 0.00688894, 0.03626202 },    { 0.46720444, 0.51855621, 0.71611414 },    { -0.50604455, -0.48072805, 0.71611414 },  { -0.85140908, 0.45734895, -0.25677717 },  { 0.33528693, 0.87686974, 0.34450273 },    { -0.05276701, -0.32048536, 0.94578263 },  { -0.99963249, -0.00000000, -0.02710869 }, { -0.02638350, 0.99928426, -0.02710869 },  { 0.31898103, 0.06120726, 0.94578263 },    { -0.86771498, -0.35831353, 0.34450273 },  { -0.47966104, 0.83904158, -0.25677717 } },
        { { 1.21498007, 0.91957979, -0.08654913 },   { 0.93678789, 0.06120726, 0.34450273 },    { 0.36789873, -0.35831353, -0.85805707 },  { -0.84518078, 0.22144994, -0.48644566 },  { -0.27629163, 0.64097073, 0.71611414 } },
        { { 0.75741590, -0.79716527, 0.67937792 },   { 0.31898103, 0.06120726, 0.94578263 },    { -0.86771498, -0.35831353, 0.34450273 },  { -0.46335514, 0.22144994, -0.85805707 },  { 0.72334087, 0.64097073, -0.25677717 } },
        { { 0.24294393, -0.45046002, 0.85123458 },   { 0.93678789, 0.06120726, 0.34450273 },    { -0.02638350, 0.99928426, -0.02710869 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.94686549, -0.32048536, -0.02710869 },  { 0.33528693, 0.87686974, 0.34450273 },    { -0.23360222, 0.45734895, -0.85805707 },  { 0.72956917, -0.48072805, -0.48644566 },  { 0.70318566, 0.51855621, 0.48644566 },    { -0.24367982, 0.83904158, -0.48644566 },  { 0.36789873, -0.35831353, -0.85805707 } },
        { { -0.92241221, 0.09514157, 1.21218733 },   { -0.05276701, -0.32048536, 0.94578263 },  { 0.33528693, 0.87686974, 0.34450273 },    { -0.23360222, 0.45734895, -0.85805707 },  { -0.62165616, -0.74000615, -0.25677717 } },
        { { 1.15769288, -0.15394230, 0.98251884 },   { 0.46720444, 0.51855621, 0.71611414 },    { -0.50604455, -0.48072805, 0.71611414 },  { -0.23983052, -0.74000615, -0.62838859 }, { 0.73341847, 0.25927811, -0.62838859 } },
        { { 1.21862986, -0.05756305, -0.42700521 },  { 0.36789873, -0.35831353, -0.85805707 },  { -0.24367982, 0.83904158, -0.48644566 },  { -0.64803966, 0.25927811, 0.71611414 },   { -0.03646110, -0.93807700, 0.34450273 } },
        { { 0.96868063, 0.18587402, -1.16464716 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.02638350, 0.99928426, -0.02710869 },  { 0.31898103, 0.06120726, 0.94578263 },    { 0.34536453, -0.93807700, -0.02710869 } },
        { { -1.19047880, 0.18587402, 0.93675258 },   { -0.99963249, -0.00000000, -0.02710869 }, { -0.03646110, -0.93807700, 0.34450273 },  { 0.93678789, 0.06120726, 0.34450273 },    { -0.02638350, 0.99928426, -0.02710869 } },
        { { 0.52971226, 1.15563309, -0.23371514 },   { 0.23983052, 0.74000615, 0.62838859 },    { 0.85140908, -0.45734895, 0.25677717 },   { -0.33528693, -0.87686974, -0.34450273 }, { -0.94686549, 0.32048536, 0.02710869 } },
        { { -0.18444389, 1.15322656, -0.98251884 },  { 0.50604455, 0.48072805, -0.71611414 },   { -0.46720444, -0.51855621, -0.71611414 }, { -0.73341847, -0.25927811, 0.62838859 },  { 0.23983052, 0.74000615, 0.62838859 } },
        { { 1.19752922, -0.00024965, -0.48644566 },  { 0.49981625, -0.71662706, -0.48644566 },  { -0.46335514, 0.22144994, -0.85805707 },  { -0.72956917, 0.48072805, 0.48644566 },   { 0.23360222, -0.45734895, 0.85805707 } },
        { { 1.42728214, 0.23564937, -0.48644566 },   { 0.72956917, -0.48072805, -0.48644566 },  { -0.23360222, 0.45734895, -0.85805707 },  { -0.49981625, 0.71662706, 0.48644566 },   { 0.46335514, -0.22144994, 0.85805707 } },
        { { -0.95509052, 0.87072365, 0.01865758 },   { -0.27629163, 0.64097073, 0.71611414 },   { 0.72334087, 0.64097073, -0.25677717 },   { 0.49981625, -0.71662706, -0.48644566 },  { -0.49981625, -0.71662706, 0.48644566 } },
        { { -0.86924472, -0.06750764, -0.95423373 }, { -0.62165616, -0.74000615, -0.25677717 }, { -0.64803966, 0.25927811, 0.71611414 },   { 0.70318566, 0.51855621, 0.48644566 },    { 0.72956917, -0.48072805, -0.48644566 } },
        { { -0.45988374, -0.05756305, 1.20660645 },  { -0.86771498, -0.35831353, 0.34450273 },  { 0.34536453, -0.93807700, -0.02710869 },  { 0.73341847, 0.25927811, -0.62838859 },   { -0.47966104, 0.83904158, -0.25677717 } },
        { { 1.23674722, 0.09514157, -0.88921241 },   { 0.94686549, -0.32048536, -0.02710869 },  { -0.23983052, -0.74000615, -0.62838859 }, { -0.85140908, 0.45734895, -0.25677717 },  { 0.33528693, 0.87686974, 0.34450273 } },
        { { 1.10710817, 0.65276363, 0.13753847 },    { 0.94686549, -0.32048536, -0.02710869 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.99963249, -0.00000000, -0.02710869 }, { -0.05276701, -0.32048536, 0.94578263 } }
    },
    ["小双三角十二面截半二十面体 "] = {
        { { 0.65948848, 0.93417236, 1.17272200 },    { 0.55585086, 0.00000000, 0.83128203 },    { 0.91290185, 0.12183332, 0.38957266 },    { 0.93477161, 0.31896378, -0.15641016 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.07077205, 0.63792755, -0.76683750 },   { -0.48507882, 0.63792755, -0.59811953 },  { -0.84212980, 0.51609423, -0.15641016 },  { -0.86399957, 0.31896378, 0.38957266 },   { -0.54233461, 0.12183332, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.09494498, -1.01168040, 0.67858544 },   { 0.25231987, -0.49528262, 0.83128203 },   { -0.03769488, -0.86873191, 0.49384610 },  { -0.20341758, -0.97770295, -0.05213672 }, { -0.18154782, -0.78057249, -0.59811953 }, { 0.01956091, -0.35263768, -0.93555547 },  { 0.32309191, 0.14264494, -0.93555547 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.77882936, 0.62506527, -0.05213672 },   { 0.75695960, 0.42793481, 0.49384610 },    { 0.55585086, 0.00000000, 0.83128203 } },
        { { -1.65610327, 0.38590092, 0.99627781 },   { -0.86399957, 0.31896378, 0.38957266 },   { -0.83234935, -0.25161597, 0.49384610 },  { -0.54233461, 0.12183332, 0.83128203 } },
        { { 0.42265769, 0.01693075, 1.58238862 },    { -0.32309191, -0.14264494, 0.93555547 },  { -0.07077205, -0.63792755, 0.76683750 },  { 0.30583985, -0.86873191, 0.38957266 },   { 0.66289084, -0.74689859, -0.05213672 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.83234935, 0.25161597, -0.49384610 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.20341758, 0.97770295, 0.05213672 },    { -0.15363340, 0.85586962, 0.49384610 },   { -0.35474213, 0.42793481, 0.83128203 } },
        { { 0.10950594, -0.13180595, -0.25726050 },  { 0.30583985, -0.86873191, 0.38957266 },   { -0.07077205, -0.63792755, 0.76683750 },  { 0.48507882, -0.63792755, 0.59811953 },   { -0.03769488, -0.86873191, 0.49384610 },  { 0.25231987, -0.49528262, 0.83128203 } },
        { { -0.18989874, -0.15957569, 0.18444888 },  { 0.55585086, 0.00000000, 0.83128203 },    { 0.75695960, 0.42793481, 0.49384610 },    { 0.78860982, -0.14264494, 0.59811953 },   { 0.53628995, 0.35263768, 0.76683750 },    { 0.91290185, 0.12183332, 0.38957266 } },
        { { -0.34600069, -0.61509264, 1.47811518 },  { -0.54233461, 0.12183332, 0.83128203 },   { -0.83234935, -0.25161597, 0.49384610 },  { -0.77882936, -0.62506527, 0.05213672 },  { -0.40221746, -0.85586962, -0.32512813 }, { 0.15363340, -0.85586962, -0.49384610 },  { 0.67640709, -0.62506527, -0.38957266 },  { 0.96642184, -0.25161597, -0.05213672 },  { 0.91290185, 0.12183332, 0.38957266 },    { 0.53628995, 0.35263768, 0.76683750 },    { -0.01956091, 0.35263768, 0.93555547 } },
        { { -0.77394864, 1.10334192, 1.43798719 },   { -0.35474213, 0.42793481, 0.83128203 },   { -0.15363340, 0.85586962, 0.49384610 },   { -0.67640709, 0.62506527, 0.38957266 } },
        { { -0.09435665, 0.26835912, -0.12094431 },  { -0.35474213, 0.42793481, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.54233461, 0.12183332, 0.83128203 },   { -0.01956091, 0.35263768, 0.93555547 },   { -0.32309191, -0.14264494, 0.93555547 } },
        { { -0.53301579, -1.01168040, 1.17272200 },  { 0.25231987, -0.49528262, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.35474213, 0.42793481, 0.83128203 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.84212980, 0.51609423, -0.15641016 },  { -0.78860982, 0.14264494, -0.59811953 },  { -0.53628995, -0.35263768, -0.76683750 }, { -0.18154782, -0.78057249, -0.59811953 }, { 0.14011714, -0.97770295, -0.15641016 },  { 0.30583985, -0.86873191, 0.38957266 } },
        { { 1.57394547, 0.37375284, 0.25667957 },    { 0.78860982, -0.14264494, 0.59811953 },   { 0.84212980, -0.51609423, 0.15641016 },   { 0.67640709, -0.62506527, -0.38957266 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.25231987, 0.49528262, -0.83128203 },  { -0.30583985, 0.86873191, -0.38957266 },  { -0.14011714, 0.97770295, 0.15641016 },   { 0.18154782, 0.78057249, 0.59811953 },    { 0.53628995, 0.35263768, 0.76683750 } },
        { { -0.16621802, -0.10866749, -0.23687606 }, { 0.67640709, -0.62506527, -0.38957266 },  { 0.84212980, -0.51609423, 0.15641016 },   { 0.86399957, -0.31896378, -0.38957266 },  { 0.66289084, -0.74689859, -0.05213672 },  { 0.96642184, -0.25161597, -0.05213672 } },
        { { 1.22680732, -0.41119166, -1.00436306 },  { 0.96642184, -0.25161597, -0.05213672 },  { 0.66289084, -0.74689859, -0.05213672 },  { 0.14011714, -0.97770295, -0.15641016 },  { -0.40221746, -0.85586962, -0.32512813 }, { -0.75695960, -0.42793481, -0.49384610 }, { -0.78860982, 0.14264494, -0.59811953 },  { -0.48507882, 0.63792755, -0.59811953 },  { 0.03769488, 0.86873191, -0.49384610 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.93477161, 0.31896378, -0.15641016 } },
        { { -0.17222900, -0.00030355, -0.25667957 }, { 0.61310665, 0.51609423, -0.59811953 },   { 0.93477161, 0.31896378, -0.15641016 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.83234935, 0.25161597, -0.49384610 },   { 0.77882936, 0.62506527, -0.05213672 } },
        { { 0.58249545, 1.36199123, -0.69896987 },   { 0.77882936, 0.62506527, -0.05213672 },   { 0.83234935, 0.25161597, -0.49384610 },   { 0.54233461, -0.12183332, -0.83128203 },  { 0.01956091, -0.35263768, -0.93555547 },  { -0.53628995, -0.35263768, -0.76683750 }, { -0.91290185, -0.12183332, -0.38957266 }, { -0.96642184, 0.25161597, 0.05213672 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.15363340, 0.85586962, 0.49384610 },   { 0.40221746, 0.85586962, 0.32512813 } },
        { { 1.23370970, -1.09672153, 1.07672155 },   { 0.48507882, -0.63792755, 0.59811953 },   { 0.84212980, -0.51609423, 0.15641016 },   { 0.78860982, -0.14264494, 0.59811953 } },
        { { -0.49395868, -1.89529089, 0.21919007 },  { -0.20341758, -0.97770295, -0.05213672 }, { -0.03769488, -0.86873191, 0.49384610 },  { -0.58002948, -0.74689859, 0.32512813 } },
        { { -1.45573177, 0.00030355, 0.75081613 },   { -0.61310665, -0.51609423, 0.59811953 },  { -0.32309191, -0.14264494, 0.93555547 },  { -0.01956091, 0.35263768, 0.93555547 },   { 0.18154782, 0.78057249, 0.59811953 },    { 0.20341758, 0.97770295, 0.05213672 },    { 0.03769488, 0.86873191, -0.49384610 },   { -0.25231987, 0.49528262, -0.83128203 },  { -0.55585086, -0.00000000, -0.83128203 }, { -0.75695960, -0.42793481, -0.49384610 }, { -0.77882936, -0.62506527, 0.05213672 } },
        { { -1.23370970, 1.09672153, -1.07672155 },  { -0.48507882, 0.63792755, -0.59811953 },  { -0.78860982, 0.14264494, -0.59811953 },  { -0.84212980, 0.51609423, -0.15641016 } },
        { { -1.22680732, 0.41119166, 1.00436306 },   { -0.96642184, 0.25161597, 0.05213672 },   { -0.93477161, -0.31896378, 0.15641016 },  { -0.58002948, -0.74689859, 0.32512813 },  { -0.03769488, -0.86873191, 0.49384610 },  { 0.48507882, -0.63792755, 0.59811953 },   { 0.78860982, -0.14264494, 0.59811953 },   { 0.75695960, 0.42793481, 0.49384610 },    { 0.40221746, 0.85586962, 0.32512813 },    { -0.14011714, 0.97770295, 0.15641016 },   { -0.66289084, 0.74689859, 0.05213672 } },
        { { -1.90860101, -0.18877046, -0.45362422 }, { -0.91290185, -0.12183332, -0.38957266 }, { -0.93477161, -0.31896378, 0.15641016 },  { -0.96642184, 0.25161597, 0.05213672 } },
        { { 0.87057058, 1.66448654, -0.59645492 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.03769488, 0.86873191, -0.49384610 },   { 0.20341758, 0.97770295, 0.05213672 } },
        { { 0.00650629, -0.10866749, -0.28930324 },  { -0.77882936, -0.62506527, 0.05213672 },  { -0.83234935, -0.25161597, 0.49384610 },  { -0.58002948, -0.74689859, 0.32512813 },  { -0.93477161, -0.31896378, 0.15641016 },  { -0.61310665, -0.51609423, 0.59811953 } },
        { { -0.71674427, -1.45026659, 0.25667957 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.93477161, -0.31896378, 0.15641016 },  { -0.91290185, -0.12183332, -0.38957266 }, { -0.55585086, -0.00000000, -0.83128203 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.84212980, -0.51609423, 0.15641016 },   { 0.48507882, -0.63792755, 0.59811953 },   { -0.07077205, -0.63792755, 0.76683750 } },
        { { -1.32577909, -0.90647428, -0.32170502 }, { -0.58002948, -0.74689859, 0.32512813 },  { -0.83234935, -0.25161597, 0.49384610 },  { -0.86399957, 0.31896378, 0.38957266 },   { -0.66289084, 0.74689859, 0.05213672 },   { -0.30583985, 0.86873191, -0.38957266 },  { 0.07077205, 0.63792755, -0.76683750 },   { 0.32309191, 0.14264494, -0.93555547 },   { 0.35474213, -0.42793481, -0.83128203 },  { 0.15363340, -0.85586962, -0.49384610 },  { -0.20341758, -0.97770295, -0.05213672 } },
        { { -0.07791021, 0.15359987, -0.25667957 },  { -0.18154782, -0.78057249, -0.59811953 }, { -0.20341758, -0.97770295, -0.05213672 }, { 0.15363340, -0.85586962, -0.49384610 },  { -0.40221746, -0.85586962, -0.32512813 }, { 0.14011714, -0.97770295, -0.15641016 } },
        { { 0.29857985, -0.07830274, -0.01631184 },  { 0.40221746, 0.85586962, 0.32512813 },    { -0.15363340, 0.85586962, 0.49384610 },   { 0.20341758, 0.97770295, 0.05213672 },    { 0.18154782, 0.78057249, 0.59811953 },    { -0.14011714, 0.97770295, 0.15641016 } },
        { { -1.46454579, -1.30047237, -0.21919007 }, { -0.77882936, -0.62506527, 0.05213672 },  { -0.75695960, -0.42793481, -0.49384610 }, { -0.40221746, -0.85586962, -0.32512813 } },
        { { -1.05522967, 1.66448654, -0.01191485 },  { -0.66289084, 0.74689859, 0.05213672 },   { -0.14011714, 0.97770295, 0.15641016 },   { -0.30583985, 0.86873191, -0.38957266 } },
        { { -0.24082457, -0.19306199, 0.01667087 },  { 0.01956091, -0.35263768, -0.93555547 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.32309191, 0.14264494, -0.93555547 } },
        { { -0.53827142, 0.67052632, -1.77336555 },  { -0.25231987, 0.49528262, -0.83128203 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.55585086, -0.00000000, -0.83128203 } },
        { { 1.46454579, 1.30047237, 0.21919007 },    { 0.77882936, 0.62506527, -0.05213672 },   { 0.40221746, 0.85586962, 0.32512813 },    { 0.75695960, 0.42793481, 0.49384610 } },
        { { 0.78335823, 0.87836879, 1.58081788 },    { 0.53628995, 0.35263768, 0.76683750 },    { 0.18154782, 0.78057249, 0.59811953 },    { -0.01956091, 0.35263768, 0.93555547 } },
        { { 0.00049531, -0.00030355, -0.30910675 },  { -0.84212980, 0.51609423, -0.15641016 },  { -0.67640709, 0.62506527, 0.38957266 },   { -0.96642184, 0.25161597, 0.05213672 },   { -0.66289084, 0.74689859, 0.05213672 },   { -0.86399957, 0.31896378, 0.38957266 } },
        { { 0.53245597, -1.89529089, -0.09235859 },  { 0.14011714, -0.97770295, -0.15641016 },  { 0.66289084, -0.74689859, -0.05213672 },  { 0.30583985, -0.86873191, 0.38957266 } },
        { { 0.57283991, -1.53127673, -1.10055125 },  { 0.15363340, -0.85586962, -0.49384610 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.67640709, -0.62506527, -0.38957266 } },
        { { 0.18989874, 0.15957569, -0.18444888 },   { -0.55585086, -0.00000000, -0.83128203 }, { -0.91290185, -0.12183332, -0.38957266 }, { -0.53628995, -0.35263768, -0.76683750 }, { -0.78860982, 0.14264494, -0.59811953 },  { -0.75695960, -0.42793481, -0.49384610 } },
        { { 0.26710596, -0.09899841, -0.12000435 },  { 0.07077205, 0.63792755, -0.76683750 },   { -0.30583985, 0.86873191, -0.38957266 },  { -0.25231987, 0.49528262, -0.83128203 },  { 0.03769488, 0.86873191, -0.49384610 },   { -0.48507882, 0.63792755, -0.59811953 } },
        { { -0.22750737, -0.87836879, -1.74953585 }, { 0.01956091, -0.35263768, -0.93555547 },  { -0.18154782, -0.78057249, -0.59811953 }, { -0.53628995, -0.35263768, -0.76683750 } },
        { { 0.84180242, -0.17524370, 1.77336555 },   { 0.55585086, 0.00000000, 0.83128203 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.25231987, -0.49528262, 0.83128203 } },
        { { 1.96212100, -0.18467883, 0.01191485 },   { 0.96642184, -0.25161597, -0.05213672 },  { 0.93477161, 0.31896378, -0.15641016 },   { 0.91290185, 0.12183332, 0.38957266 } },
        { { -0.96939870, -0.97488820, 1.41209992 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.07077205, -0.63792755, 0.76683750 },  { -0.32309191, -0.14264494, 0.93555547 } },
        { { 0.67938396, 0.60143891, -1.74953585 },   { 0.32309191, 0.14264494, -0.93555547 },   { 0.07077205, 0.63792755, -0.76683750 },   { 0.61310665, 0.51609423, -0.59811953 } },
        { { 1.65610327, -0.38590092, -0.99627781 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.83234935, 0.25161597, -0.49384610 } }
    },
    ["小二十面半十二面体"] = {
        { { 0.58778525, 1.00000000, 0.80901699 },    { 0.58778525, 0.00000000, 0.80901699 },   { 0.95105652, 0.00000000, 0.30901699 },    { 0.95105652, 0.00000000, -0.30901699 },   { 0.58778525, 0.00000000, -0.80901699 },   { -0.00000000, 0.00000000, -1.00000000 }, { -0.58778525, 0.00000000, -0.80901699 }, { -0.95105652, 0.00000000, -0.30901699 }, { -0.95105652, 0.00000000, 0.30901699 },  { -0.58778525, 0.00000000, 0.80901699 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.98647235, -0.97294471, 0.28328588 },   { 0.26286556, -0.52573111, 0.80901699 },  { -0.16245985, -0.85065081, 0.50000000 },  { -0.52573111, -0.85065081, 0.00000000 },  { -0.68819096, -0.52573111, -0.50000000 }, { -0.58778525, 0.00000000, -0.80901699 }, { -0.26286556, 0.52573111, -0.80901699 }, { 0.16245985, 0.85065081, -0.50000000 },  { 0.52573111, 0.85065081, -0.00000000 },  { 0.68819096, 0.52573111, 0.50000000 },   { 0.58778525, 0.00000000, 0.80901699 } },
        { { -1.74571099, -0.18759247, 0.88636726 },  { -0.95105652, 0.00000000, 0.30901699 },  { -0.68819096, -0.52573111, 0.50000000 },  { -0.58778525, 0.00000000, 0.80901699 } },
        { { 0.13582155, -0.44721360, 1.33474811 },   { -0.58778525, 0.00000000, 0.80901699 },  { -0.68819096, -0.52573111, 0.50000000 },  { -0.52573111, -0.85065081, 0.00000000 },  { -0.16245985, -0.85065081, -0.50000000 }, { 0.26286556, -0.52573111, -0.80901699 }, { 0.58778525, 0.00000000, -0.80901699 },  { 0.68819096, 0.52573111, -0.50000000 },  { 0.52573111, 0.85065081, -0.00000000 },  { 0.16245985, 0.85065081, 0.50000000 },   { -0.26286556, 0.52573111, 0.80901699 } },
        { { 0.23773293, -0.05599634, -0.26833327 },  { 0.42532540, -0.85065081, 0.30901699 },  { -0.16245985, -0.85065081, 0.50000000 },  { 0.26286556, -0.52573111, 0.80901699 } },
        { { -0.20686922, -0.18759247, 0.23166673 },  { 0.58778525, 0.00000000, 0.80901699 },   { 0.68819096, 0.52573111, 0.50000000 },    { 0.95105652, 0.00000000, 0.30901699 } },
        { { -0.45045803, 1.32038558, 1.38636726 },   { -0.26286556, 0.52573111, 0.80901699 },  { 0.16245985, 0.85065081, 0.50000000 },    { -0.42532540, 0.85065081, 0.30901699 } },
        { { -0.63156163, -0.97294471, 0.80901699 },  { 0.26286556, -0.52573111, 0.80901699 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.26286556, 0.52573111, 0.80901699 },   { -0.42532540, 0.85065081, 0.30901699 },   { -0.42532540, 0.85065081, -0.30901699 }, { -0.26286556, 0.52573111, -0.80901699 }, { -0.00000000, 0.00000000, -1.00000000 }, { 0.26286556, -0.52573111, -0.80901699 }, { 0.42532540, -0.85065081, -0.30901699 }, { 0.42532540, -0.85065081, 0.30901699 } },
        { { 0.70171861, -0.40343721, -1.15966780 },  { 0.42532540, -0.85065081, -0.30901699 }, { -0.16245985, -0.85065081, -0.50000000 }, { -0.68819096, -0.52573111, -0.50000000 }, { -0.95105652, 0.00000000, -0.30901699 },  { -0.85065081, 0.52573111, -0.00000000 }, { -0.42532540, 0.85065081, 0.30901699 },  { 0.16245985, 0.85065081, 0.50000000 },   { 0.68819096, 0.52573111, 0.50000000 },   { 0.95105652, 0.00000000, 0.30901699 },   { 0.85065081, -0.52573111, -0.00000000 } },
        { { 0.57425761, -0.97294471, -0.85065081 },  { 0.85065081, -0.52573111, -0.00000000 }, { 0.42532540, -0.85065081, 0.30901699 },   { -0.16245985, -0.85065081, 0.50000000 },  { -0.68819096, -0.52573111, 0.50000000 },  { -0.95105652, 0.00000000, 0.30901699 },  { -0.85065081, 0.52573111, -0.00000000 }, { -0.42532540, 0.85065081, -0.30901699 }, { 0.16245985, 0.85065081, -0.50000000 },  { 0.68819096, 0.52573111, -0.50000000 },  { 0.95105652, 0.00000000, -0.30901699 } },
        { { -0.32866363, 0.05599634, -0.14317791 },  { 0.16245985, 0.85065081, -0.50000000 },  { 0.68819096, 0.52573111, -0.50000000 },   { 0.52573111, 0.85065081, -0.00000000 } },
        { { -0.65358332, -1.64530528, 0.85682209 },  { -0.16245985, -0.85065081, 0.50000000 }, { -0.68819096, -0.52573111, 0.50000000 },  { -0.52573111, -0.85065081, 0.00000000 } },
        { { -1.38243972, -0.18759247, -1.38636726 }, { -0.58778525, 0.00000000, -0.80901699 }, { -0.68819096, -0.52573111, -0.50000000 }, { -0.95105652, 0.00000000, -0.30901699 } },
        { { -1.93330346, 0.18759247, -0.30901699 },  { -0.95105652, 0.00000000, -0.30901699 }, { -0.95105652, 0.00000000, 0.30901699 },   { -0.85065081, 0.52573111, -0.00000000 } },
        { { -1.45771281, 1.32038558, -0.00000000 },  { -0.85065081, 0.52573111, -0.00000000 }, { -0.42532540, 0.85065081, 0.30901699 },   { -0.42532540, 0.85065081, -0.30901699 } },
        { { 0.07527308, 0.26892336, -0.23166673 },   { 0.26286556, -0.52573111, -0.80901699 }, { -0.16245985, -0.85065081, -0.50000000 }, { 0.42532540, -0.85065081, -0.30901699 } },
        { { 0.15640204, -0.18759247, 0.26833327 },   { 0.95105652, 0.00000000, -0.30901699 },  { 0.68819096, 0.52573111, -0.50000000 },   { 0.58778525, 0.00000000, -0.80901699 } },
        { { -1.01685459, -1.64530528, -0.35682209 }, { -0.52573111, -0.85065081, 0.00000000 }, { -0.68819096, -0.52573111, -0.50000000 }, { -0.16245985, -0.85065081, -0.50000000 } },
        { { -0.61291788, 1.64530528, -0.88636726 },  { -0.42532540, 0.85065081, -0.30901699 }, { 0.16245985, 0.85065081, -0.50000000 },   { -0.26286556, 0.52573111, -0.80901699 } },
        { { -0.28425425, -0.18759247, -0.12515536 }, { -0.58778525, 0.00000000, 0.80901699 },  { -0.26286556, 0.52573111, 0.80901699 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.01685459, 1.64530528, 0.35682209 },    { 0.52573111, 0.85065081, -0.00000000 },  { 0.16245985, 0.85065081, 0.50000000 },    { 0.68819096, 0.52573111, 0.50000000 } },
        { { 1.03238740, -1.64530528, -0.30901699 },  { 0.42532540, -0.85065081, -0.30901699 }, { 0.85065081, -0.52573111, -0.00000000 },  { 0.42532540, -0.85065081, 0.30901699 } },
        { { 0.30353100, -0.18759247, -0.06582764 },  { -0.00000000, 0.00000000, -1.00000000 }, { -0.26286556, 0.52573111, -0.80901699 },  { -0.58778525, 0.00000000, -0.80901699 } },
        { { 0.30353100, -0.18759247, -1.93417236 },  { -0.00000000, 0.00000000, -1.00000000 }, { 0.58778525, 0.00000000, -0.80901699 },   { 0.26286556, -0.52573111, -0.80901699 } },
        { { 0.89131625, -0.18759247, 1.74318935 },   { 0.58778525, 0.00000000, 0.80901699 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.26286556, -0.52573111, 0.80901699 } },
        { { 1.93330346, -0.18759247, -0.30901699 },  { 0.95105652, 0.00000000, -0.30901699 },  { 0.95105652, 0.00000000, 0.30901699 },    { 0.85065081, -0.52573111, -0.00000000 } }
    },
    ["扭棱立方体"] = {
        { { 1.05276490, 0.23145428, 1.62606554 },    { 0.69076590, 0.00000000, 0.72307847 },    { 0.28987534, 0.62700065, 0.72307847 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.34089337, -0.40089056, 1.85034021 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.11101523, -0.68178673, 0.72307847 },  { 0.57975067, -0.68178673, 0.44615694 },   { 0.69076590, 0.00000000, 0.72307847 } },
        { { -0.05817803, 0.42571078, 1.90298707 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.28987534, 0.62700065, 0.72307847 },    { -0.44747737, 0.52623334, 0.72307847 } },
        { { -0.41082705, 0.12583915, 1.90298707 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.44747737, 0.52623334, 0.72307847 },   { -0.66543717, -0.18533998, 0.72307847 } },
        { { -0.28662367, -0.32009565, 1.90298707 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.66543717, -0.18533998, 0.72307847 },  { -0.11101523, -0.68178673, 0.72307847 } },
        { { 1.52176998, -0.32009565, 1.17801912 },   { 0.69076590, 0.00000000, 0.72307847 },    { 0.57975067, -0.68178673, 0.44615694 },   { 0.98064124, -0.18533998, 0.06318117 } },
        { { 1.61157877, 0.12583915, 1.09222366 },    { 0.69076590, 0.00000000, 0.72307847 },    { 0.98064124, -0.18533998, 0.06318117 },   { 0.82303920, 0.52623334, 0.21374036 } },
        { { 0.79051117, 1.41000486, 1.09222366 },    { 0.28987534, 0.62700065, 0.72307847 },    { 0.82303920, 0.52623334, 0.21374036 },    { 0.24328853, 0.96789402, 0.06318117 } },
        { { -0.56754040, 1.40478016, 1.18539910 },   { -0.44747737, 0.52623334, 0.72307847 },   { 0.28987534, 0.62700065, 0.72307847 },    { 0.24328853, 0.96789402, 0.06318117 },    { -0.49406418, 0.86712671, 0.06318117 } },
        { { -1.13984460, 1.14620063, 1.09222366 },   { -0.44747737, 0.52623334, 0.72307847 },   { -0.49406418, 0.86712671, 0.06318117 },   { -0.93405443, 0.28610729, 0.21374036 } },
        { { -1.59784082, -0.44503643, 0.97443711 },  { -0.66543717, -0.18533998, 0.72307847 },  { -0.93405443, 0.28610729, 0.21374036 },   { -0.92028348, -0.25632070, -0.29559774 }, { -0.65166621, -0.72776796, 0.21374036 } },
        { { -0.38320543, -1.57040607, 1.09222366 },  { -0.11101523, -0.68178673, 0.72307847 },  { -0.65166621, -0.72776796, 0.21374036 },  { 0.02532873, -0.99768061, 0.06318117 } },
        { { 1.03155846, -1.57040607, 0.52505816 },   { 0.57975067, -0.68178673, 0.44615694 },   { 0.02532873, -0.99768061, 0.06318117 },   { 0.61885036, -0.72776796, -0.29559774 } },
        { { 1.85262605, -0.55362898, -0.25931797 },  { 0.98064124, -0.18533998, 0.06318117 },   { 0.61885036, -0.72776796, -0.29559774 },  { 0.76268144, -0.08457267, -0.64122109 } },
        { { 1.75544286, 0.78592980, -0.03761828 },   { 0.82303920, 0.52623334, 0.21374036 },    { 0.98064124, -0.18533998, 0.06318117 },   { 0.76268144, -0.08457267, -0.64122109 },  { 0.60507941, 0.62700065, -0.49066189 } },
        { { 0.51547873, 1.85651335, -0.30596402 },   { 0.24328853, 0.96789402, 0.06318117 },    { 0.60507941, 0.62700065, -0.49066189 },   { -0.11101523, 0.81234063, -0.57251927 } },
        { { -0.99470002, 1.65013091, -0.30596402 },  { -0.49406418, 0.86712671, 0.06318117 },   { -0.11101523, 0.81234063, -0.57251927 },  { -0.75112366, 0.44166068, -0.49066189 } },
        { { -1.89584804, 0.46013978, 0.00239763 },   { -0.93405443, 0.28610729, 0.21374036 },   { -0.75112366, 0.44166068, -0.49066189 },  { -0.92028348, -0.25632070, -0.29559774 } },
        { { -1.38501418, -1.37393744, 0.00239763 },  { -0.65166621, -0.72776796, 0.21374036 },  { -0.92028348, -0.25632070, -0.29559774 }, { -0.41466152, -0.76635940, -0.49066189 } },
        { { 0.73891339, -1.60631478, -0.75791837 },  { 0.61885036, -0.72776796, -0.29559774 },  { 0.02532873, -0.99768061, 0.06318117 },   { -0.41466152, -0.76635940, -0.49066189 }, { 0.17886011, -0.49644675, -0.84944081 } },
        { { 1.17350849, -0.21041181, -1.54420816 },  { 0.76268144, -0.08457267, -0.64122109 },  { 0.17886011, -0.49644675, -0.84944081 },  { 0.17137299, 0.24012606, -0.95549504 } },
        { { -1.09201703, 0.84255124, -1.34100210 },  { -0.75112366, 0.44166068, -0.49066189 },  { -0.11101523, 0.81234063, -0.57251927 },  { 0.17137299, 0.24012606, -0.95549504 },   { -0.46873544, -0.13055390, -0.87363766 } },
        { { 1.35658586, 0.42571078, 1.33582157 },    { 0.69076590, 0.00000000, 0.72307847 },    { 0.82303920, 0.52623334, 0.21374036 },    { 0.28987534, 0.62700065, 0.72307847 } },
        { { -1.20310612, 0.75768762, 1.33582157 },   { -0.44747737, 0.52623334, 0.72307847 },   { -0.93405443, 0.28610729, 0.21374036 },   { -0.66543717, -0.18533998, 0.72307847 } },
        { { -1.19262028, -0.77408767, 1.33582157 },  { -0.66543717, -0.18533998, 0.72307847 },  { -0.65166621, -0.72776796, 0.21374036 },  { -0.11101523, -0.68178673, 0.72307847 } },
        { { 0.07136619, -1.55343232, 1.17801912 },   { -0.11101523, -0.68178673, 0.72307847 },  { 0.02532873, -0.99768061, 0.06318117 },   { 0.57975067, -0.68178673, 0.44615694 } },
        { { 1.38420747, -1.27053443, 0.52505816 },   { 0.57975067, -0.68178673, 0.44615694 },   { 0.61885036, -0.72776796, -0.29559774 },  { 0.98064124, -0.18533998, 0.06318117 } },
        { { 1.44003111, 1.30923755, 0.13483914 },    { 0.82303920, 0.52623334, 0.21374036 },    { 0.60507941, 0.62700065, -0.49066189 },   { 0.24328853, 0.96789402, 0.06318117 } },
        { { 0.10973517, 1.94515473, -0.10151552 },   { 0.24328853, 0.96789402, 0.06318117 },    { -0.11101523, 0.81234063, -0.57251927 },  { -0.49406418, 0.86712671, 0.06318117 } },
        { { -1.29852098, 1.45587441, -0.01572006 },  { -0.49406418, 0.86712671, 0.06318117 },   { -0.75112366, 0.44166068, -0.49066189 },  { -0.93405443, 0.28610729, 0.21374036 } },
        { { -1.03594598, -1.64760689, 0.13483914 },  { -0.65166621, -0.72776796, 0.21374036 },  { -0.41466152, -0.76635940, -0.49066189 }, { 0.02532873, -0.99768061, 0.06318117 } },
        { { 1.19486153, -1.21090053, -0.95498690 },  { 0.61885036, -0.72776796, -0.29559774 },  { 0.17886011, -0.49644675, -0.84944081 },  { 0.76268144, -0.08457267, -0.64122109 } },
        { { 1.33084529, 0.20430339, -1.41176665 },   { 0.76268144, -0.08457267, -0.64122109 },  { 0.17137299, 0.24012606, -0.95549504 },   { 0.60507941, 0.62700065, -0.49066189 } },
        { { 0.85072233, 1.24696794, -1.23584651 },   { 0.60507941, 0.62700065, -0.49066189 },   { 0.17137299, 0.24012606, -0.95549504 },   { -0.11101523, 0.81234063, -0.57251927 } },
        { { -1.54114700, 0.46188469, -1.10340500 },  { -0.75112366, 0.44166068, -0.49066189 },  { -0.46873544, -0.13055390, -0.87363766 }, { -0.92028348, -0.25632070, -0.29559774 } },
        { { -1.58610343, -0.68203148, -0.90834085 }, { -0.92028348, -0.25632070, -0.29559774 }, { -0.46873544, -0.13055390, -0.87363766 }, { -0.41466152, -0.76635940, -0.49066189 } },
        { { -0.67473791, -1.28071156, -1.30785350 }, { -0.41466152, -0.76635940, -0.49066189 }, { -0.46873544, -0.13055390, -0.87363766 }, { 0.17886011, -0.49644675, -0.84944081 } },
        { { 0.13511554, -0.63925965, -1.83822333 },  { 0.17886011, -0.49644675, -0.84944081 },  { -0.46873544, -0.13055390, -0.87363766 }, { 0.17137299, 0.24012606, -0.95549504 } }
    },
    ["大双三角十二面截半二十面体"] = {
        { { 1.20317691, 0.35682209, 1.44984607 },    { 0.79136735, 0.00000000, 0.61134092 },    { 0.41492683, 0.78330833, 0.46288636 },    { -0.14378748, 0.29919716, 0.94329540 },   { 0.57795747, -0.18491401, 0.79484085 },   { 0.69060887, 0.59839432, 0.40618176 },    { -0.10075848, 0.59839432, 0.79484085 },   { 0.27568204, -0.18491401, 0.94329540 },   { 0.83439636, 0.29919716, 0.46288636 },   { 0.11265140, 0.78330833, 0.61134092 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.77722831, -0.71653941, 0.07100066 },   { 0.78604867, -0.61791621, -0.01752268 },  { 0.89870007, 0.16539212, -0.40618176 },   { 0.83439636, 0.29919716, 0.46288636 },    { 0.76148684, -0.56680723, 0.31443180 },   { 0.87085111, -0.16539212, -0.46288636 },  { 0.87616979, 0.45252409, 0.16597724 },    { 0.76351839, -0.33078424, 0.55463632 },   { 0.82782211, -0.46458928, -0.31443180 }, { 0.90073163, 0.40141511, -0.16597724 },   { 0.79136735, 0.00000000, 0.61134092 } },
        { { 1.37663359, 1.13474632, 0.37436302 },    { 0.83439636, 0.29919716, 0.46288636 },    { 0.89870007, 0.16539212, -0.40618176 },   { 0.21669700, 0.56680723, -0.79484085 },   { -0.26910779, 0.94870045, -0.16597724 },  { 0.11265140, 0.78330833, 0.61134092 } },
        { { -0.28889489, 1.61885749, 0.98633182 },   { 0.11265140, 0.78330833, 0.61134092 },    { -0.26910779, 0.94870045, -0.16597724 },  { -0.82782211, 0.46458928, 0.31443180 },   { -0.10075848, 0.59839432, 0.79484085 },   { 0.00860580, 0.99980943, 0.01752268 },    { -0.78604867, 0.61791621, 0.01752268 },   { -0.40428948, 0.45252409, 0.79484085 },   { 0.15442484, 0.93663526, 0.31443180 },   { -0.57263879, 0.80283022, -0.16597724 },  { -0.68200307, 0.40141511, 0.61134092 } },
        { { -1.73886404, -0.18509529, 0.81461372 },  { -0.87085111, 0.16539212, 0.46288636 },   { -0.87616979, -0.45252409, -0.16597724 }, { -0.49441060, -0.61791621, 0.61134092 } },
        { { 1.60733056, 0.45879397, 0.96306827 },    { 0.79136735, 0.00000000, 0.61134092 },    { 0.90073163, 0.40141511, -0.16597724 },   { 0.41492683, 0.78330833, 0.46288636 } },
        { { 1.11622512, -0.67597347, 1.27279938 },   { 0.79136735, 0.00000000, 0.61134092 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.49441060, -0.61791621, 0.61134092 },  { -0.00860580, -0.99980943, -0.01752268 }, { 0.78604867, -0.61791621, -0.01752268 } },
        { { -1.67318271, 0.50003831, 0.52281758 },   { -0.68200307, 0.40141511, 0.61134092 },   { -0.57263879, 0.80283022, -0.16597724 },  { -0.57795747, 0.18491401, -0.79484085 },  { -0.69060887, -0.59839432, -0.40618176 }, { -0.75491259, -0.46458928, 0.46288636 } },
        { { -1.03664783, -1.45346537, 0.69986426 },  { -0.49441060, -0.61791621, 0.61134092 },  { -0.87616979, -0.45252409, -0.16597724 }, { -0.15442484, -0.93663526, -0.31443180 }, { -0.21872856, -0.80283022, 0.55463632 },  { -0.90073163, -0.40141511, 0.16597724 },  { -0.41492683, -0.78330833, -0.46288636 }, { -0.03316764, -0.94870045, 0.31443180 },  { -0.75491259, -0.46458928, 0.46288636 }, { -0.69060887, -0.59839432, -0.40618176 }, { -0.00860580, -0.99980943, -0.01752268 } },
        { { -1.03030479, -0.71653941, 1.44984607 },  { -0.49441060, -0.61791621, 0.61134092 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.68200307, 0.40141511, 0.61134092 },   { -0.75491259, -0.46458928, 0.46288636 },  { -0.02784896, -0.33078424, 0.94329540 },  { -0.40428948, 0.45252409, 0.79484085 },   { -0.89870007, -0.16539212, 0.40618176 },  { -0.21669700, -0.56680723, 0.79484085 }, { -0.14378748, 0.29919716, 0.94329540 },   { -0.87085111, 0.16539212, 0.46288636 } },
        { { 1.07088793, 1.13999639, -1.12920823 },   { 0.75491259, 0.46458928, -0.46288636 },   { 0.02784896, 0.33078424, -0.94329540 },   { 0.03316764, 0.94870045, -0.31443180 } },
        { { 1.48399241, -1.00619135, 0.71193358 },   { 0.76351839, -0.33078424, 0.55463632 },   { 0.26910779, -0.94870045, 0.16597724 },   { 0.82782211, -0.46458928, -0.31443180 } },
        { { -0.60053982, 0.86088748, -1.60475386 },  { -0.27568204, 0.18491401, -0.94329540 },  { -0.76148684, 0.56680723, -0.31443180 },  { 0.03316764, 0.94870045, -0.31443180 },   { 0.02784896, 0.33078424, -0.94329540 },   { -0.76351839, 0.33078424, -0.55463632 },  { -0.26910779, 0.94870045, -0.16597724 },  { 0.21669700, 0.56680723, -0.79484085 },   { -0.57795747, 0.18491401, -0.79484085 }, { -0.57263879, 0.80283022, -0.16597724 },  { 0.21872856, 0.80283022, -0.55463632 } },
        { { -0.56623440, -1.29345735, -1.15293695 }, { -0.15442484, -0.93663526, -0.31443180 }, { -0.87616979, -0.45252409, -0.16597724 }, { -0.76351839, 0.33078424, -0.55463632 },  { 0.02784896, 0.33078424, -0.94329540 },   { 0.40428948, -0.45252409, -0.79484085 } },
        { { 0.94018366, -0.35390089, -1.63334599 },  { 0.40428948, -0.45252409, -0.79484085 },  { 0.02784896, 0.33078424, -0.94329540 },   { 0.75491259, 0.46458928, -0.46288636 },   { 0.68200307, -0.40141511, -0.61134092 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.49441060, 0.61791621, -0.61134092 },   { 0.87085111, -0.16539212, -0.46288636 },  { 0.14378748, -0.29919716, -0.94329540 }, { 0.21669700, 0.56680723, -0.79484085 },   { 0.89870007, 0.16539212, -0.40618176 } },
        { { -1.75469803, 0.42940744, -0.64315967 },  { -0.76351839, 0.33078424, -0.55463632 },  { -0.87616979, -0.45252409, -0.16597724 }, { -0.87085111, 0.16539212, 0.46288636 },   { -0.76148684, 0.56680723, -0.31443180 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.89870007, -0.16539212, 0.40618176 },  { -0.78604867, 0.61791621, 0.01752268 },   { -0.79136735, 0.00000000, -0.61134092 }, { -0.90073163, -0.40141511, 0.16597724 },  { -0.82782211, 0.46458928, 0.31443180 } },
        { { -0.63665267, 0.49977112, 1.63334599 },   { -0.10075848, 0.59839432, 0.79484085 },   { -0.82782211, 0.46458928, 0.31443180 },   { -0.90073163, -0.40141511, 0.16597724 },  { -0.21872856, -0.80283022, 0.55463632 },  { 0.27568204, -0.18491401, 0.94329540 } },
        { { 0.60053982, -0.86088748, 1.60475386 },   { 0.27568204, -0.18491401, 0.94329540 },   { -0.21872856, -0.80283022, 0.55463632 },  { 0.57263879, -0.80283022, 0.16597724 },   { 0.57795747, -0.18491401, 0.79484085 },   { -0.21669700, -0.56680723, 0.79484085 },  { 0.26910779, -0.94870045, 0.16597724 },   { 0.76351839, -0.33078424, 0.55463632 },   { -0.02784896, -0.33078424, 0.94329540 }, { -0.03316764, -0.94870045, 0.31443180 },  { 0.76148684, -0.56680723, 0.31443180 } },
        { { -0.98976703, -0.17190808, -1.63334599 }, { -0.57795747, 0.18491401, -0.79484085 },  { 0.14378748, -0.29919716, -0.94329540 },  { -0.41492683, -0.78330833, -0.46288636 }, { -0.79136735, 0.00000000, -0.61134092 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.11265140, -0.78330833, -0.61134092 }, { -0.83439636, -0.29919716, -0.46288636 }, { -0.27568204, 0.18491401, -0.94329540 }, { 0.10075848, -0.59839432, -0.79484085 },  { -0.69060887, -0.59839432, -0.40618176 } },
        { { -0.01338054, -1.61885749, -0.83787726 }, { -0.41492683, -0.78330833, -0.46288636 }, { 0.14378748, -0.29919716, -0.94329540 },  { 0.87085111, -0.16539212, -0.46288636 },  { 0.76148684, -0.56680723, 0.31443180 },   { -0.03316764, -0.94870045, 0.31443180 } },
        { { 0.00752008, 0.80934618, 1.63334599 },    { -0.40428948, 0.45252409, 0.79484085 },   { -0.02784896, -0.33078424, 0.94329540 },  { 0.76351839, -0.33078424, 0.55463632 },   { 0.87616979, 0.45252409, 0.16597724 },    { 0.15442484, 0.93663526, 0.31443180 } },
        { { 0.13247879, 0.74205094, -1.77575722 },   { 0.21669700, 0.56680723, -0.79484085 },   { 0.14378748, -0.29919716, -0.94329540 },  { -0.57795747, 0.18491401, -0.79484085 } },
        { { 0.80583577, -1.28807325, -1.16983175 },  { 0.40428948, -0.45252409, -0.79484085 },  { 0.78604867, -0.61791621, -0.01752268 },  { -0.00860580, -0.99980943, -0.01752268 }, { 0.10075848, -0.59839432, -0.79484085 },  { 0.82782211, -0.46458928, -0.31443180 },  { 0.26910779, -0.94870045, 0.16597724 },   { -0.11265140, -0.78330833, -0.61134092 }, { 0.68200307, -0.40141511, -0.61134092 }, { 0.57263879, -0.80283022, 0.16597724 },   { -0.15442484, -0.93663526, -0.31443180 } },
        { { 0.57540487, 1.78424961, -0.40295515 },   { 0.03316764, 0.94870045, -0.31443180 },   { 0.41492683, 0.78330833, 0.46288636 },    { 0.90073163, 0.40141511, -0.16597724 },   { 0.21872856, 0.80283022, -0.55463632 },   { 0.15442484, 0.93663526, 0.31443180 },    { 0.87616979, 0.45252409, 0.16597724 },    { 0.49441060, 0.61791621, -0.61134092 },   { 0.00860580, 0.99980943, 0.01752268 },   { 0.69060887, 0.59839432, 0.40618176 },    { 0.75491259, 0.46458928, -0.46288636 } },
        { { -0.05956927, 0.12395345, 1.92421178 },   { -0.14378748, 0.29919716, 0.94329540 },   { -0.21669700, -0.56680723, 0.79484085 },  { 0.57795747, -0.18491401, 0.79484085 } },
        { { 0.75462274, 0.90145342, -1.39314147 },   { 0.21872856, 0.80283022, -0.55463632 },   { 0.90073163, 0.40141511, -0.16597724 },   { 0.82782211, -0.46458928, -0.31443180 },  { 0.10075848, -0.59839432, -0.79484085 },  { -0.27568204, 0.18491401, -0.94329540 } },
        { { -1.48626599, 0.74205094, -0.98075367 },  { -0.76148684, 0.56680723, -0.31443180 },  { -0.27568204, 0.18491401, -0.94329540 },  { -0.83439636, -0.29919716, -0.46288636 } },
        { { 0.24036292, 1.85046024, 0.48941445 },    { 0.00860580, 0.99980943, 0.01752268 },    { -0.10075848, 0.59839432, 0.79484085 },   { 0.69060887, 0.59839432, 0.40618176 } },
        { { -1.21328684, 0.80301150, 1.26673261 },   { -0.40428948, 0.45252409, 0.79484085 },   { -0.78604867, 0.61791621, 0.01752268 },   { -0.89870007, -0.16539212, 0.40618176 } },
        { { -1.11090645, 1.29388968, -0.64393578 },  { -0.78604867, 0.61791621, 0.01752268 },   { 0.00860580, 0.99980943, 0.01752268 },    { 0.49441060, 0.61791621, -0.61134092 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.79136735, 0.00000000, -0.61134092 } },
        { { 0.90248922, -0.86020909, -1.47209288 },  { 0.68200307, -0.40141511, -0.61134092 },  { -0.11265140, -0.78330833, -0.61134092 }, { 0.00000000, 0.00000000, -1.00000000 } },
        { { -0.10783475, 1.24210231, 1.47209288 },   { 0.11265140, 0.78330833, 0.61134092 },    { -0.68200307, 0.40141511, 0.61134092 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.00046119, -0.36015772, 1.60961727 },   { 0.27568204, -0.18491401, 0.94329540 },   { 0.76148684, -0.56680723, 0.31443180 },   { 0.83439636, 0.29919716, 0.46288636 } },
        { { 0.07717246, 1.92116035, 0.15713455 },    { 0.15442484, 0.93663526, 0.31443180 },    { 0.21872856, 0.80283022, -0.55463632 },   { -0.57263879, 0.80283022, -0.16597724 } },
        { { -0.92236599, -1.44904513, -0.87807353 }, { -0.69060887, -0.59839432, -0.40618176 }, { 0.10075848, -0.59839432, -0.79484085 },  { -0.00860580, -0.99980943, -0.01752268 } },
        { { -0.54533378, 1.13474632, 1.31828631 },   { -0.14378748, 0.29919716, 0.94329540 },   { 0.41492683, 0.78330833, 0.46288636 },    { 0.03316764, 0.94870045, -0.31443180 },   { -0.76148684, 0.56680723, -0.31443180 },  { -0.87085111, 0.16539212, 0.46288636 } },
        { { 0.64989117, -1.78735531, 0.32327450 },   { 0.57263879, -0.80283022, 0.16597724 },   { -0.21872856, -0.80283022, 0.55463632 },  { -0.15442484, -0.93663526, -0.31443180 } },
        { { 1.68178851, 0.49977112, 0.49470511 },    { 0.69060887, 0.59839432, 0.40618176 },    { 0.57795747, -0.18491401, 0.79484085 },   { 0.57263879, -0.80283022, 0.16597724 },   { 0.68200307, -0.40141511, -0.61134092 },  { 0.75491259, 0.46458928, -0.46288636 } },
        { { -1.44093731, -1.00094128, 0.49470511 },  { -0.89870007, -0.16539212, 0.40618176 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.11265140, -0.78330833, -0.61134092 }, { 0.26910779, -0.94870045, 0.16597724 },   { -0.21669700, -0.56680723, 0.79484085 } },
        { { -1.60733056, -0.45879397, -0.96306827 }, { -0.79136735, 0.00000000, -0.61134092 },  { -0.41492683, -0.78330833, -0.46288636 }, { -0.90073163, -0.40141511, 0.16597724 } },
        { { 1.21328684, -0.80301150, -1.26673261 },  { 0.40428948, -0.45252409, -0.79484085 },  { 0.89870007, 0.16539212, -0.40618176 },   { 0.78604867, -0.61791621, -0.01752268 } },
        { { -1.48399241, 1.00619135, -0.71193358 },  { -0.76351839, 0.33078424, -0.55463632 },  { -0.82782211, 0.46458928, 0.31443180 },   { -0.26910779, 0.94870045, -0.16597724 } },
        { { -0.34914298, -1.62410756, 0.98075367 },  { -0.03316764, -0.94870045, 0.31443180 },  { -0.02784896, -0.33078424, 0.94329540 },  { -0.75491259, -0.46458928, 0.46288636 } },
        { { 1.36242353, 0.96840362, -0.96306827 },   { 0.49441060, 0.61791621, -0.61134092 },   { 0.87616979, 0.45252409, 0.16597724 },    { 0.87085111, -0.16539212, -0.46288636 } }
    },
    ["反扭棱大星形十二面体"] = {
        { { 1.52654249, 0.70841621, 0.24411286 },    { 0.97943181, 0.00000000, -0.20177544 },   { -0.24758106, 0.94762350, -0.20177544 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.54711068, -0.70841621, 1.44588830 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.24758106, -0.94762350, -0.20177544 }, { 0.97943181, 0.00000000, -0.20177544 } },
        { { -0.20603146, -0.78859125, 0.42062544 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.24758106, 0.94762350, -0.20177544 },  { 0.83247706, 0.11975546, 0.54096263 },    { -0.66751263, 0.51165059, 0.54096263 },   { 0.67946356, 0.70541899, -0.20177544 } },
        { { -0.13067625, 0.88549836, 1.44588830 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.67946356, 0.70541899, -0.20177544 },   { -0.85426459, 0.47908108, -0.20177544 } },
        { { -0.82370827, -0.35026890, 1.44588830 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.85426459, 0.47908108, -0.20177544 },  { -0.24758106, -0.94762350, -0.20177544 } },
        { { 1.24994490, -0.35026890, -1.09851083 },  { 0.97943181, 0.00000000, -0.20177544 },   { -0.24758106, -0.94762350, -0.20177544 }, { -0.36999489, 0.47908108, -0.79598059 } },
        { { 0.57643331, -0.00000000, 0.71342520 },   { 0.97943181, 0.00000000, -0.20177544 },   { -0.36999489, 0.47908108, -0.79598059 },  { 0.46399668, -0.77516948, -0.42874161 },  { 0.46399668, 0.77516948, -0.42874161 },   { -0.36999489, -0.47908108, -0.79598059 } },
        { { -1.20805008, 1.12081025, -0.41973322 },  { -0.24758106, 0.94762350, -0.20177544 },  { -0.36999489, -0.47908108, -0.79598059 }, { -0.66720976, -0.23687657, 0.70620155 } },
        { { -0.30911646, 1.56848331, 0.57972727 },   { -0.24758106, 0.94762350, -0.20177544 },  { -0.66720976, -0.23687657, 0.70620155 },  { 0.83247706, 0.11975546, 0.54096263 } },
        { { 1.03682351, 1.21683602, 0.57972727 },    { 0.67946356, 0.70541899, -0.20177544 },   { -0.66751263, 0.51165059, 0.54096263 },   { 0.46607694, -0.53296497, 0.70620155 } },
        { { 1.60190161, 0.38666762, -0.41973322 },   { 0.67946356, 0.70541899, -0.20177544 },   { 0.46607694, -0.53296497, 0.70620155 },   { 0.08837251, -0.59883654, -0.79598059 } },
        { { -1.64530784, -0.09253503, -0.41973322 }, { -0.85426459, 0.47908108, -0.20177544 },  { 0.08837251, -0.59883654, -0.79598059 },  { -0.29225871, -0.64487535, 0.70620155 } },
        { { 0.66935044, -0.55771290, -0.28666565 },  { -0.24758106, -0.94762350, -0.20177544 }, { -0.85426459, 0.47908108, -0.20177544 },  { -0.29225871, -0.64487535, 0.70620155 },  { -0.59491979, -0.25298022, -0.76293607 }, { -0.66720976, 0.23687657, 0.70620155 } },
        { { -0.56829105, 1.45213584, -0.67832396 },  { -0.36999489, 0.47908108, -0.79598059 },  { -0.66720976, 0.23687657, 0.70620155 },   { 0.77195084, 0.58566353, 0.24716418 } },
        { { 0.27736651, 0.69555917, -1.52677499 },   { -0.36999489, 0.47908108, -0.79598059 },  { 0.77195084, 0.58566353, 0.24716418 },    { 0.46399668, -0.77516948, -0.42874161 } },
        { { 0.27736651, -0.69555917, -1.52677499 },  { -0.36999489, -0.47908108, -0.79598059 }, { 0.46399668, 0.77516948, -0.42874161 },   { 0.77195084, -0.58566353, 0.24716418 } },
        { { -0.59871008, 0.64918027, 0.24771375 },   { -0.66720976, -0.23687657, 0.70620155 },  { 0.77195084, -0.58566353, 0.24716418 },   { -0.72542174, -0.67284948, -0.14504091 }, { 0.25821739, -0.18299269, 0.94859762 },   { 0.16402842, -0.88841168, -0.42874161 } },
        { { 1.69960108, 0.01272016, 0.05450668 },    { 0.83247706, 0.11975546, 0.54096263 },    { 0.16402842, -0.88841168, -0.42874161 },  { 0.16341587, 0.62547886, -0.76293607 } },
        { { -1.47617732, 0.84244058, 0.05450668 },   { -0.66751263, 0.51165059, 0.54096263 },   { 0.16341587, 0.62547886, -0.76293607 },   { -0.57762561, -0.69464328, -0.42874161 } },
        { { 0.92385868, -1.36921962, 0.40435054 },   { 0.46607694, -0.53296497, 0.70620155 },   { -0.57762561, -0.69464328, -0.42874161 }, { 0.72390724, 0.10897975, -0.68123544 } },
        { { -0.65888941, 0.04624230, -0.63637825 },  { 0.08837251, -0.59883654, -0.79598059 },  { 0.46607694, -0.53296497, 0.70620155 },   { 0.72390724, 0.10897975, -0.68123544 },   { -0.07097538, -0.99558019, 0.06150263 },  { 0.95734142, 0.14969062, 0.24716418 } },
        { { -0.11248978, -0.38023681, 1.65364525 },  { -0.29225871, -0.64487535, 0.70620155 },  { 0.95734142, 0.14969062, 0.24716418 },    { -0.42461211, 0.84918242, 0.31399646 } },
        { { -1.27291584, -0.68126200, 0.89852321 },  { -0.29225871, -0.64487535, 0.70620155 },  { -0.42461211, 0.84918242, 0.31399646 },   { -0.59491979, -0.25298022, -0.76293607 } },
        { { -1.37373022, -0.44418232, 0.89852321 },  { -0.66720976, 0.23687657, 0.70620155 },   { -0.59491979, -0.25298022, -0.76293607 }, { 0.31704193, -0.89492493, 0.31399646 } },
        { { 0.14642124, 0.74336617, -0.51693175 },   { 0.77195084, 0.58566353, 0.24716418 },    { 0.31704193, -0.89492493, 0.31399646 },   { 0.02629772, 0.53177965, 0.84647436 },    { 0.95164064, -0.29608839, -0.08192526 },  { -0.25485145, -0.38327435, 0.88777898 } },
        { { -0.03578559, -1.64118893, -0.44384106 }, { 0.46399668, -0.77516948, -0.42874161 },  { -0.25485145, -0.38327435, 0.88777898 },  { -0.87768642, 0.00000000, -0.47923538 } },
        { { -0.03578559, 1.64118893, -0.44384106 },  { 0.46399668, 0.77516948, -0.42874161 },   { -0.87768642, 0.00000000, -0.47923538 },  { -0.25485145, 0.38327435, 0.88777898 } },
        { { 0.61621501, -1.23996691, 0.98718677 },   { 0.77195084, -0.58566353, 0.24716418 },   { -0.25485145, 0.38327435, 0.88777898 },   { -0.72542174, -0.67284948, -0.14504091 } },
        { { -0.26640388, -1.67951516, 0.00586548 },  { 0.16402842, -0.88841168, -0.42874161 },  { 0.25821739, -0.18299269, 0.94859762 },   { -0.99801999, 0.01317301, 0.06150263 } },
        { { 0.04790399, -0.85234592, 0.33535432 },   { -0.57762561, -0.69464328, -0.42874161 }, { 0.16341587, 0.62547886, -0.76293607 },   { -0.99801999, 0.01317301, 0.06150263 },   { 0.14018122, -0.31621745, -0.93827275 },  { -0.54003117, 0.82905336, -0.14504091 } },
        { { 1.22368951, 0.97499920, -0.66613599 },   { 0.72390724, 0.10897975, -0.68123544 },   { -0.54003117, 0.82905336, -0.14504091 },  { 0.48466512, 0.22041072, 0.84647436 } },
        { { 1.57434219, -0.38904463, -0.51172995 },  { 0.72390724, 0.10897975, -0.68123544 },   { 0.48466512, 0.22041072, 0.84647436 },    { -0.07097538, -0.99558019, 0.06150263 } },
        { { 1.63710644, -0.37809856, -0.26210794 },  { 0.95734142, 0.14969062, 0.24716418 },    { -0.07097538, -0.99558019, 0.06150263 },  { 0.02293178, 0.13988452, -0.98990225 } },
        { { -0.49311178, -0.03687442, 0.77248426 },  { -0.42461211, 0.84918242, 0.31399646 },   { 0.02293178, 0.13988452, -0.98990225 },   { 0.53109652, 0.78182923, 0.32661834 },    { -0.73867519, 0.45243877, -0.49965801 },  { 0.80769385, 0.34345902, -0.47923538 } },
        { { 1.17752163, -0.90964182, 0.82326858 },   { 0.31704193, -0.89492493, 0.31399646 },   { 0.80769385, 0.34345902, -0.47923538 },   { 0.02629772, 0.53177965, 0.84647436 } },
        { { 0.34721191, -0.16679626, 1.65632107 },   { -0.25485145, -0.38327435, 0.88777898 },  { 0.95164064, -0.29608839, -0.08192526 },  { 0.10856982, 0.96893788, 0.22219807 } },
        { { 0.49241047, -0.26180449, 0.72817664 },   { -0.25485145, 0.38327435, 0.88777898 },   { -0.87768642, 0.00000000, -0.47923538 },  { 0.10856982, 0.96893788, 0.22219807 },    { -0.86439133, -0.21556219, 0.45426927 },  { -0.27636336, 0.73206130, -0.62266327 } },
        { { -0.90519068, -0.93748803, -1.09248461 }, { -0.72542174, -0.67284948, -0.14504091 }, { -0.27636336, 0.73206130, -0.62266327 },  { 0.76131450, -0.41320951, -0.49965801 } },
        { { 1.17737024, 0.09963685, 1.22296705 },    { 0.25821739, -0.18299269, 0.94859762 },   { 0.76131450, -0.41320951, -0.49965801 },  { 0.20998661, 0.97426581, -0.08192526 } },
        { { -1.48233573, 0.51495890, -0.65519060 },  { -0.99801999, 0.01317301, 0.06150263 },   { 0.20998661, 0.97426581, -0.08192526 },   { 0.14018122, -0.31621745, -0.93827275 } },
        { { -1.35919469, 0.73432746, -0.71072468 },  { -0.54003117, 0.82905336, -0.14504091 },  { 0.14018122, -0.31621745, -0.93827275 },  { -0.69591635, -0.63954741, 0.32661834 } },
        { { 0.88766362, 0.22041072, -0.06872628 },   { 0.48466512, 0.22041072, 0.84647436 },    { -0.69591635, -0.63954741, 0.32661834 },  { -0.20341299, 0.81439874, 0.54348676 },   { 0.18028131, -0.67817742, 0.71244230 },   { -0.93305247, 0.28291538, 0.22219807 } },
        { { -0.26041585, 1.04043078, -1.31964539 },  { 0.02293178, 0.13988452, -0.98990225 },   { -0.93305247, 0.28291538, 0.22219807 },   { 0.53109652, 0.78182923, 0.32661834 } },
        { { -0.84082629, 0.63881495, 1.33293031 },   { 0.02629772, 0.53177965, 0.84647436 },    { -0.73867519, 0.45243877, -0.49965801 },  { -0.44754388, -0.84104105, 0.30389870 } },
        { { 1.11830988, -1.11394739, -0.63267750 },  { 0.95164064, -0.29608839, -0.08192526 },  { -0.44754388, -0.84104105, 0.30389870 },  { -0.28114917, 0.04310817, -0.95869538 } },
        { { -0.66663978, 1.56436642, 0.01121246 },   { 0.10856982, 0.96893788, 0.22219807 },    { -0.28114917, 0.04310817, -0.95869538 },  { -0.86439133, -0.21556219, 0.45426927 } },
        { { -0.77013809, 1.50067660, -0.21594832 },  { -0.27636336, 0.73206130, -0.62266327 },  { -0.86439133, -0.21556219, 0.45426927 },  { 0.48024956, 0.51165059, 0.71244230 } },
        { { -0.70694489, 0.58435521, 0.00296495 },   { 0.20998661, 0.97426581, -0.08192526 },   { 0.76131450, -0.41320951, -0.49965801 },  { 0.48024956, 0.51165059, 0.71244230 },    { 0.38369430, 0.40267084, -0.83104445 },   { 0.82098894, -0.34585632, 0.45426927 } },
        { { -0.75448139, -0.76738586, 1.31668272 },  { -0.69591635, -0.63954741, 0.32661834 },  { 0.82098894, -0.34585632, 0.45426927 },   { -0.20341299, 0.81439874, 0.54348676 } },
        { { 1.49156555, 0.60864248, 0.54457612 },    { 0.53109652, 0.78182923, 0.32661834 },    { 0.18028131, -0.67817742, 0.71244230 },   { 0.57340788, -0.33531765, -0.74750617 } },
        { { -0.07511771, 0.83169942, -0.37932082 },  { -0.28114917, 0.04310817, -0.95869538 },  { -0.44754388, -0.84104105, 0.30389870 },  { 0.57340788, -0.33531765, -0.74750617 },  { -0.91213206, -0.26944608, -0.30889143 }, { 0.47057029, -0.88175192, 0.03281989 } },
        { { 1.47789415, 0.53599862, 0.64831394 },    { 0.48024956, 0.51165059, 0.71244230 },    { 0.47057029, -0.88175192, 0.03281989 },   { 0.38369430, 0.40267084, -0.83104445 } },
        { { -0.75052367, 1.52281495, 0.09759846 },   { -0.20341299, 0.81439874, 0.54348676 },   { 0.38369430, 0.40267084, -0.83104445 },   { -0.91213206, -0.26944608, -0.30889143 } },
        { { 1.24994490, 0.35026890, -1.09851083 },   { 0.97943181, 0.00000000, -0.20177544 },   { -0.36999489, -0.47908108, -0.79598059 }, { -0.24758106, 0.94762350, -0.20177544 } },
        { { 0.61485207, 1.14324428, -1.09851083 },   { 0.67946356, 0.70541899, -0.20177544 },   { 0.08837251, -0.59883654, -0.79598059 },  { -0.85426459, 0.47908108, -0.20177544 } },
        { { -1.20805008, -1.12081025, -0.41973322 }, { -0.24758106, -0.94762350, -0.20177544 }, { -0.66720976, 0.23687657, 0.70620155 },   { -0.36999489, 0.47908108, -0.79598059 } },
        { { -0.56829105, -1.45213584, -0.67832396 }, { -0.36999489, -0.47908108, -0.79598059 }, { 0.77195084, -0.58566353, 0.24716418 },   { -0.66720976, -0.23687657, 0.70620155 } },
        { { -0.42103770, -0.98858412, 1.31803084 },  { -0.66720976, -0.23687657, 0.70620155 },  { 0.16402842, -0.88841168, -0.42874161 },  { 0.83247706, 0.11975546, 0.54096263 } },
        { { 1.07796478, 1.05936664, 0.77942982 },    { 0.83247706, 0.11975546, 0.54096263 },    { 0.16341587, 0.62547886, -0.76293607 },   { -0.66751263, 0.51165059, 0.54096263 } },
        { { -1.24991656, -0.02357887, 1.15279192 },  { -0.66751263, 0.51165059, 0.54096263 },   { -0.57762561, -0.69464328, -0.42874161 }, { 0.46607694, -0.53296497, 0.70620155 } },
        { { 0.65163407, -1.41669554, -0.67832396 },  { 0.08837251, -0.59883654, -0.79598059 },  { 0.95734142, 0.14969062, 0.24716418 },    { -0.29225871, -0.64487535, 0.70620155 } },
        { { -0.35189685, 0.18276375, 1.65364525 },   { -0.66720976, 0.23687657, 0.70620155 },   { 0.31704193, -0.89492493, 0.31399646 },   { 0.77195084, 0.58566353, 0.24716418 } },
        { { 1.50539018, 0.15746937, 0.77510025 },    { 0.77195084, 0.58566353, 0.24716418 },    { -0.25485145, -0.38327435, 0.88777898 },  { 0.46399668, -0.77516948, -0.42874161 } },
        { { 0.50160470, -0.77516948, -1.42803418 },  { 0.46399668, -0.77516948, -0.42874161 },  { -0.87768642, 0.00000000, -0.47923538 },  { 0.46399668, 0.77516948, -0.42874161 } },
        { { 1.19743602, 1.20336363, 0.09919446 },    { 0.46399668, 0.77516948, -0.42874161 },   { -0.25485145, 0.38327435, 0.88777898 },   { 0.77195084, -0.58566353, 0.24716418 } },
        { { -0.33727478, -1.07512497, -1.27362814 }, { 0.16402842, -0.88841168, -0.42874161 },  { -0.99801999, 0.01317301, 0.06150263 },   { 0.16341587, 0.62547886, -0.76293607 } },
        { { -0.87198150, -0.51269201, -1.36695712 }, { -0.57762561, -0.69464328, -0.42874161 }, { -0.54003117, 0.82905336, -0.14504091 },  { 0.72390724, 0.10897975, -0.68123544 } },
        { { 1.37273774, 1.00099318, -0.07335078 },   { 0.95734142, 0.14969062, 0.24716418 },    { 0.02293178, 0.13988452, -0.98990225 },   { -0.42461211, 0.84918242, 0.31399646 } },
        { { -0.58297617, 1.55164626, -0.37988060 },  { -0.42461211, 0.84918242, 0.31399646 },   { 0.80769385, 0.34345902, -0.47923538 },   { -0.59491979, -0.25298022, -0.76293607 } },
        { { -0.19884452, -0.85436113, -1.45681314 }, { -0.59491979, -0.25298022, -0.76293607 }, { 0.80769385, 0.34345902, -0.47923538 },   { 0.31704193, -0.89492493, 0.31399646 } },
        { { -1.02034066, 0.05455095, 1.35930340 },   { -0.25485145, -0.38327435, 0.88777898 },  { 0.10856982, 0.96893788, 0.22219807 },    { -0.87768642, 0.00000000, -0.47923538 } },
        { { -1.19427697, 0.71406434, 0.97754346 },   { -0.25485145, 0.38327435, 0.88777898 },   { -0.27636336, 0.73206130, -0.62266327 },  { -0.72542174, -0.67284948, -0.14504091 } },
        { { -0.50555341, -1.62155621, 0.08214506 },  { -0.72542174, -0.67284948, -0.14504091 }, { 0.76131450, -0.41320951, -0.49965801 },  { 0.25821739, -0.18299269, 0.94859762 } },
        { { -0.13785788, 0.41838822, 1.64247469 },   { 0.25821739, -0.18299269, 0.94859762 },   { 0.20998661, 0.97426581, -0.08192526 },   { -0.99801999, 0.01317301, 0.06150263 } },
        { { -1.10166839, 1.13549533, 0.62350119 },   { -0.54003117, 0.82905336, -0.14504091 },  { -0.69591635, -0.63954741, 0.32661834 },  { 0.48466512, 0.22041072, 0.84647436 } },
        { { 0.09640441, -0.14758436, 1.69136089 },   { 0.48466512, 0.22041072, 0.84647436 },    { -0.93305247, 0.28291538, 0.22219807 },   { -0.07097538, -0.99558019, 0.06150263 } },
        { { -0.80441472, -1.42377435, -0.46643344 }, { -0.07097538, -0.99558019, 0.06150263 },  { -0.93305247, 0.28291538, 0.22219807 },   { 0.02293178, 0.13988452, -0.98990225 } },
        { { -0.66741939, 1.44497243, -0.59865069 },  { -0.73867519, 0.45243877, -0.49965801 },  { 0.02629772, 0.53177965, 0.84647436 },    { 0.80769385, 0.34345902, -0.47923538 } },
        { { 0.42280545, 0.07923746, 1.64521536 },    { 0.02629772, 0.53177965, 0.84647436 },    { -0.44754388, -0.84104105, 0.30389870 },  { 0.95164064, -0.29608839, -0.08192526 } },
        { { 1.53404458, 0.23914106, -0.69375455 },   { 0.95164064, -0.29608839, -0.08192526 },  { -0.28114917, 0.04310817, -0.95869538 },  { 0.10856982, 0.96893788, 0.22219807 } },
        { { 0.44519307, 1.35292112, -0.92907706 },   { -0.27636336, 0.73206130, -0.62266327 },  { 0.48024956, 0.51165059, 0.71244230 },    { 0.76131450, -0.41320951, -0.49965801 } },
        { { 1.08550989, 1.20765165, -0.50499739 },   { 0.20998661, 0.97426581, -0.08192526 },   { 0.82098894, -0.34585632, 0.45426927 },   { 0.14018122, -0.31621745, -0.93827275 } },
        { { 0.33847738, -1.28927221, -1.05592937 },  { 0.14018122, -0.31621745, -0.93827275 },  { 0.82098894, -0.34585632, 0.45426927 },   { -0.69591635, -0.63954741, 0.32661834 } },
        { { 0.01456369, -0.38919085, 1.65532323 },   { 0.18028131, -0.67817742, 0.71244230 },   { 0.53109652, 0.78182923, 0.32661834 },    { -0.93305247, 0.28291538, 0.22219807 } },
        { { 0.80457997, 1.45385879, -0.36155539 },   { 0.53109652, 0.78182923, 0.32661834 },    { 0.57340788, -0.33531765, -0.74750617 },  { -0.73867519, 0.45243877, -0.49965801 } },
        { { -1.19679530, -0.08874306, -1.20481629 }, { -0.73867519, 0.45243877, -0.49965801 },  { 0.57340788, -0.33531765, -0.74750617 },  { -0.44754388, -0.84104105, 0.30389870 } },
        { { -0.78573758, -0.74498602, -1.31125470 }, { -0.28114917, 0.04310817, -0.95869538 },  { 0.47057029, -0.88175192, 0.03281989 },   { -0.86439133, -0.21556219, 0.45426927 } },
        { { -0.79977984, -0.65338749, 1.35100466 },  { -0.86439133, -0.21556219, 0.45426927 },  { 0.47057029, -0.88175192, 0.03281989 },   { 0.48024956, 0.51165059, 0.71244230 } },
        { { 1.13221528, 1.05396494, -0.70641565 },   { 0.38369430, 0.40267084, -0.83104445 },   { -0.20341299, 0.81439874, 0.54348676 },   { 0.82098894, -0.34585632, 0.45426927 } },
        { { -0.90258940, 0.71480372, 1.25146499 },   { -0.20341299, 0.81439874, 0.54348676 },   { -0.91213206, -0.26944608, -0.30889143 }, { 0.18028131, -0.67817742, 0.71244230 } },
        { { 0.06183395, -1.63726751, 0.45531117 },   { 0.18028131, -0.67817742, 0.71244230 },   { -0.91213206, -0.26944608, -0.30889143 }, { 0.57340788, -0.33531765, -0.74750617 } },
        { { -0.95539213, -0.82902356, -1.13653967 }, { -0.91213206, -0.26944608, -0.30889143 }, { 0.38369430, 0.40267084, -0.83104445 },   { 0.47057029, -0.88175192, 0.03281989 } }
    },
    ["小立方立方八面体 "] = {
        { { 0.80437286, 0.92387953, 1.10192758 },    { 0.66759922, 0.00000000, 0.74452084 },    { 0.97276335, 0.19342714, 0.12773958 },    { 0.73673139, 0.46697442, -0.48904168 },   { 0.09776764, 0.66040155, -0.74452084 },   { -0.56983158, 0.66040155, -0.48904168 },  { -0.87499571, 0.46697442, 0.12773958 },   { -0.63896374, 0.19342714, 0.74452084 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.50378041, -0.66040155, 0.13163493 },   { 0.56983158, -0.66040155, 0.48904168 },   { 0.33379961, -0.93394883, -0.12773958 },  { 0.09776764, -0.66040155, -0.74452084 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.09776764, 0.66040155, -0.74452084 },   { 0.33379961, 0.93394883, -0.12773958 },   { 0.56983158, 0.66040155, 0.48904168 },    { 0.66759922, 0.00000000, 0.74452084 } },
        { { -1.80894454, 0.46697442, 0.48514633 },   { -0.87499571, 0.46697442, 0.12773958 },   { -0.97276335, -0.19342714, -0.12773958 }, { -0.73673139, -0.46697442, 0.48904168 },  { -0.63896374, 0.19342714, 0.74452084 } },
        { { -0.30876297, -0.18925630, 1.60737705 },  { -0.63896374, 0.19342714, 0.74452084 },   { -0.73673139, -0.46697442, 0.48904168 },  { -0.33379961, -0.93394883, 0.12773958 },  { 0.33379961, -0.93394883, -0.12773958 },  { 0.87499571, -0.46697442, -0.12773958 },  { 0.97276335, 0.19342714, 0.12773958 },    { 0.56983158, 0.66040155, 0.48904168 },    { -0.09776764, 0.66040155, 0.74452084 } },
        { { 0.09374079, -0.17960435, -0.37043068 },  { -0.33379961, -0.93394883, 0.12773958 },  { -0.73673139, -0.46697442, 0.48904168 },  { -0.09776764, -0.66040155, 0.74452084 } },
        { { -0.14122419, -0.31245971, 0.24635057 },  { 0.66759922, 0.00000000, 0.74452084 },    { 0.56983158, 0.66040155, 0.48904168 },    { 0.97276335, 0.19342714, 0.12773958 } },
        { { 0.99780000, -0.38268343, 1.60737705 },   { 0.66759922, 0.00000000, 0.74452084 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.09776764, -0.66040155, 0.74452084 },  { 0.56983158, -0.66040155, 0.48904168 } },
        { { 0.03900600, 1.58428108, 1.10192758 },    { -0.09776764, 0.66040155, 0.74452084 },   { 0.56983158, 0.66040155, 0.48904168 },    { 0.33379961, 0.93394883, -0.12773958 },   { -0.33379961, 0.93394883, 0.12773958 } },
        { { -1.03171647, -0.66040155, 1.10192758 },  { -0.09776764, -0.66040155, 0.74452084 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.09776764, 0.66040155, 0.74452084 },   { -0.33379961, 0.93394883, 0.12773958 },   { -0.56983158, 0.66040155, -0.48904168 },  { -0.66759922, -0.00000000, -0.74452084 }, { -0.56983158, -0.66040155, -0.48904168 }, { -0.33379961, -0.93394883, 0.12773958 } },
        { { -0.31709121, -0.17960435, -0.21321209 }, { 0.33379961, -0.93394883, -0.12773958 },  { 0.56983158, -0.66040155, 0.48904168 },   { 0.87499571, -0.46697442, -0.12773958 } },
        { { 0.30876297, 0.18925630, -1.60737705 },   { 0.63896374, -0.19342714, -0.74452084 },  { 0.09776764, -0.66040155, -0.74452084 },  { -0.56983158, -0.66040155, -0.48904168 }, { -0.97276335, -0.19342714, -0.12773958 }, { -0.87499571, 0.46697442, 0.12773958 },   { -0.33379961, 0.93394883, 0.12773958 },   { 0.33379961, 0.93394883, -0.12773958 },   { 0.73673139, 0.46697442, -0.48904168 } },
        { { -0.32977276, -0.09394293, -0.24635057 }, { 0.09776764, 0.66040155, -0.74452084 },   { 0.73673139, 0.46697442, -0.48904168 },   { 0.33379961, 0.93394883, -0.12773958 } },
        { { -0.23243313, 1.04308498, -1.60737705 },  { 0.09776764, 0.66040155, -0.74452084 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.66759922, -0.00000000, -0.74452084 }, { -0.56983158, 0.66040155, -0.48904168 } },
        { { 0.14122419, 0.31245971, -0.24635057 },   { -0.66759922, -0.00000000, -0.74452084 }, { -0.97276335, -0.19342714, -0.12773958 }, { -0.56983158, -0.66040155, -0.48904168 } },
        { { 0.73822207, -1.39085395, -0.48514633 },  { 0.87499571, -0.46697442, -0.12773958 },  { 0.56983158, -0.66040155, 0.48904168 },   { -0.09776764, -0.66040155, 0.74452084 },  { -0.73673139, -0.46697442, 0.48904168 },  { -0.97276335, -0.19342714, -0.12773958 }, { -0.66759922, -0.00000000, -0.74452084 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.63896374, -0.19342714, -0.74452084 } },
        { { 0.19702597, -1.85782836, -0.48514633 },  { 0.33379961, -0.93394883, -0.12773958 },  { -0.33379961, -0.93394883, 0.12773958 },  { -0.56983158, -0.66040155, -0.48904168 }, { 0.09776764, -0.66040155, -0.74452084 } },
        { { -0.36935594, -0.11903258, -0.16634719 }, { -0.63896374, 0.19342714, 0.74452084 },   { -0.09776764, 0.66040155, 0.74452084 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.08105924, -0.09394293, -0.40356917 },  { -0.56983158, 0.66040155, -0.48904168 },  { -0.33379961, 0.93394883, 0.12773958 },   { -0.87499571, 0.46697442, 0.12773958 } },
        { { -0.26960780, 0.31245971, -0.08913198 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.09776764, -0.66040155, -0.74452084 },  { 0.63896374, -0.19342714, -0.74452084 } },
        { { 1.80894454, -0.46697442, -0.48514633 },  { 0.87499571, -0.46697442, -0.12773958 },  { 0.63896374, -0.19342714, -0.74452084 },  { 0.73673139, 0.46697442, -0.48904168 },   { 0.97276335, 0.19342714, 0.12773958 } }
    },
    ["截半大十二面体"] = {
        { { 1.35714888, 0.18759247, 1.35065081 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.11026409, 0.57735027, 0.80901699 },    { 0.46708618, -0.35682209, 0.80901699 },   { 0.64549722, 0.57735027, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.73800826, -0.76494274, -0.30901699 },  { 0.75576131, -0.57735027, -0.30901699 },  { 0.93417236, 0.35682209, -0.00000000 },   { 0.75576131, -0.57735027, 0.30901699 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.86602540, 0.00000000, 0.50000000 } },
        { { 1.44933313, -0.54441456, 0.80901699 },   { 0.46708618, -0.35682209, 0.80901699 },   { 0.35682209, -0.93417236, -0.00000000 },  { 0.46708618, -0.35682209, -0.80901699 },  { 0.64549722, 0.57735027, -0.50000000 },   { 0.64549722, 0.57735027, 0.50000000 } },
        { { -1.73800826, 0.76494274, -0.30901699 },  { -0.75576131, 0.57735027, -0.30901699 },  { -0.93417236, -0.35682209, -0.00000000 }, { -0.75576131, 0.57735027, 0.30901699 },   { -0.86602540, 0.00000000, -0.50000000 },  { -0.86602540, 0.00000000, 0.50000000 } },
        { { -1.44933313, 0.54441456, 0.80901699 },   { -0.46708618, 0.35682209, 0.80901699 },   { -0.35682209, 0.93417236, 0.00000000 },   { -0.46708618, 0.35682209, -0.80901699 },  { -0.64549722, -0.57735027, -0.50000000 }, { -0.64549722, -0.57735027, 0.50000000 } },
        { { 1.47308740, 0.79465447, 0.50000000 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.86602540, 0.00000000, -0.50000000 },   { 0.11026409, 0.57735027, -0.80901699 },   { -0.35682209, 0.93417236, 0.00000000 },   { 0.11026409, 0.57735027, 0.80901699 } },
        { { 1.16955640, -0.79465447, 1.02573111 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.64549722, -0.57735027, 0.50000000 },  { -0.17841104, -0.93417236, -0.30901699 }, { 0.75576131, -0.57735027, -0.30901699 } },
        { { 1.25255922, 1.37200474, 0.50000000 },    { 0.64549722, 0.57735027, 0.50000000 },    { 0.64549722, 0.57735027, -0.50000000 },   { 0.17841104, 0.93417236, 0.30901699 },    { 0.93417236, 0.35682209, -0.00000000 },   { 0.17841104, 0.93417236, -0.30901699 } },
        { { -1.47308740, -0.79465447, 0.50000000 },  { -0.86602540, 0.00000000, 0.50000000 },   { -0.86602540, 0.00000000, -0.50000000 },  { -0.11026409, -0.57735027, -0.80901699 }, { 0.35682209, -0.93417236, -0.00000000 },  { -0.11026409, -0.57735027, 0.80901699 } },
        { { -1.16955640, 0.79465447, 1.02573111 },   { -0.86602540, 0.00000000, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.64549722, 0.57735027, 0.50000000 },    { 0.17841104, 0.93417236, -0.30901699 },   { -0.75576131, 0.57735027, -0.30901699 } },
        { { -1.25255922, -1.37200474, 0.50000000 },  { -0.64549722, -0.57735027, 0.50000000 },  { -0.64549722, -0.57735027, -0.50000000 }, { -0.17841104, -0.93417236, 0.30901699 },  { -0.93417236, -0.35682209, -0.00000000 }, { -0.17841104, -0.93417236, -0.30901699 } },
        { { -1.13662070, -0.76494274, 1.35065081 },  { -0.64549722, -0.57735027, 0.50000000 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.86602540, 0.00000000, 0.50000000 },   { -0.11026409, -0.57735027, 0.80901699 },  { -0.46708618, 0.35682209, 0.80901699 } },
        { { -0.19326691, 1.37200474, -1.33474811 },  { 0.11026409, 0.57735027, -0.80901699 },   { -0.75576131, 0.57735027, -0.30901699 },  { 0.17841104, 0.93417236, -0.30901699 },   { -0.46708618, 0.35682209, -0.80901699 },  { -0.35682209, 0.93417236, 0.00000000 } },
        { { -0.12511995, 1.72882683, -0.21671412 },  { 0.17841104, 0.93417236, 0.30901699 },    { 0.64549722, 0.57735027, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.86602540, 0.00000000, -0.50000000 },  { -0.75576131, 0.57735027, 0.30901699 } },
        { { 1.42529583, 0.54441456, 0.85065081 },    { 0.93417236, 0.35682209, -0.00000000 },   { 0.17841104, 0.93417236, 0.30901699 },    { -0.46708618, 0.35682209, 0.80901699 },   { -0.11026409, -0.57735027, 0.80901699 },  { 0.75576131, -0.57735027, 0.30901699 } },
        { { -1.13662070, -0.76494274, -1.35065081 }, { -0.64549722, -0.57735027, -0.50000000 }, { -0.46708618, 0.35682209, -0.80901699 },  { -0.11026409, -0.57735027, -0.80901699 }, { -0.86602540, 0.00000000, -0.50000000 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { -0.02403729, -0.54441456, -1.65966780 }, { 0.46708618, -0.35682209, -0.80901699 },  { -0.17841104, -0.93417236, -0.30901699 }, { -0.93417236, -0.35682209, -0.00000000 }, { -0.75576131, 0.57735027, -0.30901699 },  { 0.11026409, 0.57735027, -0.80901699 } },
        { { 0.66035309, -1.72882683, -0.52573111 },  { 0.35682209, -0.93417236, -0.00000000 },  { -0.11026409, -0.57735027, -0.80901699 }, { 0.75576131, -0.57735027, -0.30901699 },  { -0.17841104, -0.93417236, -0.30901699 }, { 0.46708618, -0.35682209, -0.80901699 } },
        { { -1.05929231, 1.37200474, 0.83474811 },   { -0.75576131, 0.57735027, 0.30901699 },   { 0.11026409, 0.57735027, 0.80901699 },    { -0.35682209, 0.93417236, 0.00000000 },   { -0.46708618, 0.35682209, 0.80901699 },   { 0.17841104, 0.93417236, 0.30901699 } },
        { { 1.05929231, -1.37200474, -0.21671412 },  { 0.75576131, -0.57735027, 0.30901699 },   { -0.17841104, -0.93417236, 0.30901699 },  { -0.64549722, -0.57735027, -0.50000000 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.86602540, 0.00000000, -0.50000000 } },
        { { 1.42529583, 0.54441456, -0.85065081 },   { 0.93417236, 0.35682209, -0.00000000 },   { 0.75576131, -0.57735027, -0.30901699 },  { -0.11026409, -0.57735027, -0.80901699 }, { -0.46708618, 0.35682209, -0.80901699 },  { 0.17841104, 0.93417236, -0.30901699 } },
        { { 0.95820965, -0.16922962, -1.65966780 },  { 0.46708618, -0.35682209, -0.80901699 },  { 0.11026409, 0.57735027, -0.80901699 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },   { 0.64549722, 0.57735027, -0.50000000 } },
        { { -0.38085938, 0.38975779, 1.65966780 },   { 0.11026409, 0.57735027, 0.80901699 },    { -0.75576131, 0.57735027, 0.30901699 },   { -0.93417236, -0.35682209, -0.00000000 }, { -0.17841104, -0.93417236, 0.30901699 },  { 0.46708618, -0.35682209, 0.80901699 } },
        { { 0.66035309, -1.72882683, 0.52573111 },   { 0.35682209, -0.93417236, -0.00000000 },  { 0.46708618, -0.35682209, 0.80901699 },   { -0.17841104, -0.93417236, 0.30901699 },  { 0.75576131, -0.57735027, 0.30901699 },   { -0.11026409, -0.57735027, 0.80901699 } }
    },
    ["大二十面体"] = {
        { { 1.19795819, 0.93417236, -0.25962112 },   { 0.89442719, 0.00000000, -0.44721360 },   { -0.72360680, 0.52573111, -0.44721360 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.91119927, 0.05161916, -1.24186807 },  { -0.72360680, -0.52573111, -0.44721360 }, { -0.27639320, 0.85065081, 0.44721360 },   { 0.89442719, 0.00000000, -0.44721360 } },
        { { 0.70683472, -0.57735027, -1.24186807 },  { 0.89442719, 0.00000000, -0.44721360 },   { -0.27639320, -0.85065081, 0.44721360 },  { -0.72360680, 0.52573111, -0.44721360 } },
        { { -0.23248332, 0.88255320, -1.24186807 },  { -0.72360680, 0.52573111, -0.44721360 },  { 0.72360680, 0.52573111, 0.44721360 },    { 0.27639320, -0.85065081, -0.44721360 } },
        { { -0.33066880, -0.85065081, -1.24186807 }, { 0.27639320, -0.85065081, -0.44721360 },  { -0.89442719, 0.00000000, 0.44721360 },   { 0.27639320, 0.85065081, -0.44721360 } },
        { { 0.76751668, 0.49382872, -1.24186807 },   { 0.27639320, 0.85065081, -0.44721360 },   { 0.72360680, -0.52573111, 0.44721360 },   { -0.72360680, -0.52573111, -0.44721360 } },
        { { 1.50148919, -0.00000000, 0.34744088 },   { 0.89442719, 0.00000000, -0.44721360 },   { -0.27639320, 0.85065081, 0.44721360 },   { -0.27639320, -0.85065081, 0.44721360 } },
        { { -1.21473027, 0.88255320, 0.34744088 },   { -0.72360680, 0.52573111, -0.44721360 },  { -0.27639320, -0.85065081, 0.44721360 },  { 0.72360680, 0.52573111, 0.44721360 } },
        { { 0.46398568, -1.42800108, 0.34744088 },   { 0.27639320, -0.85065081, -0.44721360 },  { 0.72360680, 0.52573111, 0.44721360 },    { -0.89442719, 0.00000000, 0.44721360 } },
        { { 0.46398568, 1.42800108, 0.34744088 },    { 0.27639320, 0.85065081, -0.44721360 },   { -0.89442719, 0.00000000, 0.44721360 },   { 0.72360680, -0.52573111, 0.44721360 } },
        { { 0.51826127, 1.42800108, 0.25962112 },    { -0.27639320, 0.85065081, 0.44721360 },   { 0.72360680, -0.52573111, 0.44721360 },   { -0.00000000, 0.00000000, -1.00000000 } },
        { { -1.51826127, -0.05161916, -0.25962112 }, { -0.72360680, 0.52573111, -0.44721360 },  { 0.27639320, -0.85065081, -0.44721360 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.23248332, -0.88255320, 1.24186807 },   { 0.72360680, -0.52573111, 0.44721360 },   { -0.27639320, 0.85065081, 0.44721360 },   { -0.72360680, -0.52573111, -0.44721360 } },
        { { -1.25864015, 0.85065081, 0.25962112 },   { -0.27639320, 0.85065081, 0.44721360 },   { -0.00000000, 0.00000000, -1.00000000 },  { -0.27639320, -0.85065081, 0.44721360 } },
        { { 0.51826127, -1.42800108, 0.25962112 },   { -0.27639320, -0.85065081, 0.44721360 },  { -0.00000000, 0.00000000, -1.00000000 },  { 0.72360680, 0.52573111, 0.44721360 } },
        { { 0.42007580, 1.45990347, 0.25962112 },    { 0.72360680, 0.52573111, 0.44721360 },    { -0.00000000, 0.00000000, -1.00000000 },  { -0.89442719, 0.00000000, 0.44721360 } },
        { { -1.19795819, -0.93417236, 0.25962112 },  { -0.89442719, 0.00000000, 0.44721360 },   { -0.00000000, 0.00000000, -1.00000000 },  { 0.72360680, -0.52573111, 0.44721360 } },
        { { 1.25864015, -0.85065081, -0.25962112 },  { 0.27639320, -0.85065081, -0.44721360 },  { 0.27639320, 0.85065081, -0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.51826127, 1.42800108, -0.25962112 },  { 0.27639320, 0.85065081, -0.44721360 },   { -0.72360680, -0.52573111, -0.44721360 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.19795819, -0.93417236, -0.25962112 },  { 0.89442719, 0.00000000, -0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.72360680, -0.52573111, -0.44721360 } }
    },
    ["小双三斜三十二面体 "] = {
        { { 1.50471461, 0.22975292, 1.12798781 },    { 0.94280904, 0.00000000, 0.33333333 },    { 0.09003025, 0.66055961, 0.74535599 },    { 0.52704628, -0.40824829, 0.74535599 },  { 0.67271828, 0.66055961, 0.33333333 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.01223665, -1.51437188, 0.52092581 },   { 0.23570226, -0.91287093, 0.33333333 },   { 0.90842055, -0.25231132, -0.33333333 },  { 0.52704628, -0.40824829, 0.74535599 },  { 0.47140452, -0.81649658, -0.33333333 },  { 0.94280904, 0.00000000, 0.33333333 } },
        { { 1.46985532, -0.40824829, 1.07868933 },   { 0.52704628, -0.40824829, 0.74535599 },   { 0.90842055, -0.25231132, -0.33333333 },  { 0.67271828, 0.66055961, 0.33333333 } },
        { { 0.80536620, 1.63380860, 0.52092581 },    { 0.67271828, 0.66055961, 0.33333333 },    { -0.23570226, 0.91287093, -0.33333333 },  { 0.09003025, 0.66055961, 0.74535599 },   { 0.47140452, 0.81649658, -0.33333333 },   { -0.47140452, 0.81649658, 0.33333333 } },
        { { -0.38137427, 1.47705619, 1.07868933 },   { 0.09003025, 0.66055961, 0.74535599 },    { -0.23570226, 0.91287093, -0.33333333 },  { -0.90842055, 0.25231132, 0.33333333 } },
        { { -1.81760285, -0.11943672, 0.52092581 },  { -0.90842055, 0.25231132, 0.33333333 },   { -0.67271828, -0.66055961, -0.33333333 }, { -0.61707653, -0.25231132, 0.74535599 }, { -0.94280904, 0.00000000, -0.33333333 },  { -0.47140452, -0.81649658, 0.33333333 } },
        { { -1.08848105, -1.06880790, 1.07868933 },  { -0.61707653, -0.25231132, 0.74535599 },  { -0.67271828, -0.66055961, -0.33333333 }, { 0.23570226, -0.91287093, 0.33333333 } },
        { { 1.61552733, 0.66055961, 0.66666667 },    { 0.94280904, 0.00000000, 0.33333333 },    { 0.47140452, 0.81649658, -0.33333333 },   { 0.09003025, 0.66055961, 0.74535599 } },
        { { 1.85199135, 0.37174803, 0.14574086 },    { 0.94280904, 0.00000000, 0.33333333 },    { 0.61707653, 0.25231132, -0.74535599 },   { 0.67271828, 0.66055961, 0.33333333 },   { 0.90842055, -0.25231132, -0.33333333 },  { 0.47140452, 0.81649658, -0.33333333 } },
        { { 1.85122959, -0.25231132, 0.00000000 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.47140452, -0.81649658, -0.33333333 },  { 0.61707653, 0.25231132, -0.74535599 } },
        { { 1.14412281, 1.47705619, 0.00000000 },    { 0.67271828, 0.66055961, 0.33333333 },    { 0.61707653, 0.25231132, -0.74535599 },   { -0.23570226, 0.91287093, -0.33333333 } },
        { { -1.37982507, 1.06880790, 0.66666667 },   { -0.47140452, 0.81649658, 0.33333333 },   { -0.94280904, 0.00000000, -0.33333333 },  { -0.61707653, -0.25231132, 0.74535599 } },
        { { -1.24793891, 1.41799754, 0.14574086 },   { -0.47140452, 0.81649658, 0.33333333 },   { -0.52704628, 0.40824829, -0.74535599 },  { -0.90842055, 0.25231132, 0.33333333 },  { -0.23570226, 0.91287093, -0.33333333 },  { -0.94280904, 0.00000000, -0.33333333 } },
        { { -0.70710678, 1.72936751, 0.00000000 },   { -0.47140452, 0.81649658, 0.33333333 },   { 0.47140452, 0.81649658, -0.33333333 },   { -0.52704628, 0.40824829, -0.74535599 } },
        { { -1.85122959, 0.25231132, 0.00000000 },   { -0.90842055, 0.25231132, 0.33333333 },   { -0.52704628, 0.40824829, -0.74535599 },  { -0.67271828, -0.66055961, -0.33333333 } },
        { { -1.14412281, -1.47705619, 0.00000000 },  { -0.47140452, -0.81649658, 0.33333333 },  { -0.94280904, 0.00000000, -0.33333333 },  { -0.09003025, -0.66055961, -0.74535599 } },
        { { 1.38834519, -0.62405935, -1.12798781 },  { 0.90842055, -0.25231132, -0.33333333 },  { -0.09003025, -0.66055961, -0.74535599 }, { 0.61707653, 0.25231132, -0.74535599 },  { 0.47140452, -0.81649658, -0.33333333 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { 0.76274854, 1.32111922, 1.07868933 },    { 0.67271828, 0.66055961, 0.33333333 },    { -0.47140452, 0.81649658, 0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.80536620, -1.63380860, -0.52092581 }, { -0.67271828, -0.66055961, -0.33333333 }, { 0.47140452, -0.81649658, -0.33333333 },  { -0.47140452, -0.81649658, 0.33333333 }, { -0.09003025, -0.66055961, -0.74535599 }, { 0.23570226, -0.91287093, 0.33333333 } },
        { { 1.52549707, 0.00000000, -1.07868933 },   { 0.90842055, -0.25231132, -0.33333333 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.47140452, 0.81649658, -0.33333333 } },
        { { 0.76274854, -1.32111922, 1.07868933 },   { 0.52704628, -0.40824829, 0.74535599 },   { -0.47140452, -0.81649658, 0.33333333 },  { 0.47140452, -0.81649658, -0.33333333 } },
        { { 0.69905745, 0.85381227, -1.54001046 },   { 0.61707653, 0.25231132, -0.74535599 },   { -0.52704628, 0.40824829, -0.74535599 },  { 0.47140452, 0.81649658, -0.33333333 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.23570226, 0.91287093, -0.33333333 } },
        { { 0.09003025, 0.66055961, 1.74535599 },    { 0.09003025, 0.66055961, 0.74535599 },    { -0.61707653, -0.25231132, 0.74535599 },  { 0.52704628, -0.40824829, 0.74535599 } },
        { { -0.76274854, 1.32111922, -1.07868933 },  { -0.23570226, 0.91287093, -0.33333333 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.94280904, 0.00000000, -0.33333333 } },
        { { -1.08895184, 0.17849537, -1.54001046 },  { -0.52704628, 0.40824829, -0.74535599 },  { -0.09003025, -0.66055961, -0.74535599 }, { -0.94280904, 0.00000000, -0.33333333 }, { 0.00000000, 0.00000000, -1.00000000 },   { -0.67271828, -0.66055961, -0.33333333 } },
        { { 0.38137427, -1.47705619, -1.07868933 },  { 0.47140452, -0.81649658, -0.33333333 },  { -0.67271828, -0.66055961, -0.33333333 }, { 0.00000000, 0.00000000, -1.00000000 } },
        { { -0.95132917, 1.18824462, 1.12798781 },   { -0.47140452, 0.81649658, 0.33333333 },   { -0.61707653, -0.25231132, 0.74535599 },  { 0.09003025, 0.66055961, 0.74535599 },   { -0.90842055, 0.25231132, 0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.38137427, -1.47705619, -1.07868933 },  { -0.09003025, -0.66055961, -0.74535599 }, { 0.90842055, -0.25231132, -0.33333333 },  { 0.23570226, -0.91287093, 0.33333333 } },
        { { -0.09003025, -0.66055961, -1.74535599 }, { -0.09003025, -0.66055961, -0.74535599 }, { -0.52704628, 0.40824829, -0.74535599 },  { 0.61707653, 0.25231132, -0.74535599 } },
        { { -0.69905745, -0.85381227, 1.54001046 },  { -0.61707653, -0.25231132, 0.74535599 },  { 0.23570226, -0.91287093, 0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 },   { -0.47140452, -0.81649658, 0.33333333 },  { 0.52704628, -0.40824829, 0.74535599 } },
        { { -1.52549707, 0.00000000, 1.07868933 },   { -0.90842055, 0.25231132, 0.33333333 },   { -0.47140452, -0.81649658, 0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.46985532, -0.40824829, 1.07868933 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.23570226, -0.91287093, 0.33333333 } }
    },
    ["双三斜十二面体 "] = {
        { { 0.38090348, 0.22975292, -0.46132114 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.09003025, -0.66055961, 0.74535599 },  { 0.52704628, 0.40824829, 0.74535599 },    { 0.67271828, -0.66055961, 0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.29210578, 0.11943672, -0.55776352 },  { 0.61707653, -0.25231132, -0.74535599 },  { 0.67271828, -0.66055961, 0.33333333 },  { 0.90842055, 0.25231132, -0.33333333 },   { 0.47140452, -0.81649658, -0.33333333 },  { 0.94280904, 0.00000000, 0.33333333 } },
        { { 0.04712163, 0.03650026, 1.54001046 },    { 0.52704628, 0.40824829, 0.74535599 },    { -0.47140452, 0.81649658, 0.33333333 },  { -0.94280904, -0.00000000, -0.33333333 }, { -0.23570226, -0.91287093, -0.33333333 }, { 0.67271828, -0.66055961, 0.33333333 } },
        { { 0.04261766, -0.31268938, -0.55776352 },  { -0.09003025, 0.66055961, -0.74535599 },  { 0.23570226, 0.91287093, 0.33333333 },   { -0.67271828, 0.66055961, -0.33333333 },  { 0.47140452, 0.81649658, -0.33333333 },   { -0.47140452, 0.81649658, 0.33333333 } },
        { { -0.05517096, 0.02255840, 1.54001046 },   { -0.61707653, 0.25231132, 0.74535599 },   { -0.47140452, -0.81649658, 0.33333333 }, { 0.47140452, -0.81649658, -0.33333333 },  { 0.90842055, 0.25231132, -0.33333333 },   { 0.23570226, 0.91287093, 0.33333333 } },
        { { 0.24948812, 0.19325266, -0.55776352 },   { -0.52704628, -0.40824829, -0.74535599 }, { -0.90842055, -0.25231132, 0.33333333 }, { -0.23570226, -0.91287093, -0.33333333 }, { -0.94280904, -0.00000000, -0.33333333 }, { -0.47140452, -0.81649658, 0.33333333 } },
        { { 0.00804934, -0.05905865, 1.54001046 },   { 0.09003025, -0.66055961, 0.74535599 },   { 0.94280904, 0.00000000, 0.33333333 },   { 0.47140452, 0.81649658, -0.33333333 },   { -0.67271828, 0.66055961, -0.33333333 },  { -0.90842055, -0.25231132, 0.33333333 } },
        { { 0.16627465, -0.60150096, 0.14574086 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.23570226, 0.91287093, 0.33333333 },   { 0.90842055, 0.25231132, -0.33333333 },   { 0.52704628, 0.40824829, 0.74535599 },    { 0.47140452, 0.81649658, -0.33333333 } },
        { { 1.07545695, -0.97324899, 0.52092581 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.00000000, 0.00000000, 1.00000000 },   { -0.90842055, -0.25231132, 0.33333333 },  { -0.52704628, -0.40824829, -0.74535599 }, { 0.61707653, -0.25231132, -0.74535599 } },
        { { 0.75469920, -1.26206056, -0.46132114 },  { 0.67271828, -0.66055961, 0.33333333 },   { -0.47140452, -0.81649658, 0.33333333 }, { -0.94280904, -0.00000000, -0.33333333 }, { -0.09003025, 0.66055961, -0.74535599 },  { 0.90842055, 0.25231132, -0.33333333 } },
        { { 0.43777778, 0.44474855, 0.14574086 },    { -0.47140452, 0.81649658, 0.33333333 },   { -0.90842055, -0.25231132, 0.33333333 }, { -0.67271828, 0.66055961, -0.33333333 },  { -0.61707653, 0.25231132, 0.74535599 },   { -0.94280904, -0.00000000, -0.33333333 } },
        { { 0.30512987, 1.41799754, 0.52092581 },    { -0.47140452, 0.81649658, 0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.67271828, -0.66055961, 0.33333333 },   { 0.61707653, -0.25231132, -0.74535599 },  { -0.09003025, 0.66055961, -0.74535599 } },
        { { 0.71562691, 1.28461896, -0.46132114 },   { 0.23570226, 0.91287093, 0.33333333 },    { 0.94280904, 0.00000000, 0.33333333 },   { 0.47140452, -0.81649658, -0.33333333 },  { -0.52704628, -0.40824829, -0.74535599 }, { -0.67271828, 0.66055961, -0.33333333 } },
        { { 0.31768318, 0.31136997, -0.46132114 },   { 0.23570226, 0.91287093, 0.33333333 },    { 0.00000000, 0.00000000, 1.00000000 },   { -0.47140452, 0.81649658, 0.33333333 },   { 0.52704628, 0.40824829, 0.74535599 },    { -0.61707653, 0.25231132, 0.74535599 } },
        { { -1.38058683, -0.44474855, 0.52092581 },  { -0.47140452, -0.81649658, 0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.23570226, 0.91287093, 0.33333333 },    { -0.09003025, 0.66055961, -0.74535599 },  { -0.52704628, -0.40824829, -0.74535599 } },
        { { -0.31768318, -0.31136997, 0.46132114 },  { -0.23570226, -0.91287093, -0.33333333 }, { 0.61707653, -0.25231132, -0.74535599 }, { -0.52704628, -0.40824829, -0.74535599 }, { 0.47140452, -0.81649658, -0.33333333 },  { -0.00000000, -0.00000000, -1.00000000 } },
        { { -0.36835017, 0.06037806, -0.52092581 },  { -0.23570226, -0.91287093, -0.33333333 }, { 0.09003025, -0.66055961, 0.74535599 },  { 0.47140452, -0.81649658, -0.33333333 },  { -0.47140452, -0.81649658, 0.33333333 },  { 0.67271828, -0.66055961, 0.33333333 } },
        { { -0.09050105, 1.04624950, -1.12798781 },  { 0.47140452, 0.81649658, -0.33333333 },   { 0.61707653, -0.25231132, -0.74535599 }, { -0.23570226, -0.91287093, -0.33333333 }, { -0.90842055, -0.25231132, 0.33333333 },  { -0.47140452, 0.81649658, 0.33333333 } },
        { { -0.42849590, 0.11943672, -0.46132114 },  { -0.90842055, -0.25231132, 0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 },   { -0.47140452, -0.81649658, 0.33333333 },  { -0.61707653, 0.25231132, 0.74535599 },   { 0.09003025, -0.66055961, 0.74535599 } },
        { { 1.43622858, 0.03650026, 0.55776352 },    { 0.52704628, 0.40824829, 0.74535599 },    { 0.09003025, -0.66055961, 0.74535599 },  { -0.23570226, -0.91287093, -0.33333333 }, { -0.00000000, -0.00000000, -1.00000000 }, { 0.47140452, 0.81649658, -0.33333333 } },
        { { -0.56995490, 0.28881158, 0.04929848 },   { -0.09003025, 0.66055961, -0.74535599 },  { 0.61707653, -0.25231132, -0.74535599 }, { 0.47140452, 0.81649658, -0.33333333 },   { -0.00000000, -0.00000000, -1.00000000 }, { 0.90842055, 0.25231132, -0.33333333 } },
        { { -0.74972444, 1.22556031, 0.55776352 },   { -0.61707653, 0.25231132, 0.74535599 },   { 0.52704628, 0.40824829, 0.74535599 },   { 0.90842055, 0.25231132, -0.33333333 },   { -0.00000000, -0.00000000, -1.00000000 }, { -0.94280904, -0.00000000, -0.33333333 } },
        { { 0.03485929, -0.63800121, 0.04929848 },   { -0.52704628, -0.40824829, -0.74535599 }, { -0.09003025, 0.66055961, -0.74535599 }, { -0.94280904, -0.00000000, -0.33333333 }, { -0.00000000, -0.00000000, -1.00000000 }, { -0.67271828, 0.66055961, -0.33333333 } },
        { { -0.30512987, -1.41799754, -0.52092581 }, { 0.47140452, -0.81649658, -0.33333333 },  { 0.09003025, -0.66055961, 0.74535599 },  { -0.61707653, 0.25231132, 0.74535599 },   { -0.67271828, 0.66055961, -0.33333333 },  { -0.00000000, -0.00000000, -1.00000000 } }
    },
    ["大十二面半二十面体"] = {
        { { 0.86602540, 1.00000000, 0.50000000 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.86602540, 0.00000000, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.86602540, 0.00000000, -0.50000000 },  { -0.86602540, 0.00000000, 0.50000000 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.08909465, 0.16800572, -0.88636726 },   { 0.75576131, -0.57735027, -0.30901699 },  { -0.11026409, -0.57735027, -0.80901699 }, { -0.86602540, 0.00000000, -0.50000000 },  { -0.75576131, 0.57735027, 0.30901699 },   { 0.11026409, 0.57735027, 0.80901699 },   { 0.86602540, 0.00000000, 0.50000000 } },
        { { -1.47308740, -0.79465447, -0.50000000 }, { -0.86602540, 0.00000000, -0.50000000 },  { -0.11026409, -0.57735027, -0.80901699 }, { 0.35682209, -0.93417236, -0.00000000 },  { -0.11026409, -0.57735027, 0.80901699 },  { -0.86602540, 0.00000000, 0.50000000 } },
        { { -0.56694495, 1.26750569, 0.26833327 },   { 0.17841104, 0.93417236, -0.30901699 },   { -0.46708618, 0.35682209, -0.80901699 },  { -0.64549722, -0.57735027, -0.50000000 }, { -0.17841104, -0.93417236, 0.30901699 },  { 0.46708618, -0.35682209, 0.80901699 },  { 0.64549722, 0.57735027, 0.50000000 } },
        { { 0.33674972, -0.76494274, -0.50000000 },  { -0.64549722, -0.57735027, -0.50000000 }, { -0.46708618, 0.35682209, -0.80901699 },  { -0.35682209, 0.93417236, 0.00000000 },   { -0.46708618, 0.35682209, 0.80901699 },   { -0.64549722, -0.57735027, 0.50000000 } },
        { { 0.25896341, -0.79465447, 0.50000000 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.11026409, 0.57735027, 0.80901699 },    { -0.35682209, 0.93417236, 0.00000000 },   { 0.11026409, 0.57735027, -0.80901699 },   { 0.86602540, 0.00000000, -0.50000000 } },
        { { 1.16955640, -0.79465447, 1.02573111 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.64549722, -0.57735027, 0.50000000 },  { -0.17841104, -0.93417236, -0.30901699 }, { 0.75576131, -0.57735027, -0.30901699 } },
        { { -0.53269207, 0.74535599, 1.07735027 },   { -0.86602540, 0.00000000, 0.50000000 },   { -0.11026409, -0.57735027, 0.80901699 },  { 0.75576131, -0.57735027, 0.30901699 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.11026409, 0.57735027, -0.80901699 },  { -0.75576131, 0.57735027, -0.30901699 } },
        { { 1.62774417, 0.38975780, 0.50000000 },    { 0.64549722, 0.57735027, 0.50000000 },    { 0.46708618, -0.35682209, 0.80901699 },   { 0.35682209, -0.93417236, -0.00000000 },  { 0.46708618, -0.35682209, -0.80901699 },  { 0.64549722, 0.57735027, -0.50000000 } },
        { { 0.94902822, -0.21730420, -0.02573111 },  { 0.64549722, 0.57735027, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.86602540, 0.00000000, 0.50000000 },   { -0.75576131, 0.57735027, -0.30901699 },  { 0.17841104, 0.93417236, -0.30901699 } },
        { { -1.39085322, -0.24401694, -0.07735027 }, { -0.64549722, -0.57735027, 0.50000000 },  { -0.46708618, 0.35682209, 0.80901699 },   { 0.17841104, 0.93417236, 0.30901699 },    { 0.64549722, 0.57735027, -0.50000000 },   { 0.46708618, -0.35682209, -0.80901699 }, { -0.17841104, -0.93417236, -0.30901699 } },
        { { -1.31216389, 0.16800572, 0.50000000 },   { -0.64549722, -0.57735027, 0.50000000 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.64549722, 0.57735027, 0.50000000 },    { 0.64549722, 0.57735027, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },  { -0.64549722, -0.57735027, -0.50000000 } },
        { { 0.51585591, 1.26750569, 0.35682209 },    { -0.35682209, 0.93417236, 0.00000000 },   { -0.46708618, 0.35682209, 0.80901699 },   { -0.11026409, -0.57735027, 0.80901699 },  { 0.35682209, -0.93417236, -0.00000000 },  { 0.46708618, -0.35682209, -0.80901699 }, { 0.11026409, 0.57735027, -0.80901699 } },
        { { -0.60138756, -0.76494274, -0.04163381 }, { -0.11026409, -0.57735027, 0.80901699 },  { -0.46708618, 0.35682209, 0.80901699 },   { 0.17841104, 0.93417236, 0.30901699 },    { 0.93417236, 0.35682209, -0.00000000 },   { 0.75576131, -0.57735027, 0.30901699 } },
        { { -0.56249440, -0.79465447, 0.02573111 },  { -0.86602540, 0.00000000, -0.50000000 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.64549722, 0.57735027, -0.50000000 },   { 0.17841104, 0.93417236, 0.30901699 },    { -0.75576131, 0.57735027, 0.30901699 } },
        { { -1.33976418, 0.02348876, -0.45219490 },  { -0.46708618, 0.35682209, -0.80901699 },  { -0.11026409, -0.57735027, -0.80901699 }, { 0.35682209, -0.93417236, -0.00000000 },  { 0.46708618, -0.35682209, 0.80901699 },   { 0.11026409, 0.57735027, 0.80901699 },   { -0.35682209, 0.93417236, 0.00000000 } },
        { { 0.30573305, 0.60083903, 1.24318935 },    { 0.17841104, 0.93417236, 0.30901699 },    { -0.75576131, 0.57735027, 0.30901699 },   { -0.93417236, -0.35682209, -0.00000000 }, { -0.17841104, -0.93417236, -0.30901699 }, { 0.75576131, -0.57735027, -0.30901699 }, { 0.93417236, 0.35682209, -0.00000000 } },
        { { 0.02403729, 0.54441456, -1.65966780 },   { -0.46708618, 0.35682209, -0.80901699 },  { 0.17841104, 0.93417236, -0.30901699 },   { 0.93417236, 0.35682209, -0.00000000 },   { 0.75576131, -0.57735027, -0.30901699 },  { -0.11026409, -0.57735027, -0.80901699 } },
        { { -0.34196623, -1.37200474, -1.02573111 }, { -0.64549722, -0.57735027, -0.50000000 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.75576131, -0.57735027, 0.30901699 },   { -0.17841104, -0.93417236, 0.30901699 } },
        { { -1.24688479, 0.38975780, 1.15966780 },   { -0.75576131, 0.57735027, 0.30901699 },   { -0.93417236, -0.35682209, -0.00000000 }, { -0.17841104, -0.93417236, 0.30901699 },  { 0.46708618, -0.35682209, 0.80901699 },   { 0.11026409, 0.57735027, 0.80901699 } },
        { { -0.38085938, 0.38975780, -1.65966780 },  { 0.11026409, 0.57735027, -0.80901699 },   { 0.46708618, -0.35682209, -0.80901699 },  { -0.17841104, -0.93417236, -0.30901699 }, { -0.93417236, -0.35682209, -0.00000000 }, { -0.75576131, 0.57735027, -0.30901699 } },
        { { -0.88308332, 0.91068360, 0.62515536 },   { -0.75576131, 0.57735027, -0.30901699 },  { -0.93417236, -0.35682209, -0.00000000 }, { -0.17841104, -0.93417236, 0.30901699 },  { 0.75576131, -0.57735027, 0.30901699 },   { 0.93417236, 0.35682209, -0.00000000 },  { 0.17841104, 0.93417236, -0.30901699 } }
    },
    ["二十面截角十二面十二面体 "] = {
        { { 0.72968465, 0.18759247, 1.82605652 },    { 0.48412292, 0.00000000, 0.87500000 },    { 0.31221933, 0.46708618, 0.82725425 },    { -0.06566133, 0.17841104, 0.98176275 },   { 0.33978535, -0.11026409, 0.93401699 },   { 0.46708618, 0.35682209, 0.80901699 },    { -0.01703674, 0.35682209, 0.93401699 },   { 0.15486685, -0.11026409, 0.98176275 },   { 0.53274751, 0.17841104, 0.82725425 },    { 0.12730083, 0.46708618, 0.87500000 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.56275681, 0.15492229, 1.12509602 },    { 0.81740081, -0.17841104, 0.54774575 },   { 0.97877512, 0.11026409, 0.17274575 },    { 0.80687153, 0.57735027, 0.12500000 },    { 0.47359363, 0.75576131, 0.45225425 },    { 0.31221933, 0.46708618, 0.82725425 },    { 0.48412292, 0.00000000, 0.87500000 } },
        { { 1.11766722, 0.97306552, 0.98971410 },    { 0.53274751, 0.17841104, 0.82725425 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.99983369, -0.00000000, 0.01823725 },   { 0.88306214, 0.17841104, -0.43401699 },   { 0.56031353, 0.46708618, -0.68401699 },   { 0.15486685, 0.75576131, -0.63627124 },   { -0.17841104, 0.93417236, -0.30901699 },  { -0.31221933, 0.93417236, 0.17274575 },   { -0.19544778, 0.75576131, 0.62500000 },   { 0.12730083, 0.46708618, 0.87500000 } },
        { { -1.47365629, -0.07732838, 1.31319096 },  { -0.77279805, 0.11026409, 0.62500000 },   { -0.81740081, -0.35682209, 0.45225425 },  { -0.46708618, -0.35682209, 0.80901699 },  { -0.63898977, 0.11026409, 0.76127124 },   { -0.88306214, -0.17841104, 0.43401699 },  { -0.56031353, -0.46708618, 0.68401699 },  { -0.51571077, 0.00000000, 0.85676275 },   { -0.86602540, 0.00000000, 0.50000000 },   { -0.69412181, -0.46708618, 0.54774575 },  { -0.45004944, -0.17841104, 0.87500000 } },
        { { 0.63588842, -0.79465447, 1.46278525 },   { 0.48412292, 0.00000000, 0.87500000 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.45004944, -0.17841104, 0.87500000 },  { -0.69412181, -0.46708618, 0.54774575 },  { -0.63898977, -0.75576131, 0.14323725 },  { -0.30571187, -0.93417236, -0.18401699 }, { 0.17841104, -0.93417236, -0.30901699 },  { 0.62846049, -0.75576131, -0.18401699 },  { 0.87253286, -0.46708618, 0.14323725 },   { 0.81740081, -0.17841104, 0.54774575 } },
        { { -0.82272744, 0.15492229, 1.74102540 },   { -0.45004944, -0.17841104, 0.87500000 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.12730083, 0.46708618, 0.87500000 },    { -0.19544778, 0.75576131, 0.62500000 },   { -0.64549722, 0.57735027, 0.50000000 },   { -0.77279805, 0.11026409, 0.62500000 } },
        { { 1.39179124, 1.37200474, 0.28745985 },    { 0.80687153, 0.57735027, 0.12500000 },    { 0.48412292, 0.86602540, -0.12500000 },   { 0.35031463, 0.86602540, 0.35676275 },    { 0.75576131, 0.57735027, 0.30901699 },    { 0.63898977, 0.75576131, -0.14323725 },   { 0.30571187, 0.93417236, 0.18401699 },    { 0.62846049, 0.64549722, 0.43401699 },    { 0.76226877, 0.64549722, -0.04774575 },   { 0.35682209, 0.93417236, 0.00000000 },    { 0.47359363, 0.75576131, 0.45225425 } },
        { { -0.64303277, -0.33333333, 1.79093510 },  { -0.51571077, 0.00000000, 0.85676275 },   { -0.56031353, -0.46708618, 0.68401699 },  { -0.15486685, -0.75576131, 0.63627124 },  { 0.29518259, -0.57735027, 0.76127124 },   { 0.33978535, -0.11026409, 0.93401699 },   { -0.06566133, 0.17841104, 0.98176275 } },
        { { 1.50113848, -1.08909465, -0.54083908 },  { 0.62846049, -0.75576131, -0.18401699 },  { 0.51168894, -0.57735027, -0.63627124 },  { 0.63898977, -0.11026409, -0.76127124 },  { 0.88306214, 0.17841104, -0.43401699 },   { 0.99983369, -0.00000000, 0.01823725 },   { 0.87253286, -0.46708618, 0.14323725 } },
        { { 1.63503059, -0.16922962, -0.68819096 },  { 0.93417236, -0.35682209, 0.00000000 },   { 0.69009999, -0.64549722, -0.32725425 },  { 0.33978535, -0.64549722, -0.68401699 },  { 0.01703674, -0.35682209, -0.93401699 },  { -0.15486685, 0.11026409, -0.98176275 },  { -0.11026409, 0.57735027, -0.80901699 },  { 0.13380828, 0.86602540, -0.48176275 },   { 0.48412292, 0.86602540, -0.12500000 },   { 0.80687153, 0.57735027, 0.12500000 },    { 0.97877512, 0.11026409, 0.17274575 } },
        { { -0.82076137, 1.67952835, -0.48742804 },  { -0.17841104, 0.93417236, -0.30901699 },  { -0.42248342, 0.64549722, -0.63627124 },  { -0.80036408, 0.35682209, -0.48176275 },  { -0.93417236, 0.35682209, 0.00000000 },   { -0.69009999, 0.64549722, 0.32725425 },   { -0.31221933, 0.93417236, 0.17274575 } },
        { { -1.43054289, 1.05361788, -0.13786556 },  { -0.48412292, 0.86602540, 0.12500000 },   { -0.35031463, 0.86602540, -0.35676275 },  { -0.29518259, 0.57735027, -0.76127124 },  { -0.33978535, 0.11026409, -0.93401699 },  { -0.46708618, -0.35682209, -0.80901699 }, { -0.62846049, -0.64549722, -0.43401699 }, { -0.76226877, -0.64549722, 0.04774575 },  { -0.81740081, -0.35682209, 0.45225425 },  { -0.77279805, 0.11026409, 0.62500000 },   { -0.64549722, 0.57735027, 0.50000000 } },
        { { -0.71789497, 0.16922962, 1.62220795 },   { -0.01703674, 0.35682209, 0.93401699 },   { -0.33978535, 0.64549722, 0.68401699 },   { -0.69009999, 0.64549722, 0.32725425 },   { -0.93417236, 0.35682209, 0.00000000 },   { -0.97877512, -0.11026409, -0.17274575 }, { -0.80687153, -0.57735027, -0.12500000 }, { -0.48412292, -0.86602540, 0.12500000 },  { -0.13380828, -0.86602540, 0.48176275 },  { 0.11026409, -0.57735027, 0.80901699 },   { 0.15486685, -0.11026409, 0.98176275 } },
        { { 1.76784261, -0.65467865, 0.59011980 },   { 0.82142264, -0.46708618, 0.32725425 },   { 0.98279695, -0.17841104, -0.04774575 },  { 0.92766490, 0.11026409, 0.35676275 },    { 0.80036408, -0.35682209, 0.48176275 },   { 0.93417236, -0.35682209, 0.00000000 },   { 0.97877512, 0.11026409, 0.17274575 },    { 0.81740081, -0.17841104, 0.54774575 },   { 0.87253286, -0.46708618, 0.14323725 },   { 0.99983369, -0.00000000, 0.01823725 },   { 0.86602540, 0.00000000, 0.50000000 } },
        { { -0.94886498, 0.79465447, 1.28208815 },   { -0.51571077, 0.00000000, 0.85676275 },   { -0.06566133, 0.17841104, 0.98176275 },   { 0.31221933, 0.46708618, 0.82725425 },    { 0.47359363, 0.75576131, 0.45225425 },    { 0.35682209, 0.93417236, 0.00000000 },    { 0.00650746, 0.93417236, -0.35676275 },   { -0.44354199, 0.75576131, -0.48176275 },  { -0.82142264, 0.46708618, -0.32725425 },  { -0.98279695, 0.17841104, 0.04774575 },   { -0.86602540, 0.00000000, 0.50000000 } },
        { { -1.34068102, -1.37200474, -0.47147684 }, { -0.75576131, -0.57735027, -0.30901699 }, { -0.35031463, -0.86602540, -0.35676275 }, { -0.48412292, -0.86602540, 0.12500000 },  { -0.80687153, -0.57735027, -0.12500000 }, { -0.47359363, -0.75576131, -0.45225425 }, { -0.35682209, -0.93417236, 0.00000000 },  { -0.76226877, -0.64549722, 0.04774575 },  { -0.62846049, -0.64549722, -0.43401699 }, { -0.30571187, -0.93417236, -0.18401699 }, { -0.63898977, -0.75576131, 0.14323725 } },
        { { -1.23795243, -1.39085322, 0.51483193 },  { -0.76226877, -0.64549722, 0.04774575 },  { -0.35682209, -0.93417236, 0.00000000 },  { -0.00650746, -0.93417236, 0.35676275 },  { -0.06163950, -0.64549722, 0.76127124 },  { -0.46708618, -0.35682209, 0.80901699 },  { -0.81740081, -0.35682209, 0.45225425 } },
        { { -1.07865144, 1.37200474, 0.92532540 },   { -0.64549722, 0.57735027, 0.50000000 },   { -0.19544778, 0.75576131, 0.62500000 },   { -0.31221933, 0.93417236, 0.17274575 },   { -0.69009999, 0.64549722, 0.32725425 },   { -0.33978535, 0.64549722, 0.68401699 },   { -0.17841104, 0.93417236, 0.30901699 },   { -0.62846049, 0.75576131, 0.18401699 },   { -0.51168894, 0.57735027, 0.63627124 },   { -0.13380828, 0.86602540, 0.48176275 },   { -0.48412292, 0.86602540, 0.12500000 } },
        { { 1.42968641, -0.33333333, 1.25576131 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.53274751, 0.17841104, 0.82725425 },    { 0.15486685, -0.11026409, 0.98176275 },   { 0.11026409, -0.57735027, 0.80901699 },   { 0.44354199, -0.75576131, 0.48176275 },   { 0.82142264, -0.46708618, 0.32725425 } },
        { { -1.57532877, -1.08909465, 0.25350134 },  { -0.63898977, -0.75576131, 0.14323725 },  { -0.69412181, -0.46708618, 0.54774575 },  { -0.86602540, 0.00000000, 0.50000000 },   { -0.98279695, 0.17841104, 0.04774575 },   { -0.92766490, -0.11026409, -0.35676275 }, { -0.75576131, -0.57735027, -0.30901699 } },
        { { 1.57488046, 0.45790475, 0.69688255 },    { 0.62846049, 0.64549722, 0.43401699 },    { 0.46708618, 0.35682209, 0.80901699 },    { 0.33978535, -0.11026409, 0.93401699 },   { 0.29518259, -0.57735027, 0.76127124 },   { 0.35031463, -0.86602540, 0.35676275 },   { 0.48412292, -0.86602540, -0.12500000 },  { 0.64549722, -0.57735027, -0.50000000 },  { 0.77279805, -0.11026409, -0.62500000 },  { 0.81740081, 0.35682209, -0.45225425 },   { 0.76226877, 0.64549722, -0.04774575 } },
        { { -0.09012600, 1.44015170, -1.34905650 },  { 0.06163950, 0.64549722, -0.76127124 },   { -0.42248342, 0.64549722, -0.63627124 },  { -0.17841104, 0.93417236, -0.30901699 },  { 0.15486685, 0.75576131, -0.63627124 },   { -0.29518259, 0.57735027, -0.76127124 },  { -0.35031463, 0.86602540, -0.35676275 },  { 0.13380828, 0.86602540, -0.48176275 },   { -0.11026409, 0.57735027, -0.80901699 },  { -0.44354199, 0.75576131, -0.48176275 },  { 0.00650746, 0.93417236, -0.35676275 } },
        { { 0.13380828, 1.86602540, -0.48176275 },   { 0.13380828, 0.86602540, -0.48176275 },   { -0.35031463, 0.86602540, -0.35676275 },  { -0.48412292, 0.86602540, 0.12500000 },   { -0.13380828, 0.86602540, 0.48176275 },   { 0.35031463, 0.86602540, 0.35676275 },    { 0.48412292, 0.86602540, -0.12500000 } },
        { { -0.00310135, -1.55041579, 1.22405650 },  { -0.15486685, -0.75576131, 0.63627124 },  { 0.17841104, -0.93417236, 0.30901699 },   { 0.42248342, -0.64549722, 0.63627124 },   { -0.06163950, -0.64549722, 0.76127124 },  { -0.00650746, -0.93417236, 0.35676275 },  { 0.44354199, -0.75576131, 0.48176275 },   { 0.11026409, -0.57735027, 0.80901699 },   { -0.13380828, -0.86602540, 0.48176275 },  { 0.35031463, -0.86602540, 0.35676275 },   { 0.29518259, -0.57735027, 0.76127124 } },
        { { 0.79512715, 1.39085322, 1.07951422 },    { 0.62846049, 0.64549722, 0.43401699 },    { 0.30571187, 0.93417236, 0.18401699 },    { -0.17841104, 0.93417236, 0.30901699 },   { -0.33978535, 0.64549722, 0.68401699 },   { -0.01703674, 0.35682209, 0.93401699 },   { 0.46708618, 0.35682209, 0.80901699 } },
        { { -1.46798185, -0.97306552, 0.27155715 },  { -0.88306214, -0.17841104, 0.43401699 },  { -0.99983369, 0.00000000, -0.01823725 },  { -0.86602540, 0.00000000, -0.50000000 },  { -0.53274751, -0.17841104, -0.82725425 }, { -0.12730083, -0.46708618, -0.87500000 }, { 0.19544778, -0.75576131, -0.62500000 },  { 0.31221933, -0.93417236, -0.17274575 },  { 0.17841104, -0.93417236, 0.30901699 },   { -0.15486685, -0.75576131, 0.63627124 },  { -0.56031353, -0.46708618, 0.68401699 } },
        { { 1.33984800, 0.07732838, -1.44946220 },   { 0.63898977, -0.11026409, -0.76127124 },  { 0.46708618, 0.35682209, -0.80901699 },   { 0.81740081, 0.35682209, -0.45225425 },   { 0.77279805, -0.11026409, -0.62500000 },  { 0.45004944, 0.17841104, -0.87500000 },   { 0.69412181, 0.46708618, -0.54774575 },   { 0.86602540, -0.00000000, -0.50000000 },  { 0.51571077, -0.00000000, -0.85676275 },  { 0.56031353, 0.46708618, -0.68401699 },   { 0.88306214, 0.17841104, -0.43401699 } },
        { { -0.47237854, -1.67952835, -0.82951422 }, { -0.30571187, -0.93417236, -0.18401699 }, { -0.62846049, -0.64549722, -0.43401699 }, { -0.46708618, -0.35682209, -0.80901699 }, { 0.01703674, -0.35682209, -0.93401699 },  { 0.33978535, -0.64549722, -0.68401699 },  { 0.17841104, -0.93417236, -0.30901699 } },
        { { -0.11175345, -1.05361788, -1.43281926 }, { 0.13380828, -0.86602540, -0.48176275 },  { -0.35031463, -0.86602540, -0.35676275 }, { -0.75576131, -0.57735027, -0.30901699 }, { -0.92766490, -0.11026409, -0.35676275 }, { -0.80036408, 0.35682209, -0.48176275 },  { -0.42248342, 0.64549722, -0.63627124 },  { 0.06163950, 0.64549722, -0.76127124 },   { 0.46708618, 0.35682209, -0.80901699 },   { 0.63898977, -0.11026409, -0.76127124 },  { 0.51168894, -0.57735027, -0.63627124 } },
        { { 1.17322664, 0.29785656, 1.30781926 },    { 0.92766490, 0.11026409, 0.35676275 },    { 0.75576131, 0.57735027, 0.30901699 },    { 0.35031463, 0.86602540, 0.35676275 },    { -0.13380828, 0.86602540, 0.48176275 },   { -0.51168894, 0.57735027, 0.63627124 },   { -0.63898977, 0.11026409, 0.76127124 },   { -0.46708618, -0.35682209, 0.80901699 },  { -0.06163950, -0.64549722, 0.76127124 },  { 0.42248342, -0.64549722, 0.63627124 },   { 0.80036408, -0.35682209, 0.48176275 } },
        { { 0.74537354, -1.72882683, -0.59807116 },  { 0.31221933, -0.93417236, -0.17274575 },  { 0.19544778, -0.75576131, -0.62500000 },  { 0.64549722, -0.57735027, -0.50000000 },  { 0.48412292, -0.86602540, -0.12500000 },  { 0.13380828, -0.86602540, -0.48176275 },  { 0.51168894, -0.57735027, -0.63627124 },  { 0.62846049, -0.75576131, -0.18401699 },  { 0.17841104, -0.93417236, -0.30901699 },  { 0.33978535, -0.64549722, -0.68401699 },  { 0.69009999, -0.64549722, -0.32725425 } },
        { { -1.74678405, 0.54441456, -0.74462830 },  { -0.80036408, 0.35682209, -0.48176275 },  { -0.92766490, -0.11026409, -0.35676275 }, { -0.98279695, 0.17841104, 0.04774575 },   { -0.82142264, 0.46708618, -0.32725425 },  { -0.86602540, 0.00000000, -0.50000000 },  { -0.99983369, 0.00000000, -0.01823725 },  { -0.87253286, 0.46708618, -0.14323725 },  { -0.81740081, 0.17841104, -0.54774575 },  { -0.97877512, -0.11026409, -0.17274575 }, { -0.93417236, 0.35682209, 0.00000000 } },
        { { 0.68763553, 0.80041951, -1.61818935 },   { 0.56031353, 0.46708618, -0.68401699 },   { 0.51571077, -0.00000000, -0.85676275 },  { 0.06566133, -0.17841104, -0.98176275 },  { -0.33978535, 0.11026409, -0.93401699 },  { -0.29518259, 0.57735027, -0.76127124 },  { 0.15486685, 0.75576131, -0.63627124 } },
        { { -0.48412292, -1.86602540, 0.12500000 },  { -0.48412292, -0.86602540, 0.12500000 },  { -0.35031463, -0.86602540, -0.35676275 }, { 0.13380828, -0.86602540, -0.48176275 },  { 0.48412292, -0.86602540, -0.12500000 },  { 0.35031463, -0.86602540, 0.35676275 },   { -0.13380828, -0.86602540, 0.48176275 } },
        { { 0.42664676, -1.72882683, -0.06856266 },  { -0.00650746, -0.93417236, 0.35676275 },  { -0.35682209, -0.93417236, 0.00000000 },  { -0.47359363, -0.75576131, -0.45225425 }, { -0.31221933, -0.46708618, -0.82725425 }, { 0.06566133, -0.17841104, -0.98176275 },  { 0.51571077, -0.00000000, -0.85676275 },  { 0.86602540, -0.00000000, -0.50000000 },  { 0.98279695, -0.17841104, -0.04774575 },  { 0.82142264, -0.46708618, 0.32725425 },   { 0.44354199, -0.75576131, 0.48176275 } },
        { { 1.80236440, 0.33333333, -0.61026409 },   { 0.86602540, -0.00000000, -0.50000000 },  { 0.69412181, 0.46708618, -0.54774575 },   { 0.63898977, 0.75576131, -0.14323725 },   { 0.75576131, 0.57735027, 0.30901699 },    { 0.92766490, 0.11026409, 0.35676275 },    { 0.98279695, -0.17841104, -0.04774575 } },
        { { -1.00720299, 1.08909465, -1.23752406 },  { -0.44354199, 0.75576131, -0.48176275 },  { -0.11026409, 0.57735027, -0.80901699 },  { -0.15486685, 0.11026409, -0.98176275 },  { -0.53274751, -0.17841104, -0.82725425 }, { -0.86602540, 0.00000000, -0.50000000 },  { -0.82142264, 0.46708618, -0.32725425 } },
        { { -1.38436694, 0.91068360, 0.99309333 },   { -0.51168894, 0.57735027, 0.63627124 },   { -0.62846049, 0.75576131, 0.18401699 },   { -0.87253286, 0.46708618, -0.14323725 },  { -0.99983369, 0.00000000, -0.01823725 },  { -0.88306214, -0.17841104, 0.43401699 },  { -0.63898977, 0.11026409, 0.76127124 } },
        { { 0.48219112, 1.67952835, -0.82384893 },   { 0.00650746, 0.93417236, -0.35676275 },   { 0.35682209, 0.93417236, 0.00000000 },    { 0.76226877, 0.64549722, -0.04774575 },   { 0.81740081, 0.35682209, -0.45225425 },   { 0.46708618, 0.35682209, -0.80901699 },   { 0.06163950, 0.64549722, -0.76127124 } },
        { { 1.33245031, -1.39085322, -0.14884320 },  { 0.69009999, -0.64549722, -0.32725425 },  { 0.93417236, -0.35682209, 0.00000000 },   { 0.80036408, -0.35682209, 0.48176275 },   { 0.42248342, -0.64549722, 0.63627124 },   { 0.17841104, -0.93417236, 0.30901699 },   { 0.31221933, -0.93417236, -0.17274575 } },
        { { 1.01817522, -0.91068360, -1.36602540 },  { 0.64549722, -0.57735027, -0.50000000 },  { 0.19544778, -0.75576131, -0.62500000 },  { -0.12730083, -0.46708618, -0.87500000 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.45004944, 0.17841104, -0.87500000 },   { 0.77279805, -0.11026409, -0.62500000 } },
        { { 0.48722427, 1.55041579, -0.73102251 },   { 0.63898977, 0.75576131, -0.14323725 },   { 0.69412181, 0.46708618, -0.54774575 },   { 0.45004944, 0.17841104, -0.87500000 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.48412292, 0.00000000, -0.87500000 },  { -0.81740081, 0.17841104, -0.54774575 },  { -0.87253286, 0.46708618, -0.14323725 },  { -0.62846049, 0.75576131, 0.18401699 },   { -0.17841104, 0.93417236, 0.30901699 },   { 0.30571187, 0.93417236, 0.18401699 } },
        { { -0.71264792, -0.54441456, -1.76007351 }, { -0.46708618, -0.35682209, -0.80901699 }, { -0.33978535, 0.11026409, -0.93401699 },  { 0.06566133, -0.17841104, -0.98176275 },  { -0.31221933, -0.46708618, -0.82725425 }, { -0.48412292, 0.00000000, -0.87500000 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.12730083, -0.46708618, -0.87500000 }, { -0.53274751, -0.17841104, -0.82725425 }, { -0.15486685, 0.11026409, -0.98176275 },  { 0.01703674, -0.35682209, -0.93401699 } },
        { { -1.56275681, -0.15492229, -1.12509602 }, { -0.81740081, 0.17841104, -0.54774575 },  { -0.48412292, 0.00000000, -0.87500000 },  { -0.31221933, -0.46708618, -0.82725425 }, { -0.47359363, -0.75576131, -0.45225425 }, { -0.80687153, -0.57735027, -0.12500000 }, { -0.97877512, -0.11026409, -0.17274575 } }
    },
    ["截角截半大十二面体"] = {
        { { 0.86840519, 0.22975292, 1.74613832 },    { 0.57495957, 0.00000000, 0.81818182 },    { 0.35755857, 0.55816672, 0.74873345 },    { -0.08303980, 0.21320072, 0.97347308 },   { 0.40666598, -0.13176529, 0.90402472 },   { 0.54460953, 0.42640143, 0.72220654 },    { -0.03035005, 0.42640143, 0.90402472 },   { 0.18705096, -0.13176529, 0.97347308 },   { 0.62764932, 0.21320072, 0.74873345 },    { 0.13794355, 0.55816672, 0.81818182 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.65119742, 0.43498882, 0.94519833 },    { 0.93610048, 0.08143543, 0.34217564 },    { 0.71869947, 0.63960215, 0.27272727 },    { 0.35755857, 0.55816672, 0.74873345 },    { 0.57495957, 0.00000000, 0.81818182 } },
        { { 0.94755491, 0.81470167, 0.01671090 },    { 0.62764932, 0.21320072, 0.74873345 },    { 0.85084667, -0.26353058, 0.45454545 },   { 0.72228181, -0.68993201, 0.04798764 },   { 0.29106212, -0.90313273, -0.31564872 },  { -0.27810111, -0.82169730, -0.49746690 }, { -0.76780688, -0.47673129, -0.42801854 }, { -0.99100423, 0.00000000, -0.13383054 },  { -0.86243936, 0.42640143, 0.27272727 },   { -0.43121968, 0.63960215, 0.63636364 },   { 0.13794355, 0.55816672, 0.81818182 } },
        { { -1.13019715, 1.01135018, 1.24729235 },   { -0.43121968, 0.63960215, 0.63636364 },   { -0.86243936, 0.42640143, 0.27272727 },   { -0.73387449, 0.00000000, 0.67928509 },   { -0.38211227, 0.47673129, 0.79165490 },   { -0.72807815, 0.60849658, 0.31564872 },   { -0.86602170, 0.05032986, 0.49746690 },   { -0.43480202, 0.26353058, 0.86110327 },   { -0.56336689, 0.68993201, 0.45454545 },   { -0.91512911, 0.21320072, 0.34217564 },   { -0.56916323, 0.08143543, 0.81818182 } },
        { { 0.50568646, -0.97324899, 0.59912100 },   { 0.57495957, 0.00000000, 0.81818182 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.56916323, 0.08143543, 0.81818182 },   { -0.91512911, 0.21320072, 0.34217564 },   { -0.90575043, 0.34496601, -0.24620036 },  { -0.54460953, 0.42640143, -0.72220654 },  { 0.03035005, 0.42640143, -0.90402472 },   { 0.59951328, 0.34496601, -0.72220654 },   { 0.94547916, 0.21320072, -0.24620036 },   { 0.93610048, 0.08143543, 0.34217564 } },
        { { 1.85925045, 0.45318346, 0.44014261 },    { 0.93610048, 0.08143543, 0.34217564 },    { 0.94547916, 0.21320072, -0.24620036 },   { 0.72228181, 0.68993201, 0.04798764 },    { 0.85084667, 0.26353058, 0.45454545 },    { 0.99458657, 0.05032986, -0.09090909 },   { 0.77718556, 0.60849658, -0.16035746 },   { 0.76780688, 0.47673129, 0.42801854 },    { 0.99100423, -0.00000000, 0.13383054 },   { 0.86243936, 0.42640143, -0.27272727 },   { 0.71869947, 0.63960215, 0.27272727 } },
        { { -0.45035480, -0.48203859, 1.83681448 },  { -0.43480202, -0.26353058, 0.86110327 },  { 0.05490375, -0.60849658, 0.79165490 },   { 0.40666598, -0.13176529, 0.90402472 },   { -0.08303980, 0.21320072, 0.97347308 } },
        { { 1.33016300, 0.91702741, -1.09489506 },   { 0.59951328, 0.34496601, -0.72220654 },   { 0.37631593, 0.82169730, -0.42801854 },   { 0.72228181, 0.68993201, 0.04798764 },    { 0.94547916, 0.21320072, -0.24620036 } },
        { { -1.94446682, 0.00000000, 0.16768080 },   { -0.99100423, 0.00000000, -0.13383054 },  { -0.86243936, -0.42640143, 0.27272727 },  { -0.73387449, 0.00000000, 0.67928509 },   { -0.86243936, 0.42640143, 0.27272727 } },
        { { -0.95350002, 0.05465340, 0.80605774 },   { -0.03035005, 0.42640143, 0.90402472 },   { -0.15891492, 0.85280287, 0.49746690 },   { -0.14953624, 0.98456815, -0.09090909 },  { -0.00579634, 0.77136744, -0.63636364 },  { 0.21740101, 0.29463614, -0.93055163 },   { 0.43480202, -0.26353058, -0.86110327 },  { 0.56336689, -0.68993201, -0.45454545 },  { 0.55398821, -0.82169730, 0.13383054 },   { 0.41024831, -0.60849658, 0.67928509 },   { 0.18705096, -0.13176529, 0.97347308 } },
        { { 1.09287262, -1.20999754, 1.09427985 },   { 0.41024831, -0.60849658, 0.67928509 },   { 0.55398821, -0.82169730, 0.13383054 },   { 0.90575043, -0.34496601, 0.24620036 },   { 0.54460953, -0.42640143, 0.72220654 },   { 0.41604466, -0.85280287, 0.31564872 },   { 0.85664302, -0.50783686, 0.09090909 },   { 0.71290312, -0.29463614, 0.63636364 },   { 0.36114090, -0.77136744, 0.52399382 },   { 0.72228181, -0.68993201, 0.04798764 },   { 0.85084667, -0.26353058, 0.45454545 } },
        { { 0.48834795, 0.63527861, 0.95907024 },    { -0.43480202, 0.26353058, 0.86110327 },   { -0.21740101, -0.29463614, 0.93055163 },  { 0.00579634, -0.77136744, 0.63636364 },   { 0.14953624, -0.98456815, 0.09090909 },   { 0.15891492, -0.85280287, -0.49746690 },  { 0.03035005, -0.42640143, -0.90402472 },  { -0.18705096, 0.13176529, -0.97347308 },  { -0.41024831, 0.60849658, -0.67928509 },  { -0.55398821, 0.82169730, -0.13383054 },  { -0.56336689, 0.68993201, 0.45454545 } },
        { { -1.23661252, 1.42319826, -0.54882530 },  { -0.55398821, 0.82169730, -0.13383054 },  { -0.41024831, 0.60849658, -0.67928509 },  { -0.85084667, 0.26353058, -0.45454545 },  { -0.72228181, 0.68993201, -0.04798764 },  { -0.36114090, 0.77136744, -0.52399382 },  { -0.71290312, 0.29463614, -0.63636364 },  { -0.85664302, 0.50783686, -0.09090909 },  { -0.41604466, 0.85280287, -0.31564872 },  { -0.54460953, 0.42640143, -0.72220654 },  { -0.90575043, 0.34496601, -0.24620036 } },
        { { -0.76566411, 0.81470167, 0.55847832 },   { -0.08303980, 0.21320072, 0.97347308 },   { 0.35755857, 0.55816672, 0.74873345 },    { 0.71869947, 0.63960215, 0.27272727 },    { 0.86243936, 0.42640143, -0.27272727 },   { 0.73387449, -0.00000000, -0.67928509 },  { 0.38211227, -0.47673129, -0.79165490 },  { -0.05848609, -0.82169730, -0.56691527 }, { -0.41962699, -0.90313273, -0.09090909 }, { -0.56336689, -0.68993201, 0.45454545 },  { -0.43480202, -0.26353058, 0.86110327 } },
        { { 0.44790129, -0.12476966, 1.16004109 },   { 0.76780688, 0.47673129, 0.42801854 },    { 0.27810111, 0.82169730, 0.49746690 },    { -0.29106212, 0.90313273, 0.31564872 },   { -0.72228181, 0.68993201, -0.04798764 },  { -0.85084667, 0.26353058, -0.45454545 },  { -0.62764932, -0.21320072, -0.74873345 }, { -0.13794355, -0.55816672, -0.81818182 }, { 0.43121968, -0.63960215, -0.63636364 },  { 0.86243936, -0.42640143, -0.27272727 },  { 0.99100423, -0.00000000, 0.13383054 } },
        { { 1.56141683, -0.79814947, -0.88365599 },  { 0.86243936, -0.42640143, -0.27272727 },  { 0.43121968, -0.63960215, -0.63636364 },  { 0.56916323, -0.08143543, -0.81818182 },  { 0.91512911, -0.21320072, -0.34217564 },  { 0.56336689, -0.68993201, -0.45454545 },  { 0.43480202, -0.26353058, -0.86110327 },  { 0.86602170, -0.05032986, -0.49746690 },  { 0.72807815, -0.60849658, -0.31564872 },  { 0.38211227, -0.47673129, -0.79165490 },  { 0.73387449, -0.00000000, -0.67928509 } },
        { { -0.75470760, -0.86503153, 1.59312582 },  { -0.43480202, -0.26353058, 0.86110327 },  { -0.56336689, -0.68993201, 0.45454545 },  { 0.00579634, -0.77136744, 0.63636364 },   { -0.21740101, -0.29463614, 0.93055163 },  { -0.64862069, -0.50783686, 0.56691527 },  { -0.15891492, -0.85280287, 0.49746690 },  { -0.03035005, -0.42640143, 0.90402472 },  { -0.59951328, -0.34496601, 0.72220654 },  { -0.37631593, -0.82169730, 0.42801854 },  { 0.05490375, -0.60849658, 0.79165490 } },
        { { 0.62924537, 1.55990965, 0.98984859 },    { 0.41604466, 0.85280287, 0.31564872 },    { -0.15891492, 0.85280287, 0.49746690 },   { -0.03035005, 0.42640143, 0.90402472 },   { 0.54460953, 0.42640143, 0.72220654 } },
        { { -0.64838049, -1.82874752, 0.21060225 },  { -0.41962699, -0.90313273, -0.09090909 }, { 0.14953624, -0.98456815, 0.09090909 },   { 0.00579634, -0.77136744, 0.63636364 },   { -0.56336689, -0.68993201, 0.45454545 } },
        { { 0.91941887, 0.94646696, -1.45422909 },   { 0.59951328, 0.34496601, -0.72220654 },   { 0.03035005, 0.42640143, -0.90402472 },   { 0.15891492, 0.85280287, -0.49746690 },   { 0.64862069, 0.50783686, -0.56691527 },   { 0.21740101, 0.29463614, -0.93055163 },   { -0.00579634, 0.77136744, -0.63636364 },  { 0.56336689, 0.68993201, -0.45454545 },   { 0.43480202, 0.26353058, -0.86110327 },   { -0.05490375, 0.60849658, -0.79165490 },  { 0.37631593, 0.82169730, -0.42801854 } },
        { { 1.65675357, -0.42968152, 0.93787498 },   { 0.71290312, -0.29463614, 0.63636364 },   { 0.85664302, -0.50783686, 0.09090909 },   { 0.99458657, 0.05032986, -0.09090909 },   { 0.85084667, 0.26353058, 0.45454545 } },
        { { -0.75781024, 1.13350821, -1.39640640 },  { -0.54460953, 0.42640143, -0.72220654 },  { -0.41604466, 0.85280287, -0.31564872 },  { 0.15891492, 0.85280287, -0.49746690 },   { 0.03035005, 0.42640143, -0.90402472 } },
        { { -1.91415420, -0.37174803, -0.23179752 }, { -0.99100423, 0.00000000, -0.13383054 },  { -0.76780688, -0.47673129, -0.42801854 }, { -0.77718556, -0.60849658, 0.16035746 },  { -0.99458657, -0.05032986, 0.09090909 },  { -0.85084667, -0.26353058, -0.45454545 }, { -0.72228181, -0.68993201, -0.04798764 }, { -0.94547916, -0.21320072, 0.24620036 },  { -0.93610048, -0.08143543, -0.34217564 }, { -0.71869947, -0.63960215, -0.27272727 }, { -0.86243936, -0.42640143, 0.27272727 } },
        { { -0.31164485, 1.61226672, 1.05477087 },   { 0.05848609, 0.82169730, 0.56691527 },    { -0.28747979, 0.95346259, 0.09090909 },   { -0.72807815, 0.60849658, 0.31564872 },   { -0.38211227, 0.47673129, 0.79165490 } },
        { { -0.86143276, -1.61226672, -0.68381116 }, { -0.27810111, -0.82169730, -0.49746690 }, { -0.28747979, -0.95346259, 0.09090909 },  { -0.77718556, -0.60849658, 0.16035746 },  { -0.76780688, -0.47673129, -0.42801854 } },
        { { 1.37545204, -1.26199341, -0.56971254 },  { 0.56336689, -0.68993201, -0.45454545 },  { 0.91512911, -0.21320072, -0.34217564 },  { 0.90575043, -0.34496601, 0.24620036 },   { 0.55398821, -0.82169730, 0.13383054 } },
        { { 0.48531777, 1.82605185, 0.53470954 },    { 0.41604466, 0.85280287, 0.31564872 },    { 0.07007878, 0.98456815, -0.16035746 },   { -0.29106212, 0.90313273, 0.31564872 },   { 0.27810111, 0.82169730, 0.49746690 },    { 0.28747979, 0.95346259, -0.09090909 },   { -0.28747979, 0.95346259, 0.09090909 },   { 0.05848609, 0.82169730, 0.56691527 },    { 0.41962699, 0.90313273, 0.09090909 },    { -0.14953624, 0.98456815, -0.09090909 },  { -0.15891492, 0.85280287, 0.49746690 } },
        { { 0.01392565, 0.07711189, 1.24729235 },    { 0.71290312, -0.29463614, 0.63636364 },   { 0.85084667, 0.26353058, 0.45454545 },    { 0.72228181, 0.68993201, 0.04798764 },    { 0.37631593, 0.82169730, -0.42801854 },   { -0.05490375, 0.60849658, -0.79165490 },  { -0.40666598, 0.13176529, -0.90402472 },  { -0.54460953, -0.42640143, -0.72220654 }, { -0.41604466, -0.85280287, -0.31564872 }, { -0.07007878, -0.98456815, 0.16035746 },  { 0.36114090, -0.77136744, 0.52399382 } },
        { { -0.13935189, -1.95781714, -0.05870336 }, { -0.07007878, -0.98456815, 0.16035746 },  { -0.41604466, -0.85280287, -0.31564872 }, { 0.15891492, -0.85280287, -0.49746690 },  { 0.14953624, -0.98456815, 0.09090909 },   { -0.41962699, -0.90313273, -0.09090909 }, { -0.05848609, -0.82169730, -0.56691527 }, { 0.28747979, -0.95346259, -0.09090909 },  { -0.28747979, -0.95346259, 0.09090909 },  { -0.27810111, -0.82169730, -0.49746690 }, { 0.29106212, -0.90313273, -0.31564872 } },
        { { -0.76077046, 0.35027330, -1.76284003 },  { -0.18705096, 0.13176529, -0.97347308 },  { -0.62764932, -0.21320072, -0.74873345 }, { -0.85084667, 0.26353058, -0.45454545 },  { -0.41024831, 0.60849658, -0.67928509 } },
        { { -1.02152376, 0.37874366, -0.61230778 },  { -0.72807815, 0.60849658, 0.31564872 },   { -0.28747979, 0.95346259, 0.09090909 },   { 0.28747979, 0.95346259, -0.09090909 },   { 0.77718556, 0.60849658, -0.16035746 },   { 0.99458657, 0.05032986, -0.09090909 },   { 0.85664302, -0.50783686, 0.09090909 },   { 0.41604466, -0.85280287, 0.31564872 },   { -0.15891492, -0.85280287, 0.49746690 },  { -0.64862069, -0.50783686, 0.56691527 },  { -0.86602170, 0.05032986, 0.49746690 } },
        { { -0.56319741, 0.73758978, 0.83704741 },   { -0.85664302, 0.50783686, -0.09090909 },  { -0.99458657, -0.05032986, 0.09090909 },  { -0.77718556, -0.60849658, 0.16035746 },  { -0.28747979, -0.95346259, 0.09090909 },  { 0.28747979, -0.95346259, -0.09090909 },  { 0.72807815, -0.60849658, -0.31564872 },  { 0.86602170, -0.05032986, -0.49746690 },  { 0.64862069, 0.50783686, -0.56691527 },   { 0.15891492, 0.85280287, -0.49746690 },   { -0.41604466, 0.85280287, -0.31564872 } },
        { { 1.24358700, 0.05465340, 0.11127782 },    { 0.54460953, 0.42640143, 0.72220654 },    { 0.40666598, -0.13176529, 0.90402472 },   { 0.05490375, -0.60849658, 0.79165490 },   { -0.37631593, -0.82169730, 0.42801854 },  { -0.72228181, -0.68993201, -0.04798764 }, { -0.85084667, -0.26353058, -0.45454545 }, { -0.71290312, 0.29463614, -0.63636364 },  { -0.36114090, 0.77136744, -0.52399382 },  { 0.07007878, 0.98456815, -0.16035746 },   { 0.41604466, 0.85280287, 0.31564872 } },
        { { 0.30051204, -0.12476966, 1.20664967 },   { -0.38211227, 0.47673129, 0.79165490 },   { -0.73387449, 0.00000000, 0.67928509 },   { -0.86243936, -0.42640143, 0.27272727 },  { -0.71869947, -0.63960215, -0.27272727 }, { -0.35755857, -0.55816672, -0.74873345 }, { 0.08303980, -0.21320072, -0.97347308 },  { 0.43480202, 0.26353058, -0.86110327 },   { 0.56336689, 0.68993201, -0.45454545 },   { 0.41962699, 0.90313273, 0.09090909 },    { 0.05848609, 0.82169730, 0.56691527 } },
        { { 0.10042210, -0.91172011, -1.72271585 },  { -0.13794355, -0.55816672, -0.81818182 }, { -0.00000000, -0.00000000, -1.00000000 }, { 0.56916323, -0.08143543, -0.81818182 },  { 0.43121968, -0.63960215, -0.63636364 } },
        { { 0.03892306, 0.54684756, 1.12308553 },    { -0.03035005, -0.42640143, 0.90402472 },  { 0.54460953, -0.42640143, 0.72220654 },   { 0.90575043, -0.34496601, 0.24620036 },   { 0.91512911, -0.21320072, -0.34217564 },  { 0.56916323, -0.08143543, -0.81818182 },  { -0.00000000, -0.00000000, -1.00000000 }, { -0.57495957, 0.00000000, -0.81818182 },  { -0.93610048, -0.08143543, -0.34217564 }, { -0.94547916, -0.21320072, 0.24620036 },  { -0.59951328, -0.34496601, 0.72220654 } },
        { { -0.72165969, 1.69698223, -0.63916091 },  { -0.36114090, 0.77136744, -0.52399382 },  { -0.72228181, 0.68993201, -0.04798764 },  { -0.29106212, 0.90313273, 0.31564872 },   { 0.07007878, 0.98456815, -0.16035746 } },
        { { -0.21040582, -0.44295364, -1.90142959 }, { 0.08303980, -0.21320072, -0.97347308 },  { -0.35755857, -0.55816672, -0.74873345 }, { -0.57495957, 0.00000000, -0.81818182 },  { -0.00000000, -0.00000000, -1.00000000 }, { -0.13794355, -0.55816672, -0.81818182 }, { -0.62764932, -0.21320072, -0.74873345 }, { -0.18705096, 0.13176529, -0.97347308 },  { 0.03035005, -0.42640143, -0.90402472 },  { -0.54460953, -0.42640143, -0.72220654 }, { -0.40666598, 0.13176529, -0.90402472 } },
        { { 1.46490613, 0.08471552, -1.28683385 },   { 0.86602170, -0.05032986, -0.49746690 },  { 0.43480202, -0.26353058, -0.86110327 },  { 0.21740101, 0.29463614, -0.93055163 },   { 0.64862069, 0.50783686, -0.56691527 } },
        { { 0.79212039, 1.61554680, -0.75605680 },   { 0.56336689, 0.68993201, -0.45454545 },   { -0.00579634, 0.77136744, -0.63636364 },  { -0.14953624, 0.98456815, -0.09090909 },  { 0.41962699, 0.90313273, 0.09090909 } },
        { { -1.80049346, 0.64288224, -0.39242044 },  { -0.85664302, 0.50783686, -0.09090909 },  { -0.71290312, 0.29463614, -0.63636364 },  { -0.85084667, -0.26353058, -0.45454545 }, { -0.99458657, -0.05032986, 0.09090909 } },
        { { 0.18285067, -1.13350821, 1.57822458 },   { -0.03035005, -0.42640143, 0.90402472 },  { -0.15891492, -0.85280287, 0.49746690 },  { 0.41604466, -0.85280287, 0.31564872 },   { 0.54460953, -0.42640143, 0.72220654 } },
        { { -0.75781024, -1.13350821, -1.39640640 }, { -0.54460953, -0.42640143, -0.72220654 }, { 0.03035005, -0.42640143, -0.90402472 },  { 0.15891492, -0.85280287, -0.49746690 },  { -0.41604466, -0.85280287, -0.31564872 } },
        { { -0.10042210, 0.91172011, 1.72271585 },   { 0.13794355, 0.55816672, 0.81818182 },    { -0.43121968, 0.63960215, 0.63636364 },   { -0.56916323, 0.08143543, 0.81818182 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.76077046, -0.35027330, 1.76284003 },   { 0.18705096, -0.13176529, 0.97347308 },   { 0.41024831, -0.60849658, 0.67928509 },   { 0.85084667, -0.26353058, 0.45454545 },   { 0.62764932, 0.21320072, 0.74873345 } },
        { { -1.37545204, 1.26199341, 0.56971254 },   { -0.56336689, 0.68993201, 0.45454545 },   { -0.55398821, 0.82169730, -0.13383054 },  { -0.90575043, 0.34496601, -0.24620036 },  { -0.91512911, 0.21320072, 0.34217564 } },
        { { 1.94446682, -0.00000000, -0.16768080 },  { 0.99100423, -0.00000000, 0.13383054 },   { 0.86243936, -0.42640143, -0.27272727 },  { 0.73387449, -0.00000000, -0.67928509 },  { 0.86243936, 0.42640143, -0.27272727 } },
        { { 0.72165969, -1.69698223, 0.63916091 },   { 0.36114090, -0.77136744, 0.52399382 },   { -0.07007878, -0.98456815, 0.16035746 },  { 0.29106212, -0.90313273, -0.31564872 },  { 0.72228181, -0.68993201, 0.04798764 } },
        { { -1.46490613, -0.08471552, 1.28683385 },  { -0.86602170, 0.05032986, 0.49746690 },   { -0.64862069, -0.50783686, 0.56691527 },  { -0.21740101, -0.29463614, 0.93055163 },  { -0.43480202, 0.26353058, 0.86110327 } },
        { { 1.36051721, 1.39906600, 0.02598680 },    { 0.77718556, 0.60849658, -0.16035746 },   { 0.28747979, 0.95346259, -0.09090909 },   { 0.27810111, 0.82169730, 0.49746690 },    { 0.76780688, 0.47673129, 0.42801854 } },
        { { 1.09820909, -1.39906600, -0.80350433 },  { 0.72807815, -0.60849658, -0.31564872 },  { 0.28747979, -0.95346259, -0.09090909 },  { -0.05848609, -0.82169730, -0.56691527 }, { 0.38211227, -0.47673129, -0.79165490 } },
        { { -1.33016300, -0.91702741, 1.09489506 },  { -0.59951328, -0.34496601, 0.72220654 },  { -0.94547916, -0.21320072, 0.24620036 },  { -0.72228181, -0.68993201, -0.04798764 }, { -0.37631593, -0.82169730, 0.42801854 } },
        { { 0.45035480, 0.48203859, -1.83681448 },   { 0.43480202, 0.26353058, -0.86110327 },   { 0.08303980, -0.21320072, -0.97347308 },  { -0.40666598, 0.13176529, -0.90402472 },  { -0.05490375, 0.60849658, -0.79165490 } },
        { { -1.65119742, -0.43498882, -0.94519833 }, { -0.93610048, -0.08143543, -0.34217564 }, { -0.57495957, 0.00000000, -0.81818182 },  { -0.35755857, -0.55816672, -0.74873345 }, { -0.71869947, -0.63960215, -0.27272727 } }
    },
    ["五角星反棱柱"] = {
        { { 1.54644823, 0.67871595, 0.31548744 },    { 0.98705901, 0.00000000, -0.16035746 },   { -0.18851150, 0.96889055, -0.16035746 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.70394019, -0.38196601, 1.59880729 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.53803103, -0.82753133, -0.16035746 },  { 0.65453754, 0.51144249, 0.55678289 },    { -0.07200498, -0.82753133, 0.55678289 }, { 0.98705901, 0.00000000, -0.16035746 } },
        { { -0.77305689, 0.41946952, 1.47584489 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.18851150, 0.96889055, -0.16035746 },  { -0.91505402, -0.37008326, -0.16035746 } },
        { { -0.26410776, -0.83893905, 1.47584489 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.91505402, -0.37008326, -0.16035746 }, { 0.53803103, -0.82753133, -0.16035746 } },
        { { 1.41439435, -0.83893905, -0.49735268 },  { 0.98705901, 0.00000000, -0.16035746 },   { -0.07200498, -0.82753133, 0.55678289 },  { -0.30501801, -0.37008326, -0.87749780 } },
        { { -1.61899422, 0.01188275, -0.75916475 },  { -0.91505402, -0.37008326, -0.16035746 }, { -0.18851150, 0.96889055, -0.16035746 },  { -0.30501801, -0.37008326, -0.87749780 }, { -0.84304904, 0.45744807, 0.28285965 },  { 0.14400997, 0.45744807, -0.87749780 } },
        { { 1.47431550, -0.72850800, -0.49735268 },  { 0.53803103, -0.82753133, -0.16035746 },  { 0.14400997, 0.45744807, -0.87749780 },   { 0.65453754, 0.51144249, 0.55678289 } },
        { { -0.25449896, -0.72850800, 1.53499060 },  { -0.07200498, -0.82753133, 0.55678289 },  { 0.65453754, 0.51144249, 0.55678289 },    { -0.84304904, 0.45744807, 0.28285965 } },
        { { 1.33278056, 0.41946952, -0.99971550 },   { 0.98705901, 0.00000000, -0.16035746 },   { -0.30501801, -0.37008326, -0.87749780 }, { -0.18851150, 0.96889055, -0.16035746 } },
        { { -1.07828160, -0.88857611, -0.99971550 }, { -0.91505402, -0.37008326, -0.16035746 }, { 0.14400997, 0.45744807, -0.87749780 },   { 0.53803103, -0.82753133, -0.16035746 } },
        { { -0.92667566, -1.34602417, 0.53026496 },  { -0.07200498, -0.82753133, 0.55678289 },  { -0.84304904, 0.45744807, 0.28285965 },   { -0.30501801, -0.37008326, -0.87749780 } },
        { { -0.87422273, 1.45661022, 0.25634173 },   { -0.84304904, 0.45744807, 0.28285965 },   { 0.65453754, 0.51144249, 0.55678289 },    { 0.14400997, 0.45744807, -0.87749780 } }
    },
    ["反扭棱小星形十二面体"] = {
        { { 1.48369835, 0.41873313, 1.04572691 },    { 0.95053894, 0.00000000, 0.31060541 },    { 0.22527188, 0.92345918, 0.31060541 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.03477338, -0.99824447, 1.04794563 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.94823488, -0.06614291, 0.31060541 },  { -0.58373733, -0.10702147, -0.80485846 }, { 0.58976943, -0.06614291, -0.80485846 },  { 0.95053894, 0.00000000, 0.31060541 } },
        { { -0.36416272, -0.49847113, 0.21329037 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.22527188, 0.92345918, 0.31060541 },    { 0.67203416, -0.07536893, 0.73667470 },   { -0.27611428, 0.61730972, 0.73667470 },   { 0.81125984, 0.49536023, 0.31060541 } },
        { { 0.23682046, 0.63522631, 1.73512149 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.81125984, 0.49536023, 0.31060541 },    { -0.28898440, 0.90554530, 0.31060541 } },
        { { -0.56100445, 0.38061844, 1.73512149 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.28898440, 0.90554530, 0.31060541 },   { -0.94823488, -0.06614291, 0.31060541 } },
        { { 1.82355156, 0.38061844, 0.00568156 },    { 0.95053894, 0.00000000, 0.31060541 },    { 0.58976943, -0.06614291, -0.80485846 },  { 0.38500266, 0.90554530, -0.17821520 } },
        { { 0.07913042, -0.47192273, 0.44453127 },   { 0.95053894, 0.00000000, 0.31060541 },    { 0.38500266, 0.90554530, -0.17821520 },   { 0.90684049, -0.12194949, -0.40344596 },  { 0.62802542, 0.63502671, 0.44980568 },    { 0.55731985, 0.43770828, -0.70555372 } },
        { { -0.57312653, 1.32196726, -0.14078278 },  { 0.22527188, 0.92345918, 0.31060541 },    { 0.55731985, 0.43770828, -0.70555372 },   { 0.06626947, -0.62653575, -0.77657022 },  { -0.56926432, -0.79852383, 0.19569829 },  { -0.47099543, 0.15942572, 0.86760979 } },
        { { 0.41857807, 1.38030701, 1.17889268 },    { 0.22527188, 0.92345918, 0.31060541 },    { -0.47099543, 0.15942572, 0.86760979 },   { 0.67203416, -0.07536893, 0.73667470 } },
        { { 1.18771356, 0.81840792, 1.17889268 },    { 0.81125984, 0.49536023, 0.31060541 },    { -0.27611428, 0.61730972, 0.73667470 },   { 0.29507212, -0.40023206, 0.86760979 } },
        { { 1.67589422, 0.27902775, 0.76404520 },    { 0.81125984, 0.49536023, 0.31060541 },    { 0.29507212, -0.40023206, 0.86760979 },   { 0.80050200, -0.57222014, -0.17821520 } },
        { { -0.13607817, 1.31568747, -0.58850697 },  { -0.28898440, 0.90554530, 0.31060541 },   { 0.81125984, 0.49536023, 0.31060541 },    { 0.80050200, -0.57222014, -0.17821520 },  { -0.30639094, -0.82183602, -0.48032296 }, { -0.97973057, 0.09147325, -0.17821520 } },
        { { -1.08421786, 1.30803270, 0.76404520 },   { -0.28898440, 0.90554530, 0.31060541 },   { -0.97973057, 0.09147325, -0.17821520 },  { -0.48506465, -0.10938713, 0.86760979 } },
        { { -0.28040017, -0.51924129, -0.27990170 }, { -0.94823488, -0.06614291, 0.31060541 },  { -0.28898440, 0.90554530, 0.31060541 },   { -0.48506465, -0.10938713, 0.86760979 },  { -0.82705062, 0.56111983, -0.03364222 },  { -0.07762544, 0.49114921, 0.86760979 } },
        { { -1.61612530, 0.52403906, 0.76404520 },   { -0.94823488, -0.06614291, 0.31060541 },  { -0.07762544, 0.49114921, 0.86760979 },   { -0.44708147, 0.87656004, -0.17821520 } },
        { { -1.84561656, 0.25280467, 0.00568156 },   { -0.94823488, -0.06614291, 0.31060541 },  { -0.44708147, 0.87656004, -0.17821520 },  { -0.58373733, -0.10702147, -0.80485846 } },
        { { 0.57865904, 0.25280467, -1.75256569 },   { 0.58976943, -0.06614291, -0.80485846 },  { -0.58373733, -0.10702147, -0.80485846 }, { -0.03053456, 0.87656004, -0.48032296 } },
        { { 0.43686320, -0.47628508, 0.09425393 },   { 0.58976943, -0.06614291, -0.80485846 },  { -0.03053456, 0.87656004, -0.48032296 },  { -0.10514002, -0.18475606, -0.97714419 }, { 0.63587814, 0.58978651, -0.49780605 },   { -0.48850897, 0.39786640, -0.77657022 } },
        { { -0.28283205, 1.35864368, 0.41229191 },   { 0.38500266, 0.90554530, -0.17821520 },   { -0.48850897, 0.39786640, -0.77657022 },  { -0.73116802, -0.62962840, -0.26260505 }, { -0.00762793, -0.75697620, 0.65339792 },  { 0.68220349, 0.19181332, 0.70555372 } },
        { { 1.28011395, 1.34783461, -0.12203739 },   { 0.38500266, 0.90554530, -0.17821520 },   { 0.68220349, 0.19181332, 0.70555372 },    { 0.90684049, -0.12194949, -0.40344596 } },
        { { 1.50628800, 0.73377752, -0.81419286 },   { 0.55731985, 0.43770828, -0.70555372 },   { 0.62802542, 0.63502671, 0.44980568 },    { 0.90747537, -0.41979440, 0.01615913 } },
        { { 1.25156550, 0.16173491, -1.37028049 },   { 0.55731985, 0.43770828, -0.70555372 },   { 0.90747537, -0.41979440, 0.01615913 },   { 0.06626947, -0.62653575, -0.77657022 } },
        { { -0.73553882, -0.37601503, 1.66968210 },  { -0.47099543, 0.15942572, 0.86760979 },   { -0.56926432, -0.79852383, 0.19569829 },  { 0.45684517, -0.54174390, 0.70555372 } },
        { { -0.31808920, 0.56956789, -0.03150260 },  { -0.47099543, 0.15942572, 0.86760979 },   { 0.45684517, -0.54174390, 0.70555372 },   { -0.70341902, -0.45027065, 0.54996184 },  { 0.24608727, 0.10289214, 0.96377086 },    { -0.12998200, -0.88361730, 0.44980568 } },
        { { 1.33986887, -0.52846731, 0.14616758 },   { 0.67203416, -0.07536893, 0.73667470 },   { -0.12998200, -0.88361730, 0.44980568 },  { -0.70811724, -0.50075854, -0.49780605 }, { -0.26340832, 0.54410955, -0.79659328 },  { 0.58957216, 0.80701479, -0.03364222 } },
        { { -0.37133713, 1.60345317, 0.87251915 },   { -0.27611428, 0.61730972, 0.73667470 },   { 0.58957216, 0.80701479, -0.03364222 },   { -0.52345898, 0.75048121, -0.40344596 } },
        { { -0.57633639, -0.87215479, 1.00153564 },  { 0.29507212, -0.40023206, 0.86760979 },   { -0.27611428, 0.61730972, 0.73667470 },   { -0.52345898, 0.75048121, -0.40344596 },  { -0.10514002, -0.18475606, -0.97714419 }, { 0.40074002, -0.89593597, -0.19158854 } },
        { { 1.06156151, -0.94918857, 1.20098759 },   { 0.29507212, -0.40023206, 0.86760979 },   { 0.40074002, -0.89593597, -0.19158854 },  { 0.99457633, 0.08551884, 0.05919833 } },
        { { 1.46936086, -1.08795485, 0.35717768 },   { 0.80050200, -0.57222014, -0.17821520 },  { 0.68220349, 0.19181332, 0.70555372 },    { -0.00762793, -0.75697620, 0.65339792 } },
        { { 1.02109281, -1.54758380, -0.18054599 },  { 0.80050200, -0.57222014, -0.17821520 },  { -0.00762793, -0.75697620, 0.65339792 },  { -0.30639094, -0.82183602, -0.48032296 } },
        { { -1.78499450, -0.50143869, -0.18054599 }, { -0.97973057, 0.09147325, -0.17821520 },  { -0.30639094, -0.82183602, -0.48032296 }, { -0.48977897, -0.57722415, 0.65339792 } },
        { { -0.10832205, 0.56339598, -0.31214105 },  { -0.97973057, 0.09147325, -0.17821520 },  { -0.48977897, -0.57722415, 0.65339792 },  { -0.70811724, -0.50075854, -0.49780605 }, { -0.84479009, 0.04421490, 0.53326798 },   { -0.40531050, -0.91403626, 0.01615913 } },
        { { 0.31333375, -0.50789521, 1.31899798 },   { -0.48506465, -0.10938713, 0.86760979 },  { -0.40531050, -0.91403626, 0.01615913 },  { 0.28747025, -0.48192318, -0.82771426 },  { 0.63587814, 0.58978651, -0.49780605 },   { 0.15842532, 0.82002646, 0.54996184 } },
        { { -1.00819358, 0.46727908, 1.49513844 },   { -0.48506465, -0.10938713, 0.86760979 },  { 0.15842532, 0.82002646, 0.54996184 },    { -0.82705062, 0.56111983, -0.03364222 } },
        { { -0.80679974, 0.76411924, 1.49513844 },   { -0.07762544, 0.49114921, 0.86760979 },   { -0.82705062, 0.56111983, -0.03364222 },  { -0.70341902, -0.45027065, 0.54996184 } },
        { { 0.42432704, 1.34848277, -0.31214105 },   { -0.44708147, 0.87656004, -0.17821520 },  { -0.07762544, 0.49114921, 0.86760979 },   { 0.45684517, -0.54174390, 0.70555372 },   { 0.41771014, -0.79469612, -0.44042743 },  { -0.14094725, 0.08186392, -0.98662666 } },
        { { -1.15146093, 1.23089234, -0.79327472 },  { -0.44708147, 0.87656004, -0.17821520 },  { -0.14094725, 0.08186392, -0.98662666 },  { -0.96538471, -0.17699209, -0.19158854 } },
        { { 0.21466107, -0.50552955, -0.35347027 },  { -0.58373733, -0.10702147, -0.80485846 }, { -0.44708147, 0.87656004, -0.17821520 },  { -0.96538471, -0.17699209, -0.19158854 }, { -0.26340832, 0.54410955, -0.79659328 },  { -0.88092674, 0.43089471, 0.19569829 } },
        { { 0.33362816, 1.37503117, 0.30638668 },    { -0.03053456, 0.87656004, -0.48032296 },  { -0.88092674, 0.43089471, 0.19569829 },   { -0.48977897, -0.57722415, 0.65339792 },  { 0.60235583, -0.75461054, 0.26025060 },   { 0.88618449, 0.14387750, -0.44042743 } },
        { { 0.30977649, 1.25549127, -1.34090387 },   { -0.03053456, 0.87656004, -0.48032296 },  { 0.88618449, 0.14387750, -0.44042743 },   { -0.10514002, -0.18475606, -0.97714419 } },
        { { -0.29133548, 0.62718438, -1.72974171 },  { -0.48850897, 0.39786640, -0.77657022 },  { 0.63587814, 0.58978651, -0.49780605 },   { 0.28747025, -0.48192318, -0.82771426 } },
        { { -0.91120860, 0.07425314, -1.62309222 },  { -0.48850897, 0.39786640, -0.77657022 },  { 0.28747025, -0.48192318, -0.82771426 },  { -0.73116802, -0.62962840, -0.26260505 } },
        { { -0.11619491, 0.59032141, 0.25416553 },   { 0.68220349, 0.19181332, 0.70555372 },    { 0.80050200, -0.57222014, -0.17821520 },  { 0.29507212, -0.40023206, 0.86760979 },   { 0.99457633, 0.08551884, 0.05919833 },    { 0.36818462, -0.87243071, 0.32141056 } },
        { { 0.54267777, -0.62042062, -1.19015559 },  { 0.90684049, -0.12194949, -0.40344596 },  { 0.36818462, -0.87243071, 0.32141056 },   { -0.70341902, -0.45027065, 0.54996184 },  { -0.82705062, 0.56111983, -0.03364222 },  { 0.16814449, 0.76403346, -0.62288065 } },
        { { 0.74895970, 1.62540584, 0.51706694 },    { 0.62802542, 0.63502671, 0.44980568 },    { 0.16814449, 0.76403346, -0.62288065 },   { -0.52946576, 0.78508679, 0.32141056 } },
        { { 0.75456914, -0.82993657, 0.91527152 },   { 0.90747537, -0.41979440, 0.01615913 },   { 0.62802542, 0.63502671, 0.44980568 },    { -0.52946576, 0.78508679, 0.32141056 },   { -0.96538471, -0.17699209, -0.19158854 }, { -0.07730625, -0.92164962, -0.38024430 } },
        { { 1.44999783, -1.02075615, -0.57079432 },  { 0.90747537, -0.41979440, 0.01615913 },   { -0.07730625, -0.92164962, -0.38024430 }, { 0.36629065, 0.01610432, -0.93036112 } },
        { { 0.77128209, -1.18756265, -1.21039740 },  { 0.06626947, -0.62653575, -0.77657022 },  { 0.88618449, 0.14387750, -0.44042743 },   { 0.60235583, -0.75461054, 0.26025060 } },
        { { -0.60403771, 0.19972064, 0.14775267 },   { -0.56926432, -0.79852383, 0.19569829 },  { 0.60235583, -0.75461054, 0.26025060 },   { -0.30639094, -0.82183602, -0.48032296 }, { -0.00762793, -0.75697620, 0.65339792 },  { 0.41771014, -0.79469612, -0.44042743 } },
        { { -0.46039669, -1.21758035, 1.33258244 },  { -0.12998200, -0.88361730, 0.44980568 },  { 0.24608727, 0.10289214, 0.96377086 },    { -0.84479009, 0.04421490, 0.53326798 } },
        { { -0.89307098, -1.49129959, 0.66984532 },  { -0.12998200, -0.88361730, 0.44980568 },  { -0.84479009, 0.04421490, 0.53326798 },   { -0.70811724, -0.50075854, -0.49780605 } },
        { { -1.32153134, -1.31272060, -0.02371766 }, { -0.40531050, -0.91403626, 0.01615913 },  { -0.84479009, 0.04421490, 0.53326798 },   { -0.77050032, -0.00942292, -0.63736996 } },
        { { 1.73640934, 0.61720748, 0.27236099 },    { 0.95053894, 0.00000000, 0.31060541 },    { 0.55731985, 0.43770828, -0.70555372 },   { 0.22527188, 0.92345918, 0.31060541 } },
        { { 0.81026048, 0.49488399, -1.60275100 },   { 0.58976943, -0.06614291, -0.80485846 },  { -0.48850897, 0.39786640, -0.77657022 },  { 0.38500266, 0.90554530, -0.17821520 } },
        { { -0.43877548, -0.20312683, 1.79901600 },  { -0.47099543, 0.15942572, 0.86760979 },   { -0.12998200, -0.88361730, 0.44980568 },  { 0.67203416, -0.07536893, 0.73667470 } },
        { { 1.11889546, 0.53630120, 1.38949522 },    { 0.67203416, -0.07536893, 0.73667470 },   { 0.58957216, 0.80701479, -0.03364222 },   { -0.27611428, 0.61730972, 0.73667470 } },
        { { -1.82771090, -0.33111002, 0.14171093 },  { -0.97973057, 0.09147325, -0.17821520 },  { -0.40531050, -0.91403626, 0.01615913 },  { -0.48506465, -0.10938713, 0.86760979 } },
        { { -1.26171988, 0.43730274, -1.29887345 },  { -0.58373733, -0.10702147, -0.80485846 }, { -0.88092674, 0.43089471, 0.19569829 },   { -0.03053456, 0.87656004, -0.48032296 } },
        { { 1.56968881, -0.17210243, 0.98828173 },   { 0.68220349, 0.19181332, 0.70555372 },    { 0.36818462, -0.87243071, 0.32141056 },   { 0.90684049, -0.12194949, -0.40344596 } },
        { { 1.67905317, 0.45714330, -0.66486349 },   { 0.90684049, -0.12194949, -0.40344596 },  { 0.16814449, 0.76403346, -0.62288065 },   { 0.62802542, 0.63502671, 0.44980568 } },
        { { 0.23964066, 0.03330398, 0.60666625 },    { 0.90747537, -0.41979440, 0.01615913 },   { 0.36629065, 0.01610432, -0.93036112 },   { 0.40074002, -0.89593597, -0.19158854 },  { 0.88618449, 0.14387750, -0.44042743 },   { 0.06626947, -0.62653575, -0.77657022 } },
        { { 0.11132370, -1.61488491, -0.92195269 },  { 0.06626947, -0.62653575, -0.77657022 },  { 0.60235583, -0.75461054, 0.26025060 },   { -0.56926432, -0.79852383, 0.19569829 } },
        { { -0.43083325, -1.76660138, 0.40465449 },  { -0.56926432, -0.79852383, 0.19569829 },  { 0.41771014, -0.79469612, -0.44042743 },  { 0.45684517, -0.54174390, 0.70555372 } },
        { { -0.35559349, 1.51275267, -1.02731475 },  { -0.26340832, 0.54410955, -0.79659328 },  { -0.52946576, 0.78508679, 0.32141056 },   { 0.58957216, 0.80701479, -0.03364222 } },
        { { 0.62434554, -0.19122968, 0.01430341 },   { 0.58957216, 0.80701479, -0.03364222 },   { -0.52946576, 0.78508679, 0.32141056 },   { 0.16814449, 0.76403346, -0.62288065 },   { 0.15842532, 0.82002646, 0.54996184 },    { -0.52345898, 0.75048121, -0.40344596 } },
        { { 0.43072809, -0.60954504, -1.70680144 },  { -0.10514002, -0.18475606, -0.97714419 }, { 0.88618449, 0.14387750, -0.44042743 },   { 0.40074002, -0.89593597, -0.19158854 } },
        { { 1.19952273, -1.25610901, -0.67348228 },  { 0.40074002, -0.89593597, -0.19158854 },  { 0.36629065, 0.01610432, -0.93036112 },   { 0.99457633, 0.08551884, 0.05919833 } },
        { { -0.39427396, -1.79839601, -0.28383590 }, { -0.30639094, -0.82183602, -0.48032296 }, { 0.60235583, -0.75461054, 0.26025060 },   { -0.48977897, -0.57722415, 0.65339792 } },
        { { 0.75868980, 1.56934985, -0.65709499 },   { 0.63587814, 0.58978651, -0.49780605 },   { -0.52345898, 0.75048121, -0.40344596 },  { 0.15842532, 0.82002646, 0.54996184 } },
        { { -0.06851260, 1.79273631, 0.50164283 },   { 0.15842532, 0.82002646, 0.54996184 },    { 0.16814449, 0.76403346, -0.62288065 },   { -0.82705062, 0.56111983, -0.03364222 } },
        { { 0.21166477, -1.40342116, -1.20658612 },  { 0.41771014, -0.79469612, -0.44042743 },  { -0.73116802, -0.62962840, -0.26260505 }, { -0.14094725, 0.08186392, -0.98662666 } },
        { { -0.67765591, -0.37918358, -1.69329421 }, { -0.14094725, 0.08186392, -0.98662666 },  { -0.07730625, -0.92164962, -0.38024430 }, { -0.96538471, -0.17699209, -0.19158854 } },
        { { -1.10338389, 0.75915143, -1.29478804 },  { -0.26340832, 0.54410955, -0.79659328 },  { -0.70811724, -0.50075854, -0.49780605 }, { -0.88092674, 0.43089471, 0.19569829 } },
        { { -0.10183937, 0.33919890, -1.82888377 },  { -0.10514002, -0.18475606, -0.97714419 }, { -0.52345898, 0.75048121, -0.40344596 },  { 0.63587814, 0.58978651, -0.49780605 } },
        { { 0.65163296, 0.01654795, -0.04100463 },   { 0.28747025, -0.48192318, -0.82771426 },  { -0.77050032, -0.00942292, -0.63736996 }, { -0.07730625, -0.92164962, -0.38024430 }, { -0.14094725, 0.08186392, -0.98662666 },  { -0.73116802, -0.62962840, -0.26260505 } },
        { { 1.72409213, -0.22464292, 0.66879359 },   { 0.99457633, 0.08551884, 0.05919833 },    { 0.24608727, 0.10289214, 0.96377086 },    { 0.36818462, -0.87243071, 0.32141056 } },
        { { -0.29564473, -1.33653261, -1.26353384 }, { -0.07730625, -0.92164962, -0.38024430 }, { -0.77050032, -0.00942292, -0.63736996 }, { 0.36629065, 0.01610432, -0.93036112 } },
        { { -0.15322101, -1.74606473, 0.63089164 },  { -0.00762793, -0.75697620, 0.65339792 },  { -0.73116802, -0.62962840, -0.26260505 }, { 0.41771014, -0.79469612, -0.44042743 } },
        { { -0.74384188, -1.00338068, 1.38208880 },  { -0.70341902, -0.45027065, 0.54996184 },  { 0.36818462, -0.87243071, 0.32141056 },   { 0.24608727, 0.10289214, 0.96377086 } },
        { { 0.21131389, 1.10113661, 0.91582523 },    { 0.24608727, 0.10289214, 0.96377086 },    { 0.99457633, 0.08551884, 0.05919833 },    { 0.36629065, 0.01610432, -0.93036112 },   { -0.77050032, -0.00942292, -0.63736996 }, { -0.84479009, 0.04421490, 0.53326798 } },
        { { -0.85042388, -0.67738292, 1.51267134 },  { -0.70341902, -0.45027065, 0.54996184 },  { 0.45684517, -0.54174390, 0.70555372 },   { -0.07762544, 0.49114921, 0.86760979 } },
        { { -1.17330928, -0.64667920, -1.29437024 }, { -0.77050032, -0.00942292, -0.63736996 }, { 0.28747025, -0.48192318, -0.82771426 },  { -0.40531050, -0.91403626, 0.01615913 } },
        { { -1.65073827, -0.79417397, -0.33851711 }, { -0.70811724, -0.50075854, -0.49780605 }, { -0.48977897, -0.57722415, 0.65339792 },  { -0.88092674, 0.43089471, 0.19569829 } },
        { { -1.32673024, 1.30754204, 0.01906994 },   { -0.52946576, 0.78508679, 0.32141056 },   { -0.26340832, 0.54410955, -0.79659328 },  { -0.96538471, -0.17699209, -0.19158854 } }
    },
    ["小斜方截半二十面体"] = {
        { { 0.65439527, 0.22975292, 1.84825660 },    { 0.43646635, 0.00000000, 0.89972058 },    { 0.41342686, 0.43585784, 0.79944116 },    { -0.02303949, 0.43585784, 0.89972058 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.22069257, -0.51893890, 1.46208211 },   { 0.54118279, -0.40406244, 0.73746507 },   { 0.85261266, -0.21792892, 0.47493015 },   { 0.74789622, 0.18613352, 0.63718565 },    { 0.43646635, 0.00000000, 0.89972058 } },
        { { 0.57176149, 1.14296462, 1.48859292 },    { 0.41342686, 0.43585784, 0.79944116 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.08607710, 0.92316172, 0.37465073 },    { -0.22535277, 0.73702820, 0.63718565 },  { -0.02303949, 0.43585784, 0.89972058 } },
        { { -0.34993287, 0.92248234, 1.70986706 },   { -0.02303949, 0.43585784, 0.89972058 },   { -0.22535277, 0.73702820, 0.63718565 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.39478752, 0.18613352, 0.89972058 } },
        { { -0.96698848, -0.64718658, 1.60563805 },  { -0.55982213, -0.21792892, 0.79944116 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.16503460, -0.40406244, 0.89972058 } },
        { { 0.98781110, 0.21462883, 1.70591747 },    { 0.43646635, 0.00000000, 0.89972058 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.41342686, 0.43585784, 0.79944116 } },
        { { 0.64889455, -0.31622777, 1.82431469 },   { 0.43646635, 0.00000000, 0.89972058 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.16503460, -0.40406244, 0.89972058 },  { 0.16943475, -0.65378676, 0.73746507 },  { 0.54118279, -0.40406244, 0.73746507 } },
        { { -1.10926639, 0.30692178, 1.58887234 },   { -0.39478752, 0.18613352, 0.89972058 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.86413240, -0.16648288, 0.47493015 }, { -0.55982213, -0.21792892, 0.79944116 } },
        { { -0.31561978, -1.07656095, 1.62433762 },  { -0.16503460, -0.40406244, 0.89972058 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.12063633, -0.87171568, 0.47493015 },  { 0.16943475, -0.65378676, 0.73746507 } },
        { { 1.47414297, 1.18185736, 0.60175280 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.61302070, 0.78847424, 0.05013971 },    { 0.48086462, 0.73702820, 0.47493015 } },
        { { 1.25939655, -0.83332010, 1.28510260 },   { 0.54118279, -0.40406244, 0.73746507 },   { 0.68757805, -0.62199136, 0.37465073 },   { 0.85261266, -0.21792892, 0.47493015 } },
        { { 1.79182421, 0.82699701, -0.05013971 },   { 0.96172924, 0.26937496, -0.05013971 },   { 0.75941596, 0.57054532, -0.31267464 },   { 0.61302070, 0.78847424, 0.05013971 },    { 0.81533398, 0.48730388, 0.31267464 } },
        { { 0.87197426, -1.69961072, 0.44740641 },   { 0.31583002, -0.87171568, 0.37465073 },   { 0.21823318, -0.97460776, -0.05013971 },  { 0.52966304, -0.78847424, -0.31267464 },  { 0.81973413, -0.57054532, -0.05013971 }, { 0.68757805, -0.62199136, 0.37465073 } },
        { { 0.84937872, 1.63927964, 0.69884913 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.61302070, 0.78847424, 0.05013971 },    { 0.21823318, 0.97460776, -0.05013971 },   { 0.08607710, 0.92316172, 0.37465073 } },
        { { -0.77437741, 1.80250280, -0.02261598 },  { -0.21823318, 0.97460776, 0.05013971 },   { -0.31583002, 0.87171568, -0.37465073 },  { -0.68757805, 0.62199136, -0.37465073 },  { -0.81973413, 0.57054532, 0.05013971 },  { -0.52966304, 0.78847424, 0.31267464 } },
        { { -1.86177965, 0.26937496, 0.59856971 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.98476873, 0.16648288, -0.05013971 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.86413240, -0.16648288, 0.47493015 } },
        { { -1.74854285, 0.91782206, 0.17941939 },   { -0.81973413, 0.57054532, 0.05013971 },   { -0.98476873, 0.16648288, -0.05013971 },  { -0.88717189, 0.26937496, 0.37465073 } },
        { { -0.92372470, -1.44988640, 0.94538369 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.75941596, -0.57054532, 0.31267464 },  { -0.61302070, -0.78847424, -0.05013971 }, { -0.21823318, -0.97460776, 0.05013971 }, { -0.12063633, -0.87171568, 0.47493015 } },
        { { -0.06919029, -1.84496467, 0.69884913 },  { -0.12063633, -0.87171568, 0.47493015 },  { -0.21823318, -0.97460776, 0.05013971 },  { 0.21823318, -0.97460776, -0.05013971 },  { 0.31583002, -0.87171568, 0.37465073 } },
        { { -1.75622695, -0.51375962, 0.76400831 },  { -0.86413240, -0.16648288, 0.47493015 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.75941596, -0.57054532, 0.31267464 } },
        { { 1.73415366, -0.63355586, 0.69884913 },   { 0.85261266, -0.21792892, 0.47493015 },   { 0.68757805, -0.62199136, 0.37465073 },   { 0.81973413, -0.57054532, -0.05013971 },  { 0.98476873, -0.16648288, 0.05013971 } },
        { { 1.75895687, 0.60809214, 0.62087267 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.85261266, -0.21792892, 0.47493015 },   { 0.98476873, -0.16648288, 0.05013971 },  { 0.96172924, 0.26937496, -0.05013971 } },
        { { 0.11577948, 1.91432494, 0.50393041 },    { 0.08607710, 0.92316172, 0.37465073 },    { 0.21823318, 0.97460776, -0.05013971 },   { -0.21823318, 0.97460776, 0.05013971 } },
        { { -1.58951093, -1.12816737, 0.31267464 },  { -0.75941596, -0.57054532, 0.31267464 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.81533398, -0.48730388, -0.31267464 }, { -0.61302070, -0.78847424, -0.05013971 } },
        { { 1.85382379, 0.61665170, -0.33921787 },   { 0.96172924, 0.26937496, -0.05013971 },   { 0.86413240, 0.16648288, -0.47493015 },   { 0.75941596, 0.57054532, -0.31267464 } },
        { { 1.56658765, -1.12816737, -0.41244823 },  { 0.81973413, -0.57054532, -0.05013971 },  { 0.52966304, -0.78847424, -0.31267464 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.88717189, -0.26937496, -0.37465073 } },
        { { 1.60165076, -0.39016322, -1.06380248 },  { 0.88717189, -0.26937496, -0.37465073 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.39478752, -0.18613352, -0.89972058 },  { 0.55982213, 0.21792892, -0.79944116 },  { 0.86413240, 0.16648288, -0.47493015 } },
        { { 0.45205980, -1.87685919, -0.41244823 },  { 0.21823318, -0.97460776, -0.05013971 },  { -0.08607710, -0.92316172, -0.37465073 }, { 0.22535277, -0.73702820, -0.63718565 },  { 0.52966304, -0.78847424, -0.31267464 } },
        { { -0.00518499, 1.69891707, -1.02256767 },  { 0.12063633, 0.87171568, -0.47493015 },   { -0.16943475, 0.65378676, -0.73746507 },  { -0.31583002, 0.87171568, -0.37465073 } },
        { { 0.60569087, 1.29448987, -1.36180269 },   { 0.45510569, 0.62199136, -0.63718565 },   { 0.16503460, 0.40406244, -0.89972058 },   { -0.16943475, 0.65378676, -0.73746507 },  { 0.12063633, 0.87171568, -0.47493015 } },
        { { -0.76758556, 1.54421420, -0.96087823 },  { -0.31583002, 0.87171568, -0.37465073 },  { -0.16943475, 0.65378676, -0.73746507 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.68757805, 0.62199136, -0.37465073 } },
        { { -1.39561060, -0.67275801, -1.22341315 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.41342686, -0.43585784, -0.79944116 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.81533398, -0.48730388, -0.31267464 } },
        { { -1.40579181, 1.05124902, -0.92228825 },  { -0.68757805, 0.62199136, -0.37465073 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.85261266, 0.21792892, -0.47493015 } },
        { { -0.63919925, -1.44413498, -1.16408190 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.41342686, -0.43585784, -0.79944116 }, { 0.02303949, -0.43585784, -0.89972058 },  { 0.22535277, -0.73702820, -0.63718565 }, { -0.08607710, -0.92316172, -0.37465073 } },
        { { 1.45482345, 0.98617226, -0.89890214 },   { 0.75941596, 0.57054532, -0.31267464 },   { 0.86413240, 0.16648288, -0.47493015 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.45510569, 0.62199136, -0.63718565 } },
        { { -1.75895687, -0.60809214, -0.62087267 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.96172924, -0.26937496, 0.05013971 },  { -0.98476873, 0.16648288, -0.05013971 },  { -0.85261266, 0.21792892, -0.47493015 }, { -0.74789622, -0.18613352, -0.63718565 } },
        { { 0.85492011, 0.33280538, -1.74797718 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.39478752, -0.18613352, -0.89972058 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.16503460, 0.40406244, -0.89972058 } },
        { { 0.16721789, -0.65048667, -1.86571595 },  { 0.02303949, -0.43585784, -0.89972058 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.39478752, -0.18613352, -0.89972058 } },
        { { -0.63135578, -0.66561076, -1.74797718 }, { -0.41342686, -0.43585784, -0.79944116 }, { -0.43646635, 0.00000000, -0.89972058 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.02303949, -0.43585784, -0.89972058 } },
        { { -0.16721789, 0.65048667, 1.86571595 },   { -0.02303949, 0.43585784, 0.89972058 },   { -0.39478752, 0.18613352, 0.89972058 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.39561060, 0.67275801, 1.22341315 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.41342686, 0.43585784, 0.79944116 } },
        { { 0.62119030, -1.32628527, 1.32369257 },   { 0.16943475, -0.65378676, 0.73746507 },   { 0.31583002, -0.87171568, 0.37465073 },   { 0.68757805, -0.62199136, 0.37465073 },   { 0.54118279, -0.40406244, 0.73746507 } },
        { { -0.14774952, 1.82541316, 0.73695925 },   { 0.08607710, 0.92316172, 0.37465073 },    { -0.21823318, 0.97460776, 0.05013971 },   { -0.52966304, 0.78847424, 0.31267464 },   { -0.22535277, 0.73702820, 0.63718565 } },
        { { -1.55953988, -0.58210982, 1.06115765 },  { -0.86413240, -0.16648288, 0.47493015 },  { -0.75941596, -0.57054532, 0.31267464 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.55982213, -0.21792892, 0.79944116 } },
        { { -0.69192389, 1.43158168, 1.18482318 },   { -0.22535277, 0.73702820, 0.63718565 },   { -0.52966304, 0.78847424, 0.31267464 },   { -0.59710080, 0.48730388, 0.63718565 } },
        { { 0.00518499, -1.69891707, 1.02256767 },   { -0.12063633, -0.87171568, 0.47493015 },  { 0.31583002, -0.87171568, 0.37465073 },   { 0.16943475, -0.65378676, 0.73746507 } },
        { { -1.56658765, 1.12816737, 0.41244823 },   { -0.81973413, 0.57054532, 0.05013971 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.52966304, 0.78847424, 0.31267464 } },
        { { 1.74854285, -0.91782206, -0.17941939 },  { 0.81973413, -0.57054532, -0.05013971 },  { 0.88717189, -0.26937496, -0.37465073 },  { 0.98476873, -0.16648288, 0.05013971 } },
        { { 1.95937650, -0.16648288, -0.17377927 },  { 0.98476873, -0.16648288, 0.05013971 },   { 0.88717189, -0.26937496, -0.37465073 },  { 0.86413240, 0.16648288, -0.47493015 },   { 0.96172924, 0.26937496, -0.05013971 } },
        { { 0.16678714, 1.94785675, -0.27405869 },   { 0.21823318, 0.97460776, -0.05013971 },   { 0.12063633, 0.87171568, -0.47493015 },   { -0.31583002, 0.87171568, -0.37465073 },  { -0.21823318, 0.97460776, 0.05013971 } },
        { { 1.08163971, 1.61636928, -0.25805833 },   { 0.61302070, 0.78847424, 0.05013971 },    { 0.75941596, 0.57054532, -0.31267464 },   { 0.45510569, 0.62199136, -0.63718565 },   { 0.12063633, 0.87171568, -0.47493015 },  { 0.21823318, 0.97460776, -0.05013971 } },
        { { -1.56911906, 1.03761830, -0.59856971 },  { -0.68757805, 0.62199136, -0.37465073 },  { -0.85261266, 0.21792892, -0.47493015 },  { -0.98476873, 0.16648288, -0.05013971 },  { -0.81973413, 0.57054532, 0.05013971 } },
        { { -0.98153480, -1.69072568, -0.27405869 }, { -0.61302070, -0.78847424, -0.05013971 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.08607710, -0.92316172, -0.37465073 }, { -0.21823318, -0.97460776, 0.05013971 } },
        { { -0.24793556, -1.96577098, -0.07913997 }, { -0.21823318, -0.97460776, 0.05013971 },  { -0.08607710, -0.92316172, -0.37465073 }, { 0.21823318, -0.97460776, -0.05013971 } },
        { { -1.47414297, -1.18185736, -0.60175280 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.61302070, -0.78847424, -0.05013971 } },
        { { 0.69192389, -1.43158168, -1.18482318 },  { 0.22535277, -0.73702820, -0.63718565 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.52966304, -0.78847424, -0.31267464 } },
        { { -1.22069257, 0.51893890, -1.46208211 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.43646635, 0.00000000, -0.89972058 },  { -0.74789622, -0.18613352, -0.63718565 }, { -0.85261266, 0.21792892, -0.47493015 } },
        { { 0.96698848, 0.64718658, -1.60563805 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.16503460, 0.40406244, -0.89972058 },   { 0.45510569, 0.62199136, -0.63718565 } },
        { { -0.38186295, 0.97001453, -1.66205918 },  { -0.16943475, 0.65378676, -0.73746507 },  { 0.16503460, 0.40406244, -0.89972058 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.43646635, 0.00000000, -0.89972058 }, { -0.54118279, 0.40406244, -0.73746507 } },
        { { -1.29924097, -0.40076235, -1.44338255 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.43646635, 0.00000000, -0.89972058 },  { -0.41342686, -0.43585784, -0.79944116 } },
        { { -0.68988550, 0.07125706, 1.84825660 },   { -0.39478752, 0.18613352, 0.89972058 },   { -0.55982213, -0.21792892, 0.79944116 },  { -0.16503460, -0.40406244, 0.89972058 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.55224615, -1.22365270, -1.44733213 },  { 0.22535277, -0.73702820, -0.63718565 },  { 0.02303949, -0.43585784, -0.89972058 },  { 0.39478752, -0.18613352, -0.89972058 },  { 0.59710080, -0.48730388, -0.63718565 } }
    },
    ["截半二十面体"] = {
        { { 0.89131625, 0.18759247, 1.74318935 },    { 0.58778525, 0.00000000, 0.80901699 },    { 0.26286556, 0.52573111, 0.80901699 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.48284543, -0.71332359, 1.07735027 },   { 0.68819096, -0.52573111, 0.50000000 },   { 0.95105652, 0.00000000, 0.30901699 },    { 0.58778525, 0.00000000, 0.80901699 } },
        { { 1.31139205, 0.44721360, 1.33474811 },    { 0.58778525, 0.00000000, 0.80901699 },    { 0.95105652, 0.00000000, 0.30901699 },    { 0.85065081, 0.52573111, 0.00000000 },    { 0.42532540, 0.85065081, 0.30901699 },    { 0.26286556, 0.52573111, 0.80901699 } },
        { { -1.48284543, 0.71332359, 1.07735027 },   { -0.68819096, 0.52573111, 0.50000000 },   { -0.95105652, 0.00000000, 0.30901699 },   { -0.58778525, 0.00000000, 0.80901699 } },
        { { -1.31139205, -0.44721360, 1.33474811 },  { -0.58778525, 0.00000000, 0.80901699 },   { -0.95105652, 0.00000000, 0.30901699 },   { -0.85065081, -0.52573111, 0.00000000 },  { -0.42532540, -0.85065081, 0.30901699 },  { -0.26286556, -0.52573111, 0.80901699 } },
        { { 0.86417845, -0.44721360, 1.65966780 },   { 0.58778525, 0.00000000, 0.80901699 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.26286556, -0.52573111, 0.80901699 },  { 0.16245985, -0.85065081, 0.50000000 },   { 0.68819096, -0.52573111, 0.50000000 } },
        { { 0.45045803, 1.32038558, 1.38636726 },    { 0.26286556, 0.52573111, 0.80901699 },    { 0.42532540, 0.85065081, 0.30901699 },    { -0.16245985, 0.85065081, 0.50000000 } },
        { { -0.86417845, 0.44721360, 1.65966780 },   { -0.58778525, 0.00000000, 0.80901699 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.26286556, 0.52573111, 0.80901699 },    { -0.16245985, 0.85065081, 0.50000000 },   { -0.68819096, 0.52573111, 0.50000000 } },
        { { -0.45045803, -1.32038558, 1.38636726 },  { -0.26286556, -0.52573111, 0.80901699 },  { -0.42532540, -0.85065081, 0.30901699 },  { 0.16245985, -0.85065081, 0.50000000 } },
        { { 1.48284543, -0.71332359, -1.07735027 },  { 0.68819096, -0.52573111, -0.50000000 },  { 0.58778525, 0.00000000, -0.80901699 },   { 0.95105652, 0.00000000, -0.30901699 } },
        { { 1.67466331, 0.44721360, -0.83474811 },   { 0.95105652, 0.00000000, -0.30901699 },   { 0.58778525, 0.00000000, -0.80901699 },   { 0.26286556, 0.52573111, -0.80901699 },   { 0.42532540, 0.85065081, -0.30901699 },   { 0.85065081, 0.52573111, 0.00000000 } },
        { { 0.16245985, -1.85065081, 0.50000000 },   { 0.16245985, -0.85065081, 0.50000000 },   { -0.42532540, -0.85065081, 0.30901699 },  { -0.42532540, -0.85065081, -0.30901699 }, { 0.16245985, -0.85065081, -0.50000000 },  { 0.52573111, -0.85065081, 0.00000000 } },
        { { -0.65358332, 1.64530528, -0.85682209 },  { -0.16245985, 0.85065081, -0.50000000 },  { -0.68819096, 0.52573111, -0.50000000 },  { -0.52573111, 0.85065081, 0.00000000 } },
        { { -1.48284543, 0.71332359, -1.07735027 },  { -0.68819096, 0.52573111, -0.50000000 },  { -0.58778525, 0.00000000, -0.80901699 },  { -0.95105652, 0.00000000, -0.30901699 } },
        { { -1.67466331, -0.44721360, -0.83474811 }, { -0.95105652, 0.00000000, -0.30901699 },  { -0.58778525, 0.00000000, -0.80901699 },  { -0.26286556, -0.52573111, -0.80901699 }, { -0.42532540, -0.85065081, -0.30901699 }, { -0.85065081, -0.52573111, 0.00000000 } },
        { { 1.84548371, -0.44721360, -0.30901699 },  { 0.95105652, 0.00000000, -0.30901699 },   { 0.95105652, 0.00000000, 0.30901699 },    { 0.68819096, -0.52573111, 0.50000000 },   { 0.52573111, -0.85065081, 0.00000000 },   { 0.68819096, -0.52573111, -0.50000000 } },
        { { -0.52573111, 1.85065081, 0.00000000 },   { -0.52573111, 0.85065081, 0.00000000 },   { -0.16245985, 0.85065081, 0.50000000 },   { 0.42532540, 0.85065081, 0.30901699 },    { 0.42532540, 0.85065081, -0.30901699 },   { -0.16245985, 0.85065081, -0.50000000 } },
        { { -0.56639656, -0.71332359, -1.74318935 }, { -0.26286556, -0.52573111, -0.80901699 }, { -0.58778525, 0.00000000, -0.80901699 },  { 0.00000000, -0.00000000, -1.00000000 } },
        { { 0.65358332, -1.64530528, 0.85682209 },   { 0.16245985, -0.85065081, 0.50000000 },   { 0.52573111, -0.85065081, 0.00000000 },   { 0.68819096, -0.52573111, 0.50000000 } },
        { { 1.45771281, 1.32038558, 0.00000000 },    { 0.85065081, 0.52573111, 0.00000000 },    { 0.42532540, 0.85065081, -0.30901699 },   { 0.42532540, 0.85065081, 0.30901699 } },
        { { -1.58261815, 0.97294471, 0.50000000 },   { -0.68819096, 0.52573111, 0.50000000 },   { -0.52573111, 0.85065081, 0.00000000 },   { -0.68819096, 0.52573111, -0.50000000 },  { -0.95105652, 0.00000000, -0.30901699 },  { -0.95105652, 0.00000000, 0.30901699 } },
        { { -0.65358332, 1.64530528, 0.85682209 },   { -0.16245985, 0.85065081, 0.50000000 },   { -0.52573111, 0.85065081, 0.00000000 },   { -0.68819096, 0.52573111, 0.50000000 } },
        { { -1.45771281, -1.32038558, 0.00000000 },  { -0.85065081, -0.52573111, 0.00000000 },  { -0.42532540, -0.85065081, -0.30901699 }, { -0.42532540, -0.85065081, 0.30901699 } },
        { { 0.65358332, -1.64530528, -0.85682209 },  { 0.16245985, -0.85065081, -0.50000000 },  { 0.68819096, -0.52573111, -0.50000000 },  { 0.52573111, -0.85065081, 0.00000000 } },
        { { 0.45045803, 1.32038558, -1.38636726 },   { 0.26286556, 0.52573111, -0.80901699 },   { -0.16245985, 0.85065081, -0.50000000 },  { 0.42532540, 0.85065081, -0.30901699 } },
        { { -0.45045803, -1.32038558, -1.38636726 }, { -0.26286556, -0.52573111, -0.80901699 }, { 0.16245985, -0.85065081, -0.50000000 },  { -0.42532540, -0.85065081, -0.30901699 } },
        { { 0.96458416, -0.97294471, -1.35065081 },  { 0.68819096, -0.52573111, -0.50000000 },  { 0.16245985, -0.85065081, -0.50000000 },  { -0.26286556, -0.52573111, -0.80901699 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.58778525, 0.00000000, -0.80901699 } },
        { { -0.43885305, 1.29786440, -1.35065081 },  { -0.16245985, 0.85065081, -0.50000000 },  { 0.26286556, 0.52573111, -0.80901699 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.58778525, 0.00000000, -0.80901699 },  { -0.68819096, 0.52573111, -0.50000000 } },
        { { 0.89131625, 0.18759247, -1.74318935 },   { 0.58778525, 0.00000000, -0.80901699 },   { 0.00000000, -0.00000000, -1.00000000 },  { 0.26286556, 0.52573111, -0.80901699 } },
        { { -0.89131625, -0.18759247, 1.74318935 },  { -0.58778525, 0.00000000, 0.80901699 },   { -0.26286556, -0.52573111, 0.80901699 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.93330346, 0.18759247, -0.30901699 },   { 0.95105652, 0.00000000, -0.30901699 },   { 0.85065081, 0.52573111, 0.00000000 },    { 0.95105652, 0.00000000, 0.30901699 } },
        { { -1.93330346, -0.18759247, -0.30901699 }, { -0.95105652, 0.00000000, -0.30901699 },  { -0.85065081, -0.52573111, 0.00000000 },  { -0.95105652, 0.00000000, 0.30901699 } }
    },
    ["大斜方截半立方体"] = {
        { { 1.25656228, 0.92387953, 0.36009321 },    { 0.99687394, 0.00000000, 0.07900857 },    { 0.14598881, 0.51937669, -0.84198285 },   { -0.85088513, 0.51937669, 0.07900857 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.48173811, 0.13390480, -1.52058120 },   { 0.14598881, -0.51937669, -0.84198285 },  { -0.80812600, 0.36725478, -0.46049571 },  { 0.04275913, 0.88663147, 0.46049571 },    { 0.99687394, 0.00000000, 0.07900857 } },
        { { -0.48095431, 0.13669326, -1.52058120 },  { 0.14598881, 0.51937669, -0.84198285 },   { 0.49843697, -0.73450956, -0.46049571 },  { -0.49843697, -0.73450956, 0.46049571 },  { -0.85088513, 0.51937669, 0.07900857 } },
        { { -0.92694608, 0.78997474, 1.03869156 },   { -0.85088513, 0.51937669, 0.07900857 },   { -0.49843697, -0.73450956, 0.46049571 },  { 0.80812600, -0.36725478, 0.46049571 },   { 0.45567784, 0.88663147, 0.07900857 } },
        { { 0.54075891, 0.05479506, -0.67969856 },   { -0.39520729, 0.36725478, -0.84198285 },  { -0.49843697, 0.73450956, 0.46049571 },   { -0.85088513, -0.51937669, 0.07900857 } },
        { { 0.36077000, -0.75434448, 0.24129286 },   { 0.99687394, 0.00000000, 0.07900857 },    { 0.04275913, 0.88663147, 0.46049571 },    { 0.14598881, 0.51937669, -0.84198285 } },
        { { 1.25656228, -0.92387953, 0.36009321 },   { 0.99687394, 0.00000000, 0.07900857 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.85088513, -0.51937669, 0.07900857 },  { 0.14598881, -0.51937669, -0.84198285 } },
        { { 1.19018739, 0.88663147, -0.59958977 },   { 0.45567784, 0.88663147, 0.07900857 },    { 0.80812600, -0.36725478, 0.46049571 },   { -0.04275913, -0.88663147, -0.46049571 }, { -0.39520729, 0.36725478, -0.84198285 } },
        { { -0.54075891, -0.05479506, 0.67969856 },  { 0.39520729, -0.36725478, 0.84198285 },   { 0.85088513, 0.51937669, -0.07900857 },   { 0.49843697, -0.73450956, -0.46049571 } },
        { { 0.23381643, -0.83183640, 0.10387931 },   { 0.14598881, -0.51937669, -0.84198285 },  { 0.49843697, 0.73450956, -0.46049571 },   { -0.80812600, 0.36725478, -0.46049571 } },
        { { 0.24732624, -1.53991295, -0.36009321 },  { -0.45567784, -0.88663147, -0.07900857 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.85088513, 0.51937669, -0.07900857 },   { 0.39520729, -0.36725478, 0.84198285 } },
        { { 0.12850615, 1.11719299, 1.13909406 },    { -0.49843697, 0.73450956, 0.46049571 },   { -0.14598881, -0.51937669, 0.84198285 },  { 0.85088513, -0.51937669, -0.07900857 },  { 0.49843697, 0.73450956, -0.46049571 } },
        { { 0.59119678, 1.44325622, -0.36009321 },   { 0.85088513, 0.51937669, -0.07900857 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.99687394, 0.00000000, -0.07900857 },  { -0.14598881, 0.51937669, 0.84198285 } },
        { { 0.47237670, -1.02053626, 1.13909406 },   { 0.80812600, -0.36725478, 0.46049571 },   { -0.14598881, 0.51937669, 0.84198285 },   { -0.99687394, 0.00000000, -0.07900857 },  { -0.04275913, -0.88663147, -0.46049571 } },
        { { 0.59334480, -0.13228699, -0.62278000 },  { -0.04275913, -0.88663147, -0.46049571 }, { -0.99687394, 0.00000000, -0.07900857 },  { -0.14598881, -0.51937669, 0.84198285 } },
        { { -0.73206504, 0.09665673, -1.42017870 },  { -0.80812600, 0.36725478, -0.46049571 },  { 0.49843697, 0.73450956, -0.46049571 },   { 0.85088513, -0.51937669, -0.07900857 },  { -0.45567784, -0.88663147, -0.07900857 } },
        { { -0.66771248, -0.13228699, 0.54228501 },  { -0.45567784, -0.88663147, -0.07900857 }, { 0.85088513, -0.51937669, -0.07900857 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { -0.63885048, -0.23496779, -0.54228501 }, { -0.85088513, 0.51937669, 0.07900857 },   { 0.45567784, 0.88663147, 0.07900857 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { -1.12538009, 1.11719299, -0.21810263 },  { -0.49843697, 0.73450956, 0.46049571 },   { 0.49843697, 0.73450956, -0.46049571 },   { 0.14598881, -0.51937669, -0.84198285 },  { -0.85088513, -0.51937669, 0.07900857 } },
        { { 1.00545155, 1.15722952, 0.46049571 },    { 0.04275913, 0.88663147, 0.46049571 },    { 0.39520729, -0.36725478, 0.84198285 },   { 0.49843697, -0.73450956, -0.46049571 },  { 0.14598881, 0.51937669, -0.84198285 } },
        { { -1.54263555, 0.36725478, 0.21810263 },   { -0.80812600, 0.36725478, -0.46049571 },  { -0.45567784, -0.88663147, -0.07900857 }, { 0.39520729, -0.36725478, 0.84198285 },   { 0.04275913, 0.88663147, 0.46049571 } },
        { { 1.12538009, -1.11719299, 0.21810263 },   { 0.49843697, -0.73450956, -0.46049571 },  { 0.85088513, 0.51937669, -0.07900857 },   { -0.14598881, 0.51937669, 0.84198285 },   { -0.49843697, -0.73450956, 0.46049571 } },
        { { -1.00545155, -1.15722952, -0.46049571 }, { -0.04275913, -0.88663147, -0.46049571 }, { -0.14598881, -0.51937669, 0.84198285 },  { -0.49843697, 0.73450956, 0.46049571 },   { -0.39520729, 0.36725478, -0.84198285 } },
        { { -0.58626459, -0.42204984, -0.48536645 }, { -0.49843697, -0.73450956, 0.46049571 },  { -0.14598881, 0.51937669, 0.84198285 },   { 0.80812600, -0.36725478, 0.46049571 } },
        { { -1.25656228, -0.92387953, -0.36009321 }, { -0.99687394, 0.00000000, -0.07900857 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.85088513, -0.51937669, -0.07900857 },  { -0.14598881, -0.51937669, 0.84198285 } },
        { { -0.24732624, 1.53991295, 0.36009321 },   { 0.45567784, 0.88663147, 0.07900857 },    { -0.39520729, 0.36725478, -0.84198285 },  { -0.85088513, -0.51937669, 0.07900857 },  { 0.00000000, 0.00000000, 1.00000000 } }
    },
    ["大扭棱十二面截半二十面体"] = {
        { { 1.57735027, 0.57735027, 0.57735027 },    { 1.00000000, 0.00000000, 0.00000000 },    { 0.00000000, 1.00000000, 0.00000000 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.57735027, -0.57735027, 1.57735027 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.00000000, -1.00000000, 0.00000000 },   { 1.00000000, 0.00000000, 0.00000000 } },
        { { -0.32491970, -0.66874030, 0.33125970 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.00000000, 1.00000000, 0.00000000 },    { 0.78615138, 0.00000000, 0.61803399 },    { -0.48586827, 0.61803399, 0.61803399 },   { 0.78615138, 0.61803399, 0.00000000 } },
        { { 0.09706262, 0.81070680, 1.57735027 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.78615138, 0.61803399, 0.00000000 },    { -0.61803399, 0.78615138, 0.00000000 } },
        { { -0.66874030, 0.32491970, 1.66874030 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.61803399, 0.78615138, 0.00000000 },   { -0.61803399, -0.48586827, 0.61803399 },  { -0.00000000, 0.78615138, 0.61803399 },   { -1.00000000, -0.00000000, 0.00000000 } },
        { { -0.57735027, -0.57735027, 1.57735027 },  { 0.00000000, 0.00000000, 1.00000000 },    { -1.00000000, -0.00000000, 0.00000000 },  { 0.00000000, -1.00000000, 0.00000000 } },
        { { 1.57735027, -0.57735027, -0.57735027 },  { 1.00000000, 0.00000000, 0.00000000 },    { 0.00000000, -1.00000000, 0.00000000 },   { 0.00000000, -0.00000000, -1.00000000 } },
        { { 0.33125970, 0.32491970, 0.66874030 },    { 1.00000000, 0.00000000, 0.00000000 },    { 0.00000000, -0.00000000, -1.00000000 },  { 0.61803399, -0.78615138, -0.00000000 },  { 0.61803399, 0.48586827, -0.61803399 },   { 0.00000000, -0.78615138, -0.61803399 } },
        { { 1.57735027, -0.09706262, -0.81070680 },  { 1.00000000, 0.00000000, 0.00000000 },    { 0.00000000, -0.78615138, -0.61803399 },  { 0.00000000, 0.61803399, -0.78615138 } },
        { { 0.66874030, 1.66874030, -0.32491970 },   { 0.00000000, 1.00000000, 0.00000000 },    { 1.00000000, 0.00000000, 0.00000000 },    { 0.00000000, 0.61803399, -0.78615138 },   { 0.61803399, 0.61803399, 0.48586827 },    { 0.61803399, 0.00000000, -0.78615138 } },
        { { -0.09706262, 1.57735027, -0.81070680 },  { 0.00000000, 1.00000000, 0.00000000 },    { 0.61803399, 0.00000000, -0.78615138 },   { -0.78615138, 0.00000000, -0.61803399 } },
        { { -0.81070680, 1.57735027, 0.09706262 },   { 0.00000000, 1.00000000, 0.00000000 },    { -0.78615138, 0.00000000, -0.61803399 },  { -0.61803399, 0.00000000, 0.78615138 } },
        { { 0.09706262, 1.57735027, 0.81070680 },    { 0.00000000, 1.00000000, 0.00000000 },    { -0.61803399, 0.00000000, 0.78615138 },   { 0.78615138, 0.00000000, 0.61803399 } },
        { { 1.18004809, 1.05116199, 0.81070680 },    { 0.78615138, 0.61803399, 0.00000000 },    { -0.48586827, 0.61803399, 0.61803399 },   { 0.38196601, -0.48586827, 0.78615138 } },
        { { 1.72518673, 0.50560711, 0.32491970 },    { 0.78615138, 0.61803399, 0.00000000 },    { 0.38196601, -0.48586827, 0.78615138 },   { 0.86783428, -0.10390226, -0.48586827 },  { 0.48586827, 0.38196601, 0.78615138 },    { 0.61803399, -0.78615138, -0.00000000 } },
        { { -1.42874079, 0.88321400, -0.57735027 },  { -0.61803399, 0.78615138, 0.00000000 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.78615138, -0.61803399, -0.00000000 } },
        { { 0.32100136, 0.67372450, 0.32491970 },    { -0.61803399, 0.78615138, 0.00000000 },   { -0.78615138, -0.61803399, -0.00000000 }, { -0.38196601, 0.48586827, -0.78615138 },  { -0.86783428, 0.10390226, 0.48586827 },   { -0.48586827, -0.38196601, -0.78615138 } },
        { { -1.61219435, 0.73899173, -0.09706262 },  { -0.61803399, 0.78615138, 0.00000000 },   { -0.48586827, -0.38196601, -0.78615138 }, { -0.61803399, -0.48586827, 0.61803399 } },
        { { -1.57735027, -0.81070680, 0.09706262 },  { -1.00000000, -0.00000000, 0.00000000 },  { 0.00000000, -0.78615138, -0.61803399 },  { 0.00000000, -0.61803399, 0.78615138 } },
        { { 0.81070680, -1.18004809, -1.05116199 },  { 0.00000000, -0.78615138, -0.61803399 },  { 0.61803399, 0.48586827, -0.61803399 },   { 0.78615138, -0.38196601, 0.48586827 } },
        { { 0.32491970, -0.32100136, -0.67372450 },  { 0.00000000, 0.61803399, -0.78615138 },   { -0.00000000, 0.78615138, 0.61803399 },   { -0.78615138, 0.38196601, -0.48586827 },  { 0.48586827, 0.86783428, -0.10390226 },   { -0.78615138, 0.48586827, 0.38196601 } },
        { { -0.09706262, 1.61219435, -0.73899173 },  { 0.00000000, 0.61803399, -0.78615138 },   { -0.78615138, 0.48586827, 0.38196601 },   { 0.61803399, 0.61803399, 0.48586827 } },
        { { 1.61219435, -0.09706262, -0.73899173 },  { 0.61803399, 0.00000000, -0.78615138 },   { 0.61803399, 0.61803399, 0.48586827 },    { 0.48586827, -0.78615138, 0.38196601 } },
        { { 0.89855017, -0.81070680, -1.30002409 },  { 0.61803399, 0.00000000, -0.78615138 },   { 0.48586827, -0.78615138, 0.38196601 },   { -0.61803399, -0.61803399, -0.48586827 } },
        { { 0.33751781, 0.09706262, -1.74108044 },   { 0.61803399, 0.00000000, -0.78615138 },   { -0.61803399, -0.61803399, -0.48586827 }, { -0.48586827, 0.78615138, -0.38196601 } },
        { { -0.67372450, -0.32491970, 0.32100136 },  { -0.78615138, 0.00000000, -0.61803399 },  { 0.61803399, 0.00000000, -0.78615138 },   { -0.48586827, 0.78615138, -0.38196601 },  { -0.10390226, -0.48586827, -0.86783428 }, { 0.38196601, 0.78615138, -0.48586827 } },
        { { -0.73899173, 0.09706262, -1.61219435 },  { -0.78615138, 0.00000000, -0.61803399 },  { 0.38196601, 0.78615138, -0.48586827 },   { 0.48586827, -0.61803399, -0.61803399 } },
        { { 0.89857825, -0.32491970, 1.55706934 },   { 0.78615138, 0.00000000, 0.61803399 },    { -0.61803399, 0.00000000, 0.78615138 },   { 0.48586827, -0.78615138, 0.38196601 },   { 0.10390226, 0.48586827, 0.86783428 },    { -0.38196601, -0.78615138, 0.48586827 } },
        { { -0.81078797, 1.55706934, 0.50560711 },   { -0.48586827, 0.61803399, 0.61803399 },   { 0.38196601, 0.78615138, -0.48586827 },   { -0.91831709, 0.38196601, -0.10390226 },  { 0.31775088, 0.86783428, 0.38196601 },    { -0.38196601, 0.48586827, -0.78615138 } },
        { { 0.05704632, 0.45316708, 0.67372450 },    { 0.38196601, -0.48586827, 0.78615138 },   { 0.48586827, -0.61803399, -0.61803399 },  { -0.38196601, -0.78615138, 0.48586827 },  { 0.91831709, -0.38196601, 0.10390226 },   { -0.31775088, -0.86783428, -0.38196601 } },
        { { 0.92008499, -1.32741680, 0.73899173 },   { 0.38196601, -0.48586827, 0.78615138 },   { -0.31775088, -0.86783428, -0.38196601 }, { 0.86783428, -0.10390226, -0.48586827 } },
        { { -1.32741680, -0.01231557, -1.18004809 }, { -0.48586827, -0.38196601, -0.78615138 }, { -0.86783428, 0.10390226, 0.48586827 },   { -0.10390226, 0.91831709, -0.38196601 } },
        { { -0.09706262, 1.74108044, 0.33751781 },   { -0.00000000, 0.78615138, 0.61803399 },   { 0.61803399, 0.48586827, -0.61803399 },   { -0.78615138, 0.38196601, -0.48586827 } },
        { { 0.32491970, -1.55706934, 0.89857825 },   { 0.00000000, -0.61803399, 0.78615138 },   { 0.00000000, -0.78615138, -0.61803399 },  { 0.78615138, -0.38196601, 0.48586827 },   { -0.48586827, -0.86783428, 0.10390226 },  { 0.78615138, -0.48586827, -0.38196601 } },
        { { 0.67372450, -0.05704632, -0.45316708 },  { 0.78615138, -0.38196601, 0.48586827 },   { -0.61803399, -0.48586827, 0.61803399 },  { 0.48586827, 0.38196601, 0.78615138 },    { 0.10390226, -0.91831709, 0.38196601 },   { -0.38196601, 0.31775088, 0.86783428 } },
        { { 0.73899173, -0.92008499, 1.32741680 },   { 0.78615138, -0.38196601, 0.48586827 },   { -0.38196601, 0.31775088, 0.86783428 },   { -0.48586827, -0.86783428, 0.10390226 } },
        { { -1.18004809, 1.32741680, 0.01231557 },   { -0.78615138, 0.48586827, 0.38196601 },   { 0.48586827, 0.86783428, -0.10390226 },   { -0.38196601, 0.10390226, -0.91831709 } },
        { { -0.45316708, -0.67372450, 0.05704632 },  { 0.48586827, -0.78615138, 0.38196601 },   { 0.61803399, 0.61803399, 0.48586827 },    { 0.78615138, -0.48586827, -0.38196601 },  { 0.38196601, -0.10390226, 0.91831709 },   { 0.86783428, 0.38196601, -0.31775088 } },
        { { 1.32741680, -0.73899173, 0.92008499 },   { 0.48586827, -0.78615138, 0.38196601 },   { 0.86783428, 0.38196601, -0.31775088 },   { 0.10390226, 0.48586827, 0.86783428 } },
        { { -1.42490362, 0.89857825, -0.70688571 },  { -0.48586827, 0.78615138, -0.38196601 },  { -0.61803399, -0.61803399, -0.48586827 }, { -0.78615138, 0.48586827, 0.38196601 },   { -0.38196601, 0.10390226, -0.91831709 },  { -0.86783428, -0.38196601, 0.31775088 } },
        { { -0.32532809, 1.18004809, -1.28699211 },  { -0.48586827, 0.78615138, -0.38196601 },  { 0.86783428, 0.38196601, -0.31775088 },   { -0.10390226, -0.48586827, -0.86783428 } },
        { { 0.01231557, 1.18004809, -1.32741680 },   { 0.38196601, 0.78615138, -0.48586827 },   { -0.10390226, -0.48586827, -0.86783428 }, { -0.91831709, 0.38196601, -0.10390226 } },
        { { -0.13229157, -1.74108044, 0.32532809 },  { -0.38196601, -0.78615138, 0.48586827 },  { -0.10390226, -0.48586827, -0.86783428 }, { 0.91831709, -0.38196601, 0.10390226 } },
        { { -0.10730773, -1.77286038, -0.01231557 }, { -0.31775088, -0.86783428, -0.38196601 }, { 0.91831709, -0.38196601, 0.10390226 },   { -0.23606798, -0.31775088, 0.91831709 } },
        { { 0.32532809, 0.13229157, 1.74108044 },    { 0.48586827, 0.38196601, 0.78615138 },    { -0.86783428, 0.10390226, 0.48586827 },   { 0.10390226, -0.91831709, 0.38196601 } },
        { { -0.77264257, 0.24957679, -0.05704632 },  { -0.10390226, 0.91831709, -0.38196601 },  { 0.86783428, -0.10390226, -0.48586827 },  { 0.31775088, 0.86783428, 0.38196601 },    { 0.23606798, 0.31775088, -0.91831709 },   { 0.91831709, 0.23606798, 0.31775088 } },
        { { 0.58682854, 1.40134807, -0.92008499 },   { -0.10390226, 0.91831709, -0.38196601 },  { 0.91831709, 0.23606798, 0.31775088 },    { 0.38196601, -0.31775088, -0.86783428 } },
        { { 1.74108044, -0.32532809, -0.13229157 },  { 0.78615138, -0.48586827, -0.38196601 },  { 0.48586827, 0.86783428, -0.10390226 },   { 0.38196601, -0.10390226, 0.91831709 } },
        { { -0.05704632, 0.77264257, -0.24957679 },  { -0.38196601, 0.10390226, -0.91831709 },  { -0.48586827, -0.86783428, 0.10390226 },  { 0.38196601, -0.31775088, -0.86783428 },  { -0.91831709, -0.23606798, -0.31775088 }, { 0.31775088, -0.91831709, -0.23606798 } },
        { { -1.33180402, -0.13229157, 1.16768897 },  { -0.86783428, -0.38196601, 0.31775088 },  { 0.38196601, -0.10390226, 0.91831709 },   { -0.31775088, 0.91831709, 0.23606798 } },
        { { 1.58705740, -0.70688571, -0.56483804 },  { 0.91831709, -0.38196601, 0.10390226 },   { -0.10390226, -0.48586827, -0.86783428 }, { 0.86783428, 0.38196601, -0.31775088 },   { 0.31775088, -0.91831709, -0.23606798 },  { 0.23606798, 0.31775088, -0.91831709 } },
        { { -1.08600607, -0.10730773, 1.40134807 },  { -0.23606798, -0.31775088, 0.91831709 },  { -0.31775088, 0.91831709, 0.23606798 },   { -0.91831709, -0.23606798, -0.31775088 } },
        { { 0.88321400, 1.42874079, -0.57735027 },   { 0.78615138, 0.61803399, 0.00000000 },    { 0.00000000, -0.00000000, -1.00000000 },  { -0.61803399, 0.78615138, 0.00000000 } },
        { { -0.57735027, 1.59685818, 0.52097137 },   { -0.00000000, 0.78615138, 0.61803399 },   { 0.00000000, 0.61803399, -0.78615138 },   { -1.00000000, -0.00000000, 0.00000000 } },
        { { -0.33125970, 0.66874030, -0.32491970 },  { -1.00000000, -0.00000000, 0.00000000 },  { 0.00000000, -0.61803399, 0.78615138 },   { -0.61803399, -0.61803399, -0.48586827 }, { -0.61803399, 0.00000000, 0.78615138 },   { 0.00000000, -1.00000000, 0.00000000 } },
        { { -0.32491970, -1.66874030, -0.66874030 }, { 0.00000000, -1.00000000, 0.00000000 },   { -0.78615138, 0.00000000, -0.61803399 },  { 0.48586827, -0.61803399, -0.61803399 },  { -0.78615138, -0.61803399, -0.00000000 }, { 0.00000000, -0.00000000, -1.00000000 } },
        { { -0.57735027, -0.88321400, -1.42874079 }, { 0.00000000, -0.78615138, -0.61803399 },  { -1.00000000, -0.00000000, 0.00000000 },  { 0.00000000, 0.61803399, -0.78615138 } },
        { { -1.59685818, -0.57735027, -0.52097137 }, { -0.78615138, 0.00000000, -0.61803399 },  { 0.00000000, -1.00000000, 0.00000000 },   { -0.61803399, 0.00000000, 0.78615138 } },
        { { 1.18004809, 0.81070680, 1.05116199 },    { 0.78615138, 0.00000000, 0.61803399 },    { 0.38196601, 0.78615138, -0.48586827 },   { -0.48586827, 0.61803399, 0.61803399 } },
        { { -0.99974098, 0.33751781, 1.42874079 },   { -0.48586827, 0.61803399, 0.61803399 },   { -0.78615138, -0.61803399, -0.00000000 }, { 0.38196601, -0.48586827, 0.78615138 } },
        { { 0.76638445, -0.13190670, 1.59685818 },   { 0.48586827, 0.38196601, 0.78615138 },    { -0.61803399, -0.48586827, 0.61803399 },  { 0.61803399, -0.78615138, -0.00000000 } },
        { { -0.76638445, -1.33689508, -0.88321400 }, { -0.48586827, -0.38196601, -0.78615138 }, { 0.61803399, -0.78615138, -0.00000000 },  { -0.61803399, -0.48586827, 0.61803399 } },
        { { -0.52097137, -0.53302792, 1.61219435 },  { -0.61803399, -0.48586827, 0.61803399 },  { 0.78615138, -0.38196601, 0.48586827 },   { -0.00000000, 0.78615138, 0.61803399 } },
        { { 1.05116199, -1.18004809, -0.81070680 },  { 0.61803399, -0.78615138, -0.00000000 },  { -0.48586827, -0.38196601, -0.78615138 }, { 0.61803399, 0.48586827, -0.61803399 } },
        { { 1.42874079, 0.99974098, -0.33751781 },   { 0.61803399, 0.48586827, -0.61803399 },   { -0.00000000, 0.78615138, 0.61803399 },   { 0.78615138, -0.38196601, 0.48586827 } },
        { { -0.88321400, 0.76638445, 1.33689508 },   { -0.78615138, 0.48586827, 0.38196601 },   { 0.00000000, -0.61803399, 0.78615138 },   { 0.61803399, 0.61803399, 0.48586827 } },
        { { 0.05274027, -1.59685818, 0.77586272 },   { 0.48586827, -0.78615138, 0.38196601 },   { -0.61803399, 0.00000000, 0.78615138 },   { -0.61803399, -0.61803399, -0.48586827 } },
        { { 1.33689508, 0.88321400, -0.76638445 },   { 0.38196601, 0.78615138, -0.48586827 },   { 0.78615138, 0.00000000, 0.61803399 },    { 0.48586827, -0.61803399, -0.61803399 } },
        { { -0.58682854, 0.53302792, 1.58940682 },   { 0.10390226, 0.48586827, 0.86783428 },    { -0.91831709, 0.38196601, -0.10390226 },  { -0.38196601, -0.78615138, 0.48586827 } },
        { { 0.78172062, 1.58940682, -0.13190670 },   { 0.31775088, 0.86783428, 0.38196601 },    { 0.86783428, -0.10390226, -0.48586827 },  { -0.38196601, 0.48586827, -0.78615138 } },
        { { -0.22068826, -1.14835046, -1.33689508 }, { -0.31775088, -0.86783428, -0.38196601 }, { -0.38196601, 0.48586827, -0.78615138 },  { 0.86783428, -0.10390226, -0.48586827 } },
        { { 1.58940682, 0.58682854, -0.53302792 },   { 0.86783428, -0.10390226, -0.48586827 },  { -0.10390226, 0.91831709, -0.38196601 },  { 0.48586827, 0.38196601, 0.78615138 } },
        { { -1.28699211, 0.32532809, -1.18004809 },  { -0.38196601, 0.48586827, -0.78615138 },  { -0.31775088, -0.86783428, -0.38196601 }, { -0.86783428, 0.10390226, 0.48586827 } },
        { { -1.14835046, 0.91460906, 0.99974098 },   { -0.86783428, 0.10390226, 0.48586827 },   { 0.48586827, 0.38196601, 0.78615138 },    { -0.10390226, 0.91831709, -0.38196601 } },
        { { 0.50560711, 0.81078797, -1.55706934 },   { 0.61803399, 0.48586827, -0.61803399 },   { -0.48586827, -0.38196601, -0.78615138 }, { -0.10390226, 0.91831709, -0.38196601 },  { 0.38196601, -0.31775088, -0.86783428 },  { -0.78615138, 0.38196601, -0.48586827 } },
        { { -0.53302792, -1.58940682, -0.58682854 }, { -0.48586827, -0.86783428, 0.10390226 },  { -0.38196601, 0.10390226, -0.91831709 },  { 0.78615138, -0.48586827, -0.38196601 } },
        { { 0.47355270, -1.12876025, 1.28699211 },   { 0.10390226, -0.91831709, 0.38196601 },   { 0.91831709, 0.23606798, 0.31775088 },    { -0.38196601, 0.31775088, 0.86783428 } },
        { { -1.33689508, 0.22068826, 1.14835046 },   { -0.38196601, 0.31775088, 0.86783428 },   { -0.78615138, 0.38196601, -0.48586827 },  { -0.48586827, -0.86783428, 0.10390226 } },
        { { -1.18004809, 1.28699211, -0.32532809 },  { -0.78615138, 0.38196601, -0.48586827 },  { -0.38196601, 0.31775088, 0.86783428 },   { 0.48586827, 0.86783428, -0.10390226 } },
        { { 0.99974098, 1.14835046, -0.91460906 },   { 0.48586827, 0.86783428, -0.10390226 },   { 0.78615138, -0.48586827, -0.38196601 },  { -0.38196601, 0.10390226, -0.91831709 } },
        { { 1.28699211, -0.47355270, 1.12876025 },   { 0.38196601, -0.10390226, 0.91831709 },   { 0.31775088, -0.91831709, -0.23606798 },  { 0.86783428, 0.38196601, -0.31775088 } },
        { { 1.14835046, 1.33689508, -0.22068826 },   { 0.86783428, 0.38196601, -0.31775088 },   { -0.48586827, 0.78615138, -0.38196601 },  { 0.10390226, 0.48586827, 0.86783428 } },
        { { -0.92008499, -0.58682854, -1.40134807 }, { -0.38196601, 0.10390226, -0.91831709 },  { 0.31775088, -0.91831709, -0.23606798 },  { -0.86783428, -0.38196601, 0.31775088 } },
        { { -0.91460906, -0.99974098, -1.14835046 }, { -0.10390226, -0.48586827, -0.86783428 }, { -0.38196601, -0.78615138, 0.48586827 },  { -0.91831709, 0.38196601, -0.10390226 } },
        { { -1.40134807, 0.92008499, 0.58682854 },   { -0.91831709, 0.38196601, -0.10390226 },  { -0.23606798, -0.31775088, 0.91831709 },  { 0.31775088, 0.86783428, 0.38196601 } },
        { { 1.49566736, -0.28490339, 0.91460906 },   { 0.91831709, -0.38196601, 0.10390226 },   { 0.31775088, 0.86783428, 0.38196601 },    { -0.23606798, -0.31775088, 0.91831709 } },
        { { -1.53657459, -0.56483804, 0.81078797 },  { -0.86783428, 0.10390226, 0.48586827 },   { -0.31775088, -0.86783428, -0.38196601 }, { -0.23606798, -0.31775088, 0.91831709 },  { -0.91831709, -0.23606798, -0.31775088 }, { 0.10390226, -0.91831709, 0.38196601 } },
        { { 0.71909895, 1.16768897, -1.12876025 },   { 0.23606798, 0.31775088, -0.91831709 },   { -0.31775088, 0.91831709, 0.23606798 },   { 0.91831709, 0.23606798, 0.31775088 } },
        { { 1.72902389, -0.34128229, 0.22068826 },   { 0.91831709, 0.23606798, 0.31775088 },    { 0.10390226, -0.91831709, 0.38196601 },   { 0.38196601, -0.31775088, -0.86783428 } },
        { { 0.81078797, 1.53657459, 0.56483804 },    { 0.48586827, 0.86783428, -0.10390226 },   { -0.38196601, 0.31775088, 0.86783428 },   { 0.91831709, 0.23606798, 0.31775088 },    { -0.31775088, 0.91831709, 0.23606798 },   { 0.38196601, -0.10390226, 0.91831709 } },
        { { -1.12876025, -0.71909895, -1.16768897 }, { -0.91831709, -0.23606798, -0.31775088 }, { 0.23606798, 0.31775088, -0.91831709 },   { 0.31775088, -0.91831709, -0.23606798 } },
        { { -0.89510115, 1.49566736, -0.34128229 },  { -0.31775088, 0.91831709, 0.23606798 },   { 0.23606798, 0.31775088, -0.91831709 },   { -0.91831709, -0.23606798, -0.31775088 } },
        { { 0.13190670, -1.59685818, 0.76638445 },   { -0.38196601, -0.78615138, 0.48586827 },  { 0.48586827, -0.61803399, -0.61803399 },  { 0.78615138, 0.00000000, 0.61803399 } },
        { { -0.73899173, -1.61219435, 0.09706262 },  { -0.78615138, -0.61803399, -0.00000000 }, { 0.48586827, -0.61803399, -0.61803399 },  { 0.38196601, -0.48586827, 0.78615138 } },
        { { 1.59685818, -0.76638445, 0.13190670 },   { 0.78615138, -0.48586827, -0.38196601 },  { 0.61803399, 0.61803399, 0.48586827 },    { 0.00000000, -0.61803399, 0.78615138 } },
        { { -1.58940682, 0.13190670, 0.78172062 },   { -0.86783428, -0.38196601, 0.31775088 },  { 0.10390226, 0.48586827, 0.86783428 },    { -0.48586827, 0.78615138, -0.38196601 } },
        { { -0.13190670, -0.78172062, -1.58940682 }, { 0.38196601, -0.31775088, -0.86783428 },  { -0.48586827, -0.86783428, 0.10390226 },  { -0.78615138, 0.38196601, -0.48586827 } },
        { { 0.22068826, -1.72902389, 0.34128229 },   { 0.31775088, -0.91831709, -0.23606798 },  { 0.38196601, -0.10390226, 0.91831709 },   { -0.86783428, -0.38196601, 0.31775088 } },
        { { 1.08600607, 0.78172062, -1.16799154 },   { 0.23606798, 0.31775088, -0.91831709 },   { 0.31775088, 0.86783428, 0.38196601 },    { 0.91831709, -0.38196601, 0.10390226 } },
        { { -1.16799154, -1.08600607, -0.78172062 }, { -0.91831709, -0.23606798, -0.31775088 }, { 0.38196601, -0.31775088, -0.86783428 },  { 0.10390226, -0.91831709, 0.38196601 } },
        { { 1.42874079, -0.88321400, -0.57735027 },  { 0.61803399, -0.78615138, -0.00000000 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.78615138, 0.61803399, 0.00000000 } },
        { { -1.33689508, 0.76638445, -0.88321400 },  { -0.38196601, 0.48586827, -0.78615138 },  { -0.78615138, -0.61803399, -0.00000000 }, { -0.48586827, 0.61803399, 0.61803399 } },
        { { -1.42874079, -1.05116199, -0.09197156 }, { -0.61803399, -0.61803399, -0.48586827 }, { 0.00000000, -0.61803399, 0.78615138 },   { -0.78615138, 0.48586827, 0.38196601 } },
        { { -0.19909398, -0.70688571, -0.35098942 }, { -0.86783428, -0.38196601, 0.31775088 },  { -0.31775088, 0.91831709, 0.23606798 },   { -0.23606798, -0.31775088, 0.91831709 },  { -0.91831709, 0.38196601, -0.10390226 },  { 0.10390226, 0.48586827, 0.86783428 } }
    },
    ["大斜方截半立方体 "] = {
        { { 0.63172571, 0.22094238, 1.85923283 },    { 0.42131791, 0.00000000, 0.90691302 },    { 0.40075105, 0.42081562, 0.81382604 },    { -0.02056686, 0.42081562, 0.90691302 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.41967632, -0.07767509, 1.33518983 },   { 0.68412483, -0.25807379, 0.68218116 },   { 0.92636489, -0.09533196, 0.36436233 },   { 0.90579803, 0.32548366, 0.27127535 },    { 0.64299111, 0.58355744, 0.49600720 },    { 0.40075105, 0.42081562, 0.81382604 },    { 0.42131791, 0.00000000, 0.90691302 } },
        { { 0.51582690, 1.26667743, 1.33466703 },    { 0.40075105, 0.42081562, 0.81382604 },    { 0.64299111, 0.58355744, 0.49600720 },    { 0.56425239, 0.81370915, 0.13963047 },    { 0.21065895, 0.97645098, -0.04654349 },   { -0.21065895, 0.97645098, 0.04654349 },   { -0.45289902, 0.81370915, 0.36436233 },  { -0.37416029, 0.58355744, 0.72073905 },  { -0.02056686, 0.42081562, 0.90691302 } },
        { { -1.24803822, -0.47250420, 1.45731946 },  { -0.68662001, -0.09533196, 0.72073905 },  { -0.73627280, -0.46030340, 0.49600720 },  { -0.38267937, -0.62304523, 0.68218116 },  { -0.33302657, -0.25807379, 0.90691302 } },
        { { 0.60380363, -0.53340210, 1.73285561 },   { 0.42131791, 0.00000000, 0.90691302 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.33302657, -0.25807379, 0.90691302 },  { -0.38267937, -0.62304523, 0.68218116 },  { -0.11987244, -0.88111902, 0.45744931 },  { 0.30144546, -0.88111902, 0.36436233 },  { 0.63447204, -0.62304523, 0.45744931 },  { 0.68412483, -0.25807379, 0.68218116 } },
        { { -0.72498355, -0.07767509, 1.80903609 },  { -0.33302657, -0.25807379, 0.90691302 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.02056686, 0.42081562, 0.90691302 },   { -0.37416029, 0.58355744, 0.72073905 },   { -0.70718687, 0.32548366, 0.62765207 },   { -0.68662001, -0.09533196, 0.72073905 } },
        { { 1.67762405, 0.92359828, 0.48701475 },    { 0.90579803, 0.32548366, 0.27127535 },    { 0.82705931, 0.55563536, -0.08510138 },   { 0.56425239, 0.81370915, 0.13963047 },    { 0.64299111, 0.58355744, 0.49600720 } },
        { { 0.90411881, -1.67743741, 0.41595561 },   { 0.30144546, -0.88111902, 0.36436233 },   { 0.21065895, -0.97645098, -0.04654349 },  { 0.45289902, -0.81370915, -0.36436233 },  { 0.78592559, -0.55563536, -0.27127535 },  { 0.87671210, -0.46030340, 0.13963047 },   { 0.63447204, -0.62304523, 0.45744931 } },
        { { 1.85316308, -0.46030340, -0.07610893 },  { 0.87671210, -0.46030340, 0.13963047 },   { 0.78592559, -0.55563536, -0.27127535 },  { 0.70718687, -0.32548366, -0.62765207 },  { 0.68662001, 0.09533196, -0.72073905 },   { 0.73627280, 0.46030340, -0.49600720 },   { 0.82705931, 0.55563536, -0.08510138 },  { 0.90579803, 0.32548366, 0.27127535 },   { 0.92636489, -0.09533196, 0.36436233 } },
        { { -0.81333230, 1.77276936, -0.00504979 },  { -0.21065895, 0.97645098, 0.04654349 },   { -0.30144546, 0.88111902, -0.36436233 },  { -0.63447204, 0.62304523, -0.45744931 },  { -0.87671210, 0.46030340, -0.13963047 },  { -0.78592559, 0.55563536, 0.27127535 },   { -0.45289902, 0.81370915, 0.36436233 } },
        { { -1.76237657, 0.55563536, 0.48701475 },   { -0.78592559, 0.55563536, 0.27127535 },   { -0.87671210, 0.46030340, -0.13963047 },  { -0.92636489, 0.09533196, -0.36436233 },  { -0.90579803, -0.32548366, -0.27127535 }, { -0.82705931, -0.55563536, 0.08510138 },  { -0.73627280, -0.46030340, 0.49600720 }, { -0.68662001, -0.09533196, 0.72073905 }, { -0.70718687, 0.32548366, 0.62765207 } },
        { { -0.16299297, -1.95173784, 0.26228290 },  { -0.21065895, -0.97645098, 0.04654349 },  { 0.21065895, -0.97645098, -0.04654349 },  { 0.30144546, -0.88111902, 0.36436233 },   { -0.11987244, -0.88111902, 0.45744931 } },
        { { -0.64470757, -1.67743741, 0.75815700 },  { -0.11987244, -0.88111902, 0.45744931 },  { -0.38267937, -0.62304523, 0.68218116 },  { -0.73627280, -0.46030340, 0.49600720 },  { -0.82705931, -0.55563536, 0.08510138 },  { -0.56425239, -0.81370915, -0.13963047 }, { -0.21065895, -0.97645098, 0.04654349 } },
        { { 0.07220646, 1.85640588, -0.67318871 },   { 0.11987244, 0.88111902, -0.45744931 },   { -0.30144546, 0.88111902, -0.36436233 },  { -0.21065895, 0.97645098, 0.04654349 },   { 0.21065895, 0.97645098, -0.04654349 } },
        { { 1.06198321, -1.41182377, -0.88520333 },  { 0.45289902, -0.81370915, -0.36436233 },  { 0.37416029, -0.58355744, -0.72073905 },  { 0.70718687, -0.32548366, -0.62765207 },  { 0.78592559, -0.55563536, -0.27127535 } },
        { { -0.32573480, -1.82231279, -0.47429751 }, { -0.21065895, -0.97645098, 0.04654349 },  { -0.56425239, -0.81370915, -0.13963047 }, { -0.64299111, -0.58355744, -0.49600720 }, { -0.40075105, -0.42081562, -0.81382604 }, { 0.02056686, -0.42081562, -0.90691302 },  { 0.37416029, -0.58355744, -0.72073905 }, { 0.45289902, -0.81370915, -0.36436233 }, { 0.21065895, -0.97645098, -0.04654349 } },
        { { -1.45396404, 1.00021747, -0.88892812 },  { -0.63447204, 0.62304523, -0.45744931 },  { -0.68412483, 0.25807379, -0.68218116 },  { -0.92636489, 0.09533196, -0.36436233 },  { -0.87671210, 0.46030340, -0.13963047 } },
        { { -0.06261328, 1.41452112, -1.28339190 },  { 0.11987244, 0.88111902, -0.45744931 },   { 0.38267937, 0.62304523, -0.68218116 },   { 0.33302657, 0.25807379, -0.90691302 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.42131791, 0.00000000, -0.90691302 },  { -0.68412483, 0.25807379, -0.68218116 }, { -0.63447204, 0.62304523, -0.45744931 }, { -0.30144546, 0.88111902, -0.36436233 } },
        { { -1.66191638, -0.08506674, -1.01737099 }, { -0.92636489, 0.09533196, -0.36436233 },  { -0.68412483, 0.25807379, -0.68218116 },  { -0.42131791, 0.00000000, -0.90691302 },  { -0.40075105, -0.42081562, -0.81382604 }, { -0.64299111, -0.58355744, -0.49600720 }, { -0.90579803, -0.32548366, -0.27127535 } },
        { { 0.73549408, 1.77276936, -0.34725118 },   { 0.21065895, 0.97645098, -0.04654349 },   { 0.56425239, 0.81370915, 0.13963047 },    { 0.82705931, 0.55563536, -0.08510138 },   { 0.73627280, 0.46030340, -0.49600720 },   { 0.38267937, 0.62304523, -0.68218116 },   { 0.11987244, 0.88111902, -0.45744931 } },
        { { 1.09914385, -0.50588236, -1.52977514 },  { 0.70718687, -0.32548366, -0.62765207 },  { 0.37416029, -0.58355744, -0.72073905 },  { 0.02056686, -0.42081562, -0.90691302 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.33302657, 0.25807379, -0.90691302 },   { 0.68662001, 0.09533196, -0.72073905 } },
        { { -0.63172571, -0.22094238, -1.85923283 }, { -0.42131791, 0.00000000, -0.90691302 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.02056686, -0.42081562, -0.90691302 },  { -0.40075105, -0.42081562, -0.81382604 } },
        { { 1.45396404, -1.00021747, 0.88892812 },   { 0.63447204, -0.62304523, 0.45744931 },   { 0.87671210, -0.46030340, 0.13963047 },   { 0.92636489, -0.09533196, 0.36436233 },   { 0.68412483, -0.25807379, 0.68218116 } },
        { { -1.06198321, 1.41182377, 0.88520333 },   { -0.45289902, 0.81370915, 0.36436233 },   { -0.78592559, 0.55563536, 0.27127535 },   { -0.70718687, 0.32548366, 0.62765207 },   { -0.37416029, 0.58355744, 0.72073905 } },
        { { -1.67762405, -0.92359828, -0.48701475 }, { -0.90579803, -0.32548366, -0.27127535 }, { -0.64299111, -0.58355744, -0.49600720 }, { -0.56425239, -0.81370915, -0.13963047 }, { -0.82705931, -0.55563536, 0.08510138 } },
        { { 1.24803822, 0.47250420, -1.45731946 },   { 0.68662001, 0.09533196, -0.72073905 },   { 0.33302657, 0.25807379, -0.90691302 },   { 0.38267937, 0.62304523, -0.68218116 },   { 0.73627280, 0.46030340, -0.49600720 } }
    },
    ["五角星交叉反棱柱"] = {
        { { 1.19795819, 0.93417236, -0.25962112 },   { 0.89442719, 0.00000000, -0.44721360 },  { -0.72360680, 0.52573111, -0.44721360 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.72360680, -0.52573111, 0.55278640 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.27639320, 0.85065081, -0.44721360 },  { 0.72360680, -0.52573111, 0.44721360 },  { -0.27639320, 0.85065081, 0.44721360 }, { 0.89442719, 0.00000000, -0.44721360 } },
        { { -0.79465447, -0.57735027, 1.18759247 },  { 0.00000000, 0.00000000, 1.00000000 },   { -0.72360680, 0.52573111, -0.44721360 }, { 0.27639320, -0.85065081, -0.44721360 } },
        { { 0.98224695, -0.00000000, 1.18759247 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.27639320, -0.85065081, -0.44721360 }, { 0.27639320, 0.85065081, -0.44721360 } },
        { { 1.50148919, -0.00000000, 0.34744088 },   { 0.89442719, 0.00000000, -0.44721360 },  { -0.27639320, 0.85065081, 0.44721360 },  { -0.27639320, -0.85065081, 0.44721360 } },
        { { 1.00000000, -0.32491970, 0.00000000 },   { 0.27639320, -0.85065081, -0.44721360 }, { -0.72360680, 0.52573111, -0.44721360 }, { -0.27639320, -0.85065081, 0.44721360 }, { 0.00000000, 0.00000000, -1.00000000 }, { -0.89442719, 0.00000000, 0.44721360 } },
        { { 0.46398568, 1.42800108, 0.34744088 },    { 0.27639320, 0.85065081, -0.44721360 },  { -0.89442719, 0.00000000, 0.44721360 },  { 0.72360680, -0.52573111, 0.44721360 } },
        { { 0.51826127, 1.42800108, 0.25962112 },    { -0.27639320, 0.85065081, 0.44721360 },  { 0.72360680, -0.52573111, 0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { 0.70683472, -0.57735027, -1.24186807 },  { 0.89442719, 0.00000000, -0.44721360 },  { -0.27639320, -0.85065081, 0.44721360 }, { -0.72360680, 0.52573111, -0.44721360 } },
        { { -0.33066880, -0.85065081, -1.24186807 }, { 0.27639320, -0.85065081, -0.44721360 }, { -0.89442719, 0.00000000, 0.44721360 },  { 0.27639320, 0.85065081, -0.44721360 } },
        { { -1.25864015, 0.85065081, 0.25962112 },   { -0.27639320, 0.85065081, 0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.27639320, -0.85065081, 0.44721360 } },
        { { -0.30353100, -0.93417236, -1.18759247 }, { 0.00000000, 0.00000000, -1.00000000 },  { 0.72360680, -0.52573111, 0.44721360 },  { -0.89442719, 0.00000000, 0.44721360 } }
    },
    ["五角柱"] = {
        { { 1.28366552, 0.58778525, 1.18390222 },    { 0.87371084, 0.00000000, 0.48644566 },   { 0.57185117, 0.81990936, -0.02710869 },   { -0.30185967, 0.81990936, 0.48644566 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.69515522, -0.38490780, -0.61090743 },  { 0.74856289, -0.56654344, -0.34450273 }, { 0.44670322, 0.25336593, -0.85805707 },   { 0.57185117, 0.81990936, -0.02710869 },   { 0.87371084, 0.00000000, 0.48644566 } },
        { { 0.27400166, 1.62892636, -0.53384054 },   { 0.57185117, 0.81990936, -0.02710869 },  { 0.44670322, 0.25336593, -0.85805707 },   { -0.50435329, -0.09677717, -0.85805707 }, { -0.96699060, 0.25336593, -0.02710869 },  { -0.30185967, 0.81990936, 0.48644566 } },
        { { -1.80538276, -0.22216233, -0.29351339 }, { -0.96699060, 0.25336593, -0.02710869 }, { -0.50435329, -0.09677717, -0.85805707 }, { -0.20249362, -0.91668654, -0.34450273 }, { -0.66513093, -0.56654344, 0.48644566 } },
        { { 1.17156035, -0.80901699, 0.99317751 },   { 0.87371084, 0.00000000, 0.48644566 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.66513093, -0.56654344, 0.48644566 },  { -0.20249362, -0.91668654, -0.34450273 }, { 0.74856289, -0.56654344, -0.34450273 } },
        { { 0.92363444, -1.04207169, -1.20660645 },  { 0.74856289, -0.56654344, -0.34450273 }, { -0.20249362, -0.91668654, -0.34450273 }, { -0.50435329, -0.09677717, -0.85805707 }, { 0.44670322, 0.25336593, -0.85805707 } },
        { { -0.99508607, 1.00154499, 1.18390222 },   { -0.30185967, 0.81990936, 0.48644566 },  { -0.96699060, 0.25336593, -0.02710869 },  { -0.66513093, -0.56654344, 0.48644566 },  { 0.00000000, 0.00000000, 1.00000000 } }
    },
    ["二十面体"] = {
        { { 1.38555066, 0.35682209, 1.24186807 },    { 0.89442719, 0.00000000, 0.44721360 },    { 0.27639320, 0.85065081, 0.44721360 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.07104767, -1.42800108, 0.63480607 },   { 0.27639320, -0.85065081, 0.44721360 },   { 0.72360680, -0.52573111, -0.44721360 },  { 0.89442719, 0.00000000, 0.44721360 } },
        { { 1.68908166, 0.57735027, 0.63480607 },    { 0.89442719, 0.00000000, 0.44721360 },    { 0.72360680, 0.52573111, -0.44721360 },   { 0.27639320, 0.85065081, 0.44721360 } },
        { { -0.02713780, 1.78482317, 0.63480607 },   { 0.27639320, 0.85065081, 0.44721360 },    { -0.27639320, 0.85065081, -0.44721360 },  { -0.72360680, 0.52573111, 0.44721360 } },
        { { -1.70585374, 0.52573111, 0.63480607 },   { -0.72360680, 0.52573111, 0.44721360 },   { -0.89442719, 0.00000000, -0.44721360 },  { -0.72360680, -0.52573111, 0.44721360 } },
        { { -1.02713780, -1.45990347, 0.63480607 },  { -0.72360680, -0.52573111, 0.44721360 },  { -0.27639320, -0.85065081, -0.44721360 }, { 0.27639320, -0.85065081, 0.44721360 } },
        { { 1.87667414, 0.00000000, 0.25962112 },    { 0.89442719, 0.00000000, 0.44721360 },    { 0.72360680, -0.52573111, -0.44721360 },  { 0.72360680, 0.52573111, -0.44721360 } },
        { { 0.57992420, 1.78482317, 0.25962112 },    { 0.27639320, 0.85065081, 0.44721360 },    { 0.72360680, 0.52573111, -0.44721360 },   { -0.27639320, 0.85065081, -0.44721360 } },
        { { -1.51826127, 1.10308138, 0.25962112 },   { -0.72360680, 0.52573111, 0.44721360 },   { -0.27639320, 0.85065081, -0.44721360 },  { -0.89442719, 0.00000000, -0.44721360 } },
        { { -1.51826127, -1.10308138, 0.25962112 },  { -0.72360680, -0.52573111, 0.44721360 },  { -0.89442719, 0.00000000, -0.44721360 },  { -0.27639320, -0.85065081, -0.44721360 } },
        { { 0.91119927, -1.10308138, -1.24186807 },  { 0.72360680, -0.52573111, -0.44721360 },  { -0.27639320, -0.85065081, -0.44721360 }, { 0.00000000, 0.00000000, -1.00000000 } },
        { { 0.08880073, 1.42800108, 1.24186807 },    { 0.27639320, 0.85065081, 0.44721360 },    { -0.72360680, 0.52573111, 0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.02713780, -1.78482317, -0.63480607 },  { -0.27639320, -0.85065081, -0.44721360 }, { 0.72360680, -0.52573111, -0.44721360 },  { 0.27639320, -0.85065081, 0.44721360 } },
        { { 1.33066880, -0.52573111, -1.24186807 },  { 0.72360680, -0.52573111, -0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.72360680, 0.52573111, -0.44721360 } },
        { { 0.91119927, 1.10308138, -1.24186807 },   { 0.72360680, 0.52573111, -0.44721360 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.27639320, 0.85065081, -0.44721360 } },
        { { -0.76751668, 1.20747290, -1.24186807 },  { -0.27639320, 0.85065081, -0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.89442719, 0.00000000, -0.44721360 } },
        { { -1.38555066, -0.35682209, -1.24186807 }, { -0.89442719, 0.00000000, -0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.27639320, -0.85065081, -0.44721360 } },
        { { -1.33066880, 0.52573111, 1.24186807 },   { -0.72360680, 0.52573111, 0.44721360 },   { -0.72360680, -0.52573111, 0.44721360 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.91119927, -1.10308138, 1.24186807 },  { -0.72360680, -0.52573111, 0.44721360 },  { 0.27639320, -0.85065081, 0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.38555066, -0.35682209, 1.24186807 },   { 0.89442719, 0.00000000, 0.44721360 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.27639320, -0.85065081, 0.44721360 } }
    },
    ["小斜方截半立方体"] = {
        { { 0.99780000, 0.38268343, 1.60737705 },    { 0.66759922, 0.00000000, 0.74452084 },    { 0.56983158, 0.66040155, 0.48904168 },    { -0.09776764, 0.66040155, 0.74452084 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.46372034, -0.93099960, 0.84644842 },   { 0.56983158, -0.66040155, 0.48904168 },   { 0.87499571, -0.46697442, -0.12773958 },  { 0.97276335, 0.19342714, 0.12773958 },    { 0.66759922, 0.00000000, 0.74452084 } },
        { { 0.70660522, 1.58428108, 0.84644842 },    { 0.56983158, 0.66040155, 0.48904168 },    { 0.33379961, 0.93394883, -0.12773958 },   { -0.33379961, 0.93394883, 0.12773958 },   { -0.09776764, 0.66040155, 0.74452084 } },
        { { -0.66145563, 1.31368303, 1.24997030 },   { -0.09776764, 0.66040155, 0.74452084 },   { -0.33379961, 0.93394883, 0.12773958 },   { -0.87499571, 0.46697442, 0.12773958 },   { -0.63896374, 0.19342714, 0.74452084 } },
        { { -1.16427179, -1.22131890, 0.98721194 },  { -0.73673139, -0.46697442, 0.48904168 },  { -0.33379961, -0.93394883, 0.12773958 },  { -0.09776764, -0.66040155, 0.74452084 } },
        { { 1.47642264, 0.31245971, 1.24269110 },    { 0.66759922, 0.00000000, 0.74452084 },    { 0.97276335, 0.19342714, 0.12773958 },    { 0.56983158, 0.66040155, 0.48904168 } },
        { { 0.99780000, -0.38268343, 1.60737705 },   { 0.66759922, 0.00000000, 0.74452084 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.09776764, -0.66040155, 0.74452084 },  { 0.56983158, -0.66040155, 0.48904168 } },
        { { -1.57291257, 0.19342714, 1.10192758 },   { -0.63896374, 0.19342714, 0.74452084 },   { -0.87499571, 0.46697442, 0.12773958 },   { -0.97276335, -0.19342714, -0.12773958 }, { -0.73673139, -0.46697442, 0.48904168 } },
        { { 1.16427179, 1.22131890, -0.98721194 },   { 0.73673139, 0.46697442, -0.48904168 },   { 0.09776764, 0.66040155, -0.74452084 },   { 0.33379961, 0.93394883, -0.12773958 } },
        { { 1.22072240, -1.41474603, 0.57451418 },   { 0.56983158, -0.66040155, 0.48904168 },   { 0.33379961, -0.93394883, -0.12773958 },  { 0.87499571, -0.46697442, -0.12773958 } },
        { { 1.06587809, 0.07717091, -1.60737705 },   { 0.63896374, -0.19342714, -0.74452084 },  { -0.00000000, 0.00000000, -1.00000000 },  { 0.09776764, 0.66040155, -0.74452084 },   { 0.73673139, 0.46697442, -0.48904168 } },
        { { -0.47057325, -1.85782836, -0.22966716 }, { -0.33379961, -0.93394883, 0.12773958 },  { -0.56983158, -0.66040155, -0.48904168 }, { 0.09776764, -0.66040155, -0.74452084 },  { 0.33379961, -0.93394883, -0.12773958 } },
        { { -0.23243313, 1.04308498, -1.60737705 },  { 0.09776764, 0.66040155, -0.74452084 },   { -0.00000000, 0.00000000, -1.00000000 },  { -0.66759922, 0.00000000, -0.74452084 },  { -0.56983158, 0.66040155, -0.48904168 } },
        { { -1.76888447, 0.73757247, -0.22966716 },  { -0.87499571, 0.46697442, 0.12773958 },   { -0.56983158, 0.66040155, -0.48904168 },  { -0.66759922, 0.00000000, -0.74452084 },  { -0.97276335, -0.19342714, -0.12773958 } },
        { { -1.78158677, -0.50588685, -0.62590985 }, { -0.97276335, -0.19342714, -0.12773958 }, { -0.66759922, 0.00000000, -0.74452084 },  { -0.56983158, -0.66040155, -0.48904168 } },
        { { 1.43868369, -1.12025590, -0.63318905 },  { 0.87499571, -0.46697442, -0.12773958 },  { 0.33379961, -0.93394883, -0.12773958 },  { 0.09776764, -0.66040155, -0.74452084 },  { 0.63896374, -0.19342714, -0.74452084 } },
        { { 0.90857155, -0.50588685, -1.65538886 },  { 0.63896374, -0.19342714, -0.74452084 },  { 0.09776764, -0.66040155, -0.74452084 },  { -0.00000000, 0.00000000, -1.00000000 } },
        { { -0.36737545, 0.97286127, 1.65538886 },   { -0.09776764, 0.66040155, 0.74452084 },   { -0.63896374, 0.19342714, 0.74452084 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.19702597, -1.85782836, 0.48514633 },  { -0.33379961, -0.93394883, 0.12773958 },  { 0.33379961, -0.93394883, -0.12773958 },  { 0.56983158, -0.66040155, 0.48904168 },   { -0.09776764, -0.66040155, 0.74452084 } },
        { { 1.72987847, 0.84670862, 0.12773958 },    { 0.97276335, 0.19342714, 0.12773958 },    { 0.73673139, 0.46697442, -0.48904168 },   { 0.33379961, 0.93394883, -0.12773958 },   { 0.56983158, 0.66040155, 0.48904168 } },
        { { 1.80894454, -0.46697442, -0.48514633 },  { 0.87499571, -0.46697442, -0.12773958 },  { 0.63896374, -0.19342714, -0.74452084 },  { 0.73673139, 0.46697442, -0.48904168 },   { 0.97276335, 0.19342714, 0.12773958 } },
        { { 0.19702597, 1.85782836, -0.48514633 },   { 0.33379961, 0.93394883, -0.12773958 },   { 0.09776764, 0.66040155, -0.74452084 },   { -0.56983158, 0.66040155, -0.48904168 },  { -0.33379961, 0.93394883, 0.12773958 } },
        { { -1.72987847, -0.84670862, -0.12773958 }, { -0.97276335, -0.19342714, -0.12773958 }, { -0.56983158, -0.66040155, -0.48904168 }, { -0.33379961, -0.93394883, 0.12773958 },  { -0.73673139, -0.46697442, 0.48904168 } },
        { { -0.98469043, 1.68829331, 0.04226708 },   { -0.33379961, 0.93394883, 0.12773958 },   { -0.56983158, 0.66040155, -0.48904168 },  { -0.87499571, 0.46697442, 0.12773958 } },
        { { -0.99780000, -0.38268343, -1.60737705 }, { -0.66759922, 0.00000000, -0.74452084 },  { -0.00000000, 0.00000000, -1.00000000 },  { 0.09776764, -0.66040155, -0.74452084 },  { -0.56983158, -0.66040155, -0.48904168 } },
        { { -1.06587809, -0.07717091, 1.60737705 },  { -0.63896374, 0.19342714, 0.74452084 },   { -0.73673139, -0.46697442, 0.48904168 },  { -0.09776764, -0.66040155, 0.74452084 },  { 0.00000000, 0.00000000, 1.00000000 } }
    },
    ["大截角截半二十面体"] = {
        { { 1.30131578, 0.40824829, 1.31589765 },    { 0.85412996, 0.00000000, 0.52005962 },    { 0.40384418, 0.85059798, 0.33673871 },    { -0.17199386, 0.32489952, 0.92997764 },   { 0.63417940, -0.20079894, 0.74665673 },   { 0.71177497, 0.64979903, 0.26671635 },    { -0.14235499, 0.64979903, 0.74665673 },   { 0.30793079, -0.20079894, 0.92997764 },   { 0.88376883, 0.32489952, 0.33673871 },    { 0.07759557, 0.85059798, 0.52005962 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.76450134, 0.25965144, -0.51129185 },   { 0.87667319, -0.19493971, -0.43982114 },  { 0.42638741, 0.65565827, -0.62314205 },   { 0.40384418, 0.85059798, 0.33673871 },    { 0.85412996, 0.00000000, 0.52005962 } },
        { { 1.14429128, 0.97373218, -0.37820481 },   { 0.88376883, 0.32489952, 0.33673871 },    { 0.85835536, -0.39573865, -0.32652258 },  { 0.02676862, -0.59067836, -0.80646296 },  { -0.77940464, -0.06497990, -0.62314205 }, { -0.75399117, 0.65565827, 0.04011924 },   { 0.07759557, 0.85059798, 0.52005962 } },
        { { -1.75084868, 0.72539540, 0.00254487 },   { -0.75399117, 0.65565827, 0.04011924 },   { -0.77940464, -0.06497990, -0.62314205 }, { -0.84129382, -0.47019900, 0.26671635 },  { -0.77763073, 0.50087835, 0.38001491 },   { -0.75508751, 0.30593864, -0.57986585 },  { -0.83268307, -0.54465934, -0.09992547 }, { -0.80726960, 0.17597883, 0.56333582 },   { -0.74538042, 0.58119792, -0.32652258 },  { -0.80904351, -0.38987942, -0.43982114 }, { -0.83158674, -0.19493971, 0.52005962 } },
        { { 0.96667846, -0.97324899, 0.72035750 },   { 0.85412996, 0.00000000, 0.52005962 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.83158674, -0.19493971, 0.52005962 },  { -0.80904351, -0.38987942, -0.43982114 }, { 0.04508645, -0.38987942, -0.91976152 },  { 0.87667319, -0.19493971, -0.43982114 } },
        { { 1.36300513, -0.12520258, -1.31080792 },  { 0.87667319, -0.19493971, -0.43982114 },  { 0.04508645, -0.38987942, -0.91976152 },  { 0.10874954, 0.58119792, -0.80646296 },   { 0.90099032, 0.17597883, -0.39654494 },   { 0.34769550, -0.54465934, -0.76318677 },  { -0.10259028, 0.30593864, -0.94650768 },  { 0.72899646, 0.50087835, -0.46656730 },   { 0.66533337, -0.47019900, -0.57986585 },  { -0.12690741, -0.06497990, -0.98978388 }, { 0.42638741, 0.65565827, -0.62314205 } },
        { { -0.78845798, -0.80933935, 1.47160015 },  { -0.72528868, -0.39573865, 0.56333582 },  { 0.08088458, -0.92143711, 0.38001491 },   { 0.63417940, -0.20079894, 0.74665673 },   { -0.17199386, 0.32489952, 0.92997764 } },
        { { -1.29458218, -0.25723151, -1.30391415 }, { -0.80904351, -0.38987942, -0.43982114 }, { -0.74538042, 0.58119792, -0.32652258 },  { 0.10874954, 0.58119792, -0.80646296 },   { 0.04508645, -0.38987942, -0.91976152 } },
        { { -0.53797061, -1.32622230, -1.18068845 }, { 0.02676862, -0.59067836, -0.80646296 },  { -0.03512056, -0.99589746, 0.08339544 },  { -0.84129382, -0.47019900, 0.26671635 },  { -0.77940464, -0.06497990, -0.62314205 } },
        { { -0.97994981, 0.29613010, 1.16301380 },   { -0.14235499, 0.64979903, 0.74665673 },   { -0.61805425, 0.77975884, -0.09992547 },  { -0.64346772, 0.05912067, -0.76318677 },  { -0.19318194, -0.79147731, -0.57986585 }, { 0.28251731, -0.92143711, 0.26671635 },   { 0.30793079, -0.20079894, 0.92997764 } },
        { { 0.68557285, -1.76457091, -0.08919324 },  { 0.28251731, -0.92143711, 0.26671635 },   { -0.19318194, -0.79147731, -0.57986585 }, { 0.67665441, -0.34609843, -0.64988821 },  { 0.61476523, -0.75131752, 0.23997019 },   { -0.21682150, -0.94625723, -0.23997019 }, { 0.35901654, -0.42055877, -0.83320912 },  { 0.83471580, -0.55051858, 0.01337308 },   { -0.03512056, -0.99589746, 0.08339544 },  { 0.02676862, -0.59067836, -0.80646296 },  { 0.85835536, -0.39573865, -0.32652258 } },
        { { -0.57331625, 1.05456441, 0.97969288 },   { -0.80726960, 0.17597883, 0.56333582 },   { -0.01502882, -0.22924026, 0.97325384 },  { 0.83910114, -0.22924026, 0.49331346 },   { 0.90099032, 0.17597883, -0.39654494 },   { 0.10874954, 0.58119792, -0.80646296 },   { -0.74538042, 0.58119792, -0.32652258 } },
        { { -0.91813575, 0.97373218, 0.78068442 },   { -0.17199386, 0.32489952, 0.92997764 },   { 0.40384418, 0.85059798, 0.33673871 },    { 0.42638741, 0.65565827, -0.62314205 },   { -0.12690741, -0.06497990, -0.98978388 }, { -0.70274546, -0.59067836, -0.39654494 }, { -0.72528868, -0.39573865, 0.56333582 } },
        { { 1.49364965, 0.37696233, 0.16584895 },    { 0.72899646, 0.50087835, -0.46656730 },   { 0.21682150, 0.94625723, 0.23997019 },    { -0.35901654, 0.42055877, 0.83320912 },   { -0.42267963, -0.55051858, 0.71991057 },  { 0.08949533, -0.99589746, 0.01337308 },   { 0.66533337, -0.47019900, -0.57986585 } },
        { { -0.42411063, -1.83903125, 0.17254069 },  { 0.08949533, -0.99589746, 0.01337308 },   { -0.42267963, -0.55051858, 0.71991057 },  { -0.89837888, -0.42055877, -0.12667164 }, { -0.09220562, -0.94625723, -0.30999255 }, { -0.11474885, -0.75131752, 0.64988821 },  { -0.90698963, -0.34609843, 0.23997019 },  { -0.39481467, -0.79147731, -0.46656730 }, { 0.08088458, -0.92143711, 0.38001491 },   { -0.72528868, -0.39573865, 0.56333582 },  { -0.70274546, -0.59067836, -0.39654494 } },
        { { 0.30105562, 1.77092206, -0.46422382 },   { 0.23607572, 0.77975884, -0.57986585 },   { -0.61805425, 0.77975884, -0.09992547 },  { -0.14235499, 0.64979903, 0.74665673 },   { 0.71177497, 0.64979903, 0.26671635 } },
        { { 1.66194939, -0.76581233, 0.30620072 },   { 0.83910114, -0.22924026, 0.49331346 },   { 0.28580632, -0.94987844, 0.12667164 },   { 0.34769550, -0.54465934, -0.76318677 },  { 0.90099032, 0.17597883, -0.39654494 } },
        { { -0.36739392, 1.81444908, 0.12287980 },   { 0.09220562, 0.94625723, 0.30999255 },    { 0.11474885, 0.75131752, -0.64988821 },   { -0.75508751, 0.30593864, -0.57986585 },  { -0.77763073, 0.50087835, 0.38001491 } },
        { { -0.62045821, -0.13985120, -1.74292181 }, { -0.64346772, 0.05912067, -0.76318677 },  { 0.22636863, 0.50449955, -0.83320912 },   { 0.67665441, -0.34609843, -0.64988821 },  { -0.19318194, -0.79147731, -0.57986585 } },
        { { -0.14278619, 1.41368123, -1.25411066 },  { 0.23607572, 0.77975884, -0.57986585 },   { -0.31721911, 0.05912067, -0.94650768 },  { -0.82939406, 0.50449955, -0.23997019 },  { 0.04044229, 0.94987844, -0.30999255 },   { 0.01502882, 0.22924026, -0.97325384 },   { -0.83910114, 0.22924026, -0.49331346 },  { -0.28580632, 0.94987844, -0.12667164 },  { 0.22636863, 0.50449955, -0.83320912 },   { -0.64346772, 0.05912067, -0.76318677 },  { -0.61805425, 0.77975884, -0.09992547 } },
        { { -0.56959739, -0.18972541, -1.42834129 }, { -0.75508751, 0.30593864, -0.57986585 },  { 0.11474885, 0.75131752, -0.64988821 },   { 0.90698963, 0.34609843, -0.23997019 },   { 0.82939406, -0.50449955, 0.23997019 },   { -0.04044229, -0.94987844, 0.30999255 },  { -0.83268307, -0.54465934, -0.09992547 } },
        { { 0.33841962, -1.58380083, 0.98423735 },   { -0.04044229, -0.94987844, 0.30999255 },  { 0.82939406, -0.50449955, 0.23997019 },   { 0.31721911, -0.05912067, 0.94650768 },   { -0.23607572, -0.77975884, 0.57986585 },  { 0.61805425, -0.77975884, 0.09992547 },   { 0.64346772, -0.05912067, 0.76318677 },   { -0.22636863, -0.50449955, 0.83320912 },  { 0.28580632, -0.94987844, 0.12667164 },   { 0.83910114, -0.22924026, 0.49331346 },   { -0.01502882, -0.22924026, 0.97325384 } },
        { { 1.50299726, 0.29613010, -0.23216798 },   { 0.71177497, 0.64979903, 0.26671635 },    { 0.63417940, -0.20079894, 0.74665673 },   { 0.08088458, -0.92143711, 0.38001491 },   { -0.39481467, -0.79147731, -0.46656730 }, { -0.31721911, 0.05912067, -0.94650768 },  { 0.23607572, 0.77975884, -0.57986585 } },
        { { -0.63513031, 0.37696233, 1.36202226 },   { -0.77763073, 0.50087835, 0.38001491 },   { -0.84129382, -0.47019900, 0.26671635 },  { -0.03512056, -0.99589746, 0.08339544 },  { 0.83471580, -0.55051858, 0.01337308 },   { 0.89837888, 0.42055877, 0.12667164 },    { 0.09220562, 0.94625723, 0.30999255 } },
        { { -1.23081343, 0.42055877, 1.32307665 },   { -0.35901654, 0.42055877, 0.83320912 },   { -0.83471580, 0.55051858, -0.01337308 },  { -0.89837888, -0.42055877, -0.12667164 }, { -0.42267963, -0.55051858, 0.71991057 } },
        { { -0.47347871, -1.04032339, -1.04601191 }, { 0.34769550, -0.54465934, -0.76318677 },  { 0.28580632, -0.94987844, 0.12667164 },   { -0.22636863, -0.50449955, 0.83320912 },  { -0.67665441, 0.34609843, 0.64988821 },   { -0.61476523, 0.75131752, -0.23997019 },  { -0.10259028, 0.30593864, -0.94650768 } },
        { { -1.01782077, 1.59445132, 0.11593940 },   { -0.61476523, 0.75131752, -0.23997019 },  { -0.67665441, 0.34609843, 0.64988821 },   { 0.19318194, 0.79147731, 0.57986585 },    { -0.28251731, 0.92143711, -0.26671635 },  { -0.85835536, 0.39573865, 0.32652258 },   { -0.02676862, 0.59067836, 0.80646296 },   { 0.03512056, 0.99589746, -0.08339544 },   { -0.83471580, 0.55051858, -0.01337308 },  { -0.35901654, 0.42055877, 0.83320912 },   { 0.21682150, 0.94625723, 0.23997019 } },
        { { -0.30023896, -0.25565347, 1.49836365 },  { -0.11474885, -0.75131752, 0.64988821 },  { 0.75508751, -0.30593864, 0.57986585 },   { 0.83268307, 0.54465934, 0.09992547 },    { 0.04044229, 0.94987844, -0.30999255 },   { -0.82939406, 0.50449955, -0.23997019 },  { -0.90698963, -0.34609843, 0.23997019 } },
        { { -0.98147470, -0.82234122, -0.87238644 }, { -0.21682150, -0.94625723, -0.23997019 }, { -0.72899646, -0.50087835, 0.46656730 },  { -0.66533337, 0.47019900, 0.57986585 },   { -0.08949533, 0.99589746, -0.01337308 },  { 0.42267963, 0.55051858, -0.71991057 },   { 0.35901654, -0.42055877, -0.83320912 } },
        { { 0.93628558, 1.39365237, -0.87907818 },   { 0.42267963, 0.55051858, -0.71991057 },   { -0.08949533, 0.99589746, -0.01337308 },  { 0.70274546, 0.59067836, 0.39654494 },    { 0.72528868, 0.39573865, -0.56333582 },   { -0.08088458, 0.92143711, -0.38001491 },  { 0.39481467, 0.79147731, 0.46656730 },    { 0.90698963, 0.34609843, -0.23997019 },   { 0.11474885, 0.75131752, -0.64988821 },   { 0.09220562, 0.94625723, 0.30999255 },    { 0.89837888, 0.42055877, 0.12667164 } },
        { { 0.02338971, -1.17413048, 1.43637520 },   { 0.10259028, -0.30593864, 0.94650768 },   { -0.72899646, -0.50087835, 0.46656730 },  { -0.21682150, -0.94625723, -0.23997019 }, { 0.61476523, -0.75131752, 0.23997019 } },
        { { 1.75577700, 0.54507029, 0.24989733 },    { 0.90698963, 0.34609843, -0.23997019 },   { 0.39481467, 0.79147731, 0.46656730 },    { 0.31721911, -0.05912067, 0.94650768 },   { 0.82939406, -0.50449955, 0.23997019 } },
        { { 1.43593945, -0.25565347, 0.52279534 },   { 0.61476523, -0.75131752, 0.23997019 },   { 0.67665441, -0.34609843, -0.64988821 },  { 0.22636863, 0.50449955, -0.83320912 },   { -0.28580632, 0.94987844, -0.12667164 },  { -0.34769550, 0.54465934, 0.76318677 },   { 0.10259028, -0.30593864, 0.94650768 } },
        { { 1.23723027, -1.36907019, -0.19290216 },  { 0.77763073, -0.50087835, -0.38001491 },  { 0.75508751, -0.30593864, 0.57986585 },   { -0.11474885, -0.75131752, 0.64988821 },  { -0.09220562, -0.94625723, -0.30999255 } },
        { { -0.24937814, -0.30552769, 1.81294417 },  { -0.22636863, -0.50449955, 0.83320912 },  { 0.64346772, -0.05912067, 0.76318677 },   { 0.19318194, 0.79147731, 0.57986585 },    { -0.67665441, 0.34609843, 0.64988821 } },
        { { 1.42043182, 1.08123141, -0.50558408 },   { 0.83268307, 0.54465934, 0.09992547 },    { 0.80726960, -0.17597883, -0.56333582 },  { 0.01502882, 0.22924026, -0.97325384 },   { 0.04044229, 0.94987844, -0.30999255 } },
        { { 1.77448824, -0.57061548, -0.34244053 },  { 0.77763073, -0.50087835, -0.38001491 },  { 0.84129382, 0.47019900, -0.26671635 },   { 0.77940464, 0.06497990, 0.62314205 },    { 0.75399117, -0.65565827, -0.04011924 },  { 0.83158674, 0.19493971, -0.52005962 },   { 0.80904351, 0.38987942, 0.43982114 },    { 0.74538042, -0.58119792, 0.32652258 },   { 0.80726960, -0.17597883, -0.56333582 },  { 0.83268307, 0.54465934, 0.09992547 },    { 0.75508751, -0.30593864, 0.57986585 } },
        { { 1.45564906, -0.42608991, -0.31643159 },  { 0.61805425, -0.77975884, 0.09992547 },   { 0.14235499, -0.64979903, -0.74665673 },  { -0.30793079, 0.20079894, -0.92997764 },  { -0.28251731, 0.92143711, -0.26671635 },  { 0.19318194, 0.79147731, 0.57986585 },    { 0.64346772, -0.05912067, 0.76318677 } },
        { { -0.63939424, 1.20574293, 1.25684612 },   { -0.66533337, 0.47019900, 0.57986585 },   { 0.12690741, 0.06497990, 0.98978388 },    { 0.70274546, 0.59067836, 0.39654494 },    { -0.08949533, 0.99589746, -0.01337308 } },
        { { -0.38374166, -0.37567577, 1.81749446 },  { 0.10259028, -0.30593864, 0.94650768 },   { -0.34769550, 0.54465934, 0.76318677 },   { -0.90099032, -0.17597883, 0.39654494 },  { -0.10874954, -0.58119792, 0.80646296 },  { -0.04508645, 0.38987942, 0.91976152 },   { -0.87667319, 0.19493971, 0.43982114 },   { -0.42638741, -0.65565827, 0.62314205 },  { 0.12690741, 0.06497990, 0.98978388 },    { -0.66533337, 0.47019900, 0.57986585 },   { -0.72899646, -0.50087835, 0.46656730 } },
        { { -0.87210687, 1.27510605, 0.11886943 },   { -0.08088458, 0.92143711, -0.38001491 },  { -0.63417940, 0.20079894, -0.74665673 },  { -0.71177497, -0.64979903, -0.26671635 }, { -0.23607572, -0.77975884, 0.57986585 },  { 0.31721911, -0.05912067, 0.94650768 },   { 0.39481467, 0.79147731, 0.46656730 } },
        { { -0.21892454, -0.64934532, -1.38961091 }, { 0.01502882, 0.22924026, -0.97325384 },   { 0.80726960, -0.17597883, -0.56333582 },  { 0.74538042, -0.58119792, 0.32652258 },   { -0.10874954, -0.58119792, 0.80646296 },  { -0.90099032, -0.17597883, 0.39654494 },  { -0.83910114, 0.22924026, -0.49331346 } },
        { { -0.77675487, -1.64096225, -0.38235839 }, { -0.71177497, -0.64979903, -0.26671635 }, { 0.14235499, -0.64979903, -0.74665673 },  { 0.61805425, -0.77975884, 0.09992547 },   { -0.23607572, -0.77975884, 0.57986585 } },
        { { -0.23470604, -0.82234122, -1.29199991 }, { -0.09220562, -0.94625723, -0.30999255 }, { -0.89837888, -0.42055877, -0.12667164 }, { -0.83471580, 0.55051858, -0.01337308 },  { 0.03512056, 0.99589746, -0.08339544 },   { 0.84129382, 0.47019900, -0.26671635 },   { 0.77763073, -0.50087835, -0.38001491 } },
        { { -1.11887781, -0.25309401, 1.04146610 },  { -0.85835536, 0.39573865, 0.32652258 },   { -0.88376883, -0.32489952, -0.33673871 }, { -0.07759557, -0.85059798, -0.52005962 }, { 0.75399117, -0.65565827, -0.04011924 },  { 0.77940464, 0.06497990, 0.62314205 },    { -0.02676862, 0.59067836, 0.80646296 } },
        { { -1.11655837, 0.61439964, -1.34837446 },  { -0.30793079, 0.20079894, -0.92997764 },  { -0.88376883, -0.32489952, -0.33673871 }, { -0.85835536, 0.39573865, 0.32652258 },   { -0.28251731, 0.92143711, -0.26671635 } },
        { { -1.15896079, -1.05804732, -1.06255438 }, { -0.71177497, -0.64979903, -0.26671635 }, { -0.63417940, 0.20079894, -0.74665673 },  { 0.17199386, -0.32489952, -0.92997764 },  { -0.40384418, -0.85059798, -0.33673871 }, { -0.85412996, -0.00000000, -0.52005962 }, { 0.00000000, -0.00000000, -1.00000000 },  { -0.07759557, -0.85059798, -0.52005962 }, { -0.88376883, -0.32489952, -0.33673871 }, { -0.30793079, 0.20079894, -0.92997764 },  { 0.14235499, -0.64979903, -0.74665673 } },
        { { 0.23516316, 0.08870118, -1.83824198 },   { 0.17199386, -0.32489952, -0.92997764 },  { -0.63417940, 0.20079894, -0.74665673 },  { -0.08088458, 0.92143711, -0.38001491 },  { 0.72528868, 0.39573865, -0.56333582 } },
        { { 1.23091910, -0.71384583, 1.19061559 },   { 0.74538042, -0.58119792, 0.32652258 },   { 0.80904351, 0.38987942, 0.43982114 },    { -0.04508645, 0.38987942, 0.91976152 },   { -0.10874954, -0.58119792, 0.80646296 } },
        { { 1.47143057, -0.25309401, -0.41404259 },  { 0.72528868, 0.39573865, -0.56333582 },   { 0.70274546, 0.59067836, 0.39654494 },    { 0.12690741, 0.06497990, 0.98978388 },    { -0.42638741, -0.65565827, 0.62314205 },  { -0.40384418, -0.85059798, -0.33673871 }, { 0.17199386, -0.32489952, -0.92997764 } },
        { { 0.44517328, -1.30518913, -1.24121121 },  { -0.07759557, -0.85059798, -0.52005962 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.83158674, 0.19493971, -0.52005962 },   { 0.75399117, -0.65565827, -0.04011924 } },
        { { 0.71903824, 1.16818870, -0.72035750 },   { 0.83158674, 0.19493971, -0.52005962 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.85412996, -0.00000000, -0.52005962 }, { -0.87667319, 0.19493971, 0.43982114 },   { -0.04508645, 0.38987942, 0.91976152 },   { 0.80904351, 0.38987942, 0.43982114 } },
        { { -0.44517328, 1.30518913, 1.24121121 },   { 0.07759557, 0.85059798, 0.52005962 },    { -0.75399117, 0.65565827, 0.04011924 },   { -0.83158674, -0.19493971, 0.52005962 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.11655837, -0.61439964, 1.34837446 },   { 0.30793079, -0.20079894, 0.92997764 },   { 0.28251731, -0.92143711, 0.26671635 },   { 0.85835536, -0.39573865, -0.32652258 },  { 0.88376883, 0.32489952, 0.33673871 } },
        { { 0.63939424, -1.20574293, -1.25684612 },  { 0.66533337, -0.47019900, -0.57986585 },  { 0.08949533, -0.99589746, 0.01337308 },   { -0.70274546, -0.59067836, -0.39654494 }, { -0.12690741, -0.06497990, -0.98978388 } },
        { { -1.42043182, -1.08123141, 0.50558408 },  { -0.83268307, -0.54465934, -0.09992547 }, { -0.04044229, -0.94987844, 0.30999255 },  { -0.01502882, -0.22924026, 0.97325384 },  { -0.80726960, 0.17597883, 0.56333582 } },
        { { -0.02338971, 1.17413048, -1.43637520 },  { -0.10259028, 0.30593864, -0.94650768 },  { -0.61476523, 0.75131752, -0.23997019 },  { 0.21682150, 0.94625723, 0.23997019 },    { 0.72899646, 0.50087835, -0.46656730 } },
        { { -1.75577700, -0.54507029, -0.24989733 }, { -0.90698963, -0.34609843, 0.23997019 },  { -0.82939406, 0.50449955, -0.23997019 },  { -0.31721911, 0.05912067, -0.94650768 },  { -0.39481467, -0.79147731, -0.46656730 } },
        { { 1.23081343, -0.42055877, -1.32307665 },  { 0.35901654, -0.42055877, -0.83320912 },  { 0.42267963, 0.55051858, -0.71991057 },   { 0.89837888, 0.42055877, 0.12667164 },    { 0.83471580, -0.55051858, 0.01337308 } },
        { { -1.66194939, 0.76581233, -0.30620072 },  { -0.83910114, 0.22924026, -0.49331346 },  { -0.90099032, -0.17597883, 0.39654494 },  { -0.34769550, 0.54465934, 0.76318677 },   { -0.28580632, 0.94987844, -0.12667164 } },
        { { 0.53797061, 1.32622230, 1.18068845 },    { -0.02676862, 0.59067836, 0.80646296 },   { 0.77940464, 0.06497990, 0.62314205 },    { 0.84129382, 0.47019900, -0.26671635 },   { 0.03512056, 0.99589746, -0.08339544 } },
        { { -1.76450134, -0.25965144, 0.51129185 },  { -0.87667319, 0.19493971, 0.43982114 },   { -0.85412996, -0.00000000, -0.52005962 }, { -0.40384418, -0.85059798, -0.33673871 }, { -0.42638741, -0.65565827, 0.62314205 } }
    },
    ["小十二面二十面体"] = {
        { { 0.65948848, 0.93417236, 1.17272200 },    { 0.55585086, 0.00000000, 0.83128203 },    { 0.91290185, 0.12183332, 0.38957266 },    { 0.93477161, 0.31896378, -0.15641016 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.07077205, 0.63792755, -0.76683750 },   { -0.48507882, 0.63792755, -0.59811953 },  { -0.84212980, 0.51609423, -0.15641016 },  { -0.86399957, 0.31896378, 0.38957266 },   { -0.54233461, 0.12183332, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.08566552, 0.94433259, 0.64654269 },   { 0.75695960, 0.42793481, 0.49384610 },    { 0.77882936, 0.62506527, -0.05213672 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.32309191, 0.14264494, -0.93555547 },   { 0.01956091, -0.35263768, -0.93555547 },  { -0.18154782, -0.78057249, -0.59811953 }, { -0.20341758, -0.97770295, -0.05213672 }, { -0.03769488, -0.86873191, 0.49384610 },  { 0.25231987, -0.49528262, 0.83128203 },   { 0.55585086, 0.00000000, 0.83128203 } },
        { { -0.44479306, -0.35644333, -0.21713250 }, { -0.86399957, 0.31896378, 0.38957266 },   { -0.66289084, 0.74689859, 0.05213672 },   { -0.14011714, 0.97770295, 0.15641016 },   { 0.18154782, 0.78057249, 0.59811953 },    { -0.01956091, 0.35263768, 0.93555547 },   { -0.54233461, 0.12183332, 0.83128203 } },
        { { 0.31859718, -0.40993794, -0.32013429 },  { -0.03769488, -0.86873191, 0.49384610 },  { -0.58002948, -0.74689859, 0.32512813 },  { -0.83234935, -0.25161597, 0.49384610 },  { -0.54233461, 0.12183332, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.25231987, -0.49528262, 0.83128203 } },
        { { -1.46851080, 0.69200241, 0.99627781 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.96642184, 0.25161597, 0.05213672 },   { -0.93477161, -0.31896378, 0.15641016 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.32309191, -0.14264494, 0.93555547 },  { -0.35474213, 0.42793481, 0.83128203 } },
        { { 1.30448175, -0.45879397, 1.30988405 },   { 0.55585086, 0.00000000, 0.83128203 },    { 0.25231987, -0.49528262, 0.83128203 },   { 0.30583985, -0.86873191, 0.38957266 },   { 0.66289084, -0.74689859, -0.05213672 },  { 0.96642184, -0.25161597, -0.05213672 },  { 0.91290185, 0.12183332, 0.38957266 } },
        { { 0.30878259, -0.52573111, 0.01730165 },   { 0.55585086, 0.00000000, 0.83128203 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.35474213, 0.42793481, 0.83128203 },   { -0.15363340, 0.85586962, 0.49384610 },   { 0.40221746, 0.85586962, 0.32512813 },    { 0.75695960, 0.42793481, 0.49384610 } },
        { { -0.53301579, -1.01168040, 1.17272200 },  { 0.25231987, -0.49528262, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.35474213, 0.42793481, 0.83128203 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.84212980, 0.51609423, -0.15641016 },  { -0.78860982, 0.14264494, -0.59811953 },  { -0.53628995, -0.35263768, -0.76683750 }, { -0.18154782, -0.78057249, -0.59811953 }, { 0.14011714, -0.97770295, -0.15641016 },  { 0.30583985, -0.86873191, 0.38957266 } },
        { { 0.39100747, 0.58751050, 1.47811518 },    { -0.35474213, 0.42793481, 0.83128203 },   { -0.32309191, -0.14264494, 0.93555547 },  { -0.07077205, -0.63792755, 0.76683750 },  { 0.30583985, -0.86873191, 0.38957266 },   { 0.66289084, -0.74689859, -0.05213672 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.83234935, 0.25161597, -0.49384610 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.20341758, 0.97770295, 0.05213672 },    { -0.15363340, 0.85586962, 0.49384610 } },
        { { 0.92327632, -0.90647428, -1.00436306 },  { 0.66289084, -0.74689859, -0.05213672 },  { 0.14011714, -0.97770295, -0.15641016 },  { -0.40221746, -0.85586962, -0.32512813 }, { -0.75695960, -0.42793481, -0.49384610 }, { -0.78860982, 0.14264494, -0.59811953 },  { -0.48507882, 0.63792755, -0.59811953 },  { 0.03769488, 0.86873191, -0.49384610 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.93477161, 0.31896378, -0.15641016 },   { 0.96642184, -0.25161597, -0.05213672 } },
        { { 0.26639064, 0.17739397, 1.87763899 },    { -0.01956091, 0.35263768, 0.93555547 },   { -0.32309191, -0.14264494, 0.93555547 },  { -0.07077205, -0.63792755, 0.76683750 },  { 0.48507882, -0.63792755, 0.59811953 },   { 0.78860982, -0.14264494, 0.59811953 },   { 0.53628995, 0.35263768, 0.76683750 } },
        { { 1.26574591, 1.42230569, -0.05380133 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.20341758, 0.97770295, 0.05213672 },    { 0.18154782, 0.78057249, 0.59811953 },    { 0.53628995, 0.35263768, 0.76683750 },    { 0.91290185, 0.12183332, 0.38957266 },    { 0.93477161, 0.31896378, -0.15641016 } },
        { { 0.04270051, 0.11894366, 1.14067925 },    { -0.15363340, 0.85586962, 0.49384610 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.96642184, 0.25161597, 0.05213672 },   { -0.91290185, -0.12183332, -0.38957266 }, { -0.53628995, -0.35263768, -0.76683750 }, { 0.01956091, -0.35263768, -0.93555547 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.83234935, 0.25161597, -0.49384610 },   { 0.77882936, 0.62506527, -0.05213672 },   { 0.40221746, 0.85586962, 0.32512813 } },
        { { 0.74546430, -0.79750324, -0.35410681 },  { 0.48507882, -0.63792755, 0.59811953 },   { -0.03769488, -0.86873191, 0.49384610 },  { -0.58002948, -0.74689859, 0.32512813 },  { -0.93477161, -0.31896378, 0.15641016 },  { -0.96642184, 0.25161597, 0.05213672 },   { -0.66289084, 0.74689859, 0.05213672 },   { -0.14011714, 0.97770295, 0.15641016 },   { 0.40221746, 0.85586962, 0.32512813 },    { 0.75695960, 0.42793481, 0.49384610 },    { 0.78860982, -0.14264494, 0.59811953 } },
        { { -0.16334981, 0.18467883, -0.55789766 },  { 0.83234935, 0.25161597, -0.49384610 },   { 0.86399957, -0.31896378, -0.38957266 },  { 0.84212980, -0.51609423, 0.15641016 },   { 0.78860982, -0.14264494, 0.59811953 },   { 0.75695960, 0.42793481, 0.49384610 },    { 0.77882936, 0.62506527, -0.05213672 } },
        { { -0.69275856, -1.77345757, -0.05380133 }, { -0.40221746, -0.85586962, -0.32512813 }, { 0.14011714, -0.97770295, -0.15641016 },  { 0.30583985, -0.86873191, 0.38957266 },   { -0.07077205, -0.63792755, 0.76683750 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.77882936, -0.62506527, 0.05213672 } },
        { { 0.54233202, -0.81812726, 0.59469643 },   { -0.20341758, -0.97770295, -0.05213672 }, { 0.15363340, -0.85586962, -0.49384610 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.32309191, 0.14264494, -0.93555547 },   { 0.07077205, 0.63792755, -0.76683750 },   { -0.30583985, 0.86873191, -0.38957266 },  { -0.66289084, 0.74689859, 0.05213672 },   { -0.86399957, 0.31896378, 0.38957266 },   { -0.83234935, -0.25161597, 0.49384610 },  { -0.58002948, -0.74689859, 0.32512813 } },
        { { -0.92545279, 0.46130517, 0.49785012 },   { -0.14011714, 0.97770295, 0.15641016 },   { -0.30583985, 0.86873191, -0.38957266 },  { -0.25231987, 0.49528262, -0.83128203 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.67640709, -0.62506527, -0.38957266 },  { 0.84212980, -0.51609423, 0.15641016 },   { 0.78860982, -0.14264494, 0.59811953 },   { 0.53628995, 0.35263768, 0.76683750 },    { 0.18154782, 0.78057249, 0.59811953 } },
        { { -0.09273999, -0.27966039, -0.53406797 }, { -0.48507882, 0.63792755, -0.59811953 },  { 0.03769488, 0.86873191, -0.49384610 },   { 0.20341758, 0.97770295, 0.05213672 },    { -0.15363340, 0.85586962, 0.49384610 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.84212980, 0.51609423, -0.15641016 } },
        { { -1.05447073, 1.32752588, -0.86817468 },  { -0.30583985, 0.86873191, -0.38957266 },  { -0.25231987, 0.49528262, -0.83128203 },  { -0.55585086, -0.00000000, -0.83128203 }, { -0.91290185, -0.12183332, -0.38957266 }, { -0.96642184, 0.25161597, 0.05213672 },   { -0.66289084, 0.74689859, 0.05213672 } },
        { { -1.03840923, -1.25313614, -0.18502981 }, { -0.93477161, -0.31896378, 0.15641016 },  { -0.91290185, -0.12183332, -0.38957266 }, { -0.55585086, -0.00000000, -0.83128203 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.84212980, -0.51609423, 0.15641016 },   { 0.48507882, -0.63792755, 0.59811953 },   { -0.07077205, -0.63792755, 0.76683750 },  { -0.61310665, -0.51609423, 0.59811953 } },
        { { 0.17431813, -0.18467883, 0.55456844 },   { 0.96642184, -0.25161597, -0.05213672 },  { 0.93477161, 0.31896378, -0.15641016 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.32309191, 0.14264494, -0.93555547 },   { 0.35474213, -0.42793481, -0.83128203 },  { 0.67640709, -0.62506527, -0.38957266 } },
        { { -1.62145448, -0.10866749, 0.20483331 },  { -0.77882936, -0.62506527, 0.05213672 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.32309191, -0.14264494, 0.93555547 },  { -0.01956091, 0.35263768, 0.93555547 },   { 0.18154782, 0.78057249, 0.59811953 },    { 0.20341758, 0.97770295, 0.05213672 },    { 0.03769488, 0.86873191, -0.49384610 },   { -0.25231987, 0.49528262, -0.83128203 },  { -0.55585086, -0.00000000, -0.83128203 }, { -0.75695960, -0.42793481, -0.49384610 } },
        { { -0.97516327, 0.11186069, -0.59469643 },  { -0.77882936, -0.62506527, 0.05213672 },  { -0.83234935, -0.25161597, 0.49384610 },  { -0.54233461, 0.12183332, 0.83128203 },   { -0.01956091, 0.35263768, 0.93555547 },   { 0.53628995, 0.35263768, 0.76683750 },    { 0.91290185, 0.12183332, 0.38957266 },    { 0.96642184, -0.25161597, -0.05213672 },  { 0.67640709, -0.62506527, -0.38957266 },  { 0.15363340, -0.85586962, -0.49384610 },  { -0.40221746, -0.85586962, -0.32512813 } },
        { { 0.10568694, -0.07149148, 0.59645492 },   { -0.58002948, -0.74689859, 0.32512813 },  { -0.20341758, -0.97770295, -0.05213672 }, { -0.18154782, -0.78057249, -0.59811953 }, { -0.53628995, -0.35263768, -0.76683750 }, { -0.91290185, -0.12183332, -0.38957266 }, { -0.93477161, -0.31896378, 0.15641016 } },
        { { 0.15356936, 0.58303137, -0.09235859 },   { -0.84212980, 0.51609423, -0.15641016 },  { -0.86399957, 0.31896378, 0.38957266 },   { -0.83234935, -0.25161597, 0.49384610 },  { -0.77882936, -0.62506527, 0.05213672 },  { -0.75695960, -0.42793481, -0.49384610 }, { -0.78860982, 0.14264494, -0.59811953 } },
        { { 1.08209735, -1.42230569, -0.65884188 },  { 0.66289084, -0.74689859, -0.05213672 },  { 0.14011714, -0.97770295, -0.15641016 },  { -0.18154782, -0.78057249, -0.59811953 }, { 0.01956091, -0.35263768, -0.93555547 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.86399957, -0.31896378, -0.38957266 } },
        { { -0.59575641, -0.06011500, -0.11618829 }, { -0.20341758, -0.97770295, -0.05213672 }, { -0.03769488, -0.86873191, 0.49384610 },  { 0.48507882, -0.63792755, 0.59811953 },   { 0.84212980, -0.51609423, 0.15641016 },   { 0.67640709, -0.62506527, -0.38957266 },  { 0.15363340, -0.85586962, -0.49384610 } },
        { { 0.35629205, 0.45879397, -1.81398038 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.25231987, 0.49528262, -0.83128203 },  { 0.03769488, 0.86873191, -0.49384610 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.83234935, 0.25161597, -0.49384610 },   { 0.54233461, -0.12183332, -0.83128203 } },
        { { 1.06937046, 1.54265321, -0.32346351 },   { 0.77882936, 0.62506527, -0.05213672 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.07077205, 0.63792755, -0.76683750 },   { -0.30583985, 0.86873191, -0.38957266 },  { -0.14011714, 0.97770295, 0.15641016 },   { 0.40221746, 0.85586962, 0.32512813 } },
        { { -0.80291914, -0.52573111, -1.64526241 }, { -0.55585086, -0.00000000, -0.83128203 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.15363340, -0.85586962, -0.49384610 },  { -0.40221746, -0.85586962, -0.32512813 }, { -0.75695960, -0.42793481, -0.49384610 } },
        { { -0.21517951, 0.81317126, -1.70892102 },  { 0.07077205, 0.63792755, -0.76683750 },   { 0.32309191, 0.14264494, -0.93555547 },   { 0.01956091, -0.35263768, -0.93555547 },  { -0.53628995, -0.35263768, -0.76683750 }, { -0.78860982, 0.14264494, -0.59811953 },  { -0.48507882, 0.63792755, -0.59811953 } }
    },
    ["小十二面半二十面体"] = {
        { { 0.86602540, 1.00000000, 0.50000000 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.86602540, 0.00000000, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.86602540, 0.00000000, -0.50000000 },  { -0.86602540, 0.00000000, 0.50000000 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.44359742, -1.32270626, 0.23166673 },   { 0.11026409, -0.57735027, 0.80901699 },   { -0.75576131, -0.57735027, 0.30901699 },  { -0.86602540, 0.00000000, -0.50000000 },  { -0.11026409, 0.57735027, -0.80901699 },  { 0.75576131, 0.57735027, -0.30901699 },  { 0.86602540, 0.00000000, 0.50000000 } },
        { { -1.84827235, -0.18759247, -0.50000000 }, { -0.86602540, 0.00000000, -0.50000000 },  { -0.75576131, -0.57735027, 0.30901699 },  { -0.93417236, 0.35682209, 0.00000000 },   { -0.75576131, -0.57735027, -0.30901699 }, { -0.86602540, 0.00000000, 0.50000000 } },
        { { 0.27826981, -0.02348876, 1.38636726 },   { -0.46708618, -0.35682209, 0.80901699 },  { 0.17841104, -0.93417236, 0.30901699 },   { 0.64549722, -0.57735027, -0.50000000 },  { 0.46708618, 0.35682209, -0.80901699 },   { -0.17841104, 0.93417236, -0.30901699 }, { -0.64549722, 0.57735027, 0.50000000 } },
        { { 0.03843523, 0.21730420, -0.50000000 },   { 0.64549722, -0.57735027, -0.50000000 },  { 0.17841104, -0.93417236, 0.30901699 },   { 0.93417236, -0.35682209, 0.00000000 },   { 0.17841104, -0.93417236, -0.30901699 },  { 0.64549722, -0.57735027, 0.50000000 } },
        { { -0.11622154, -0.18759247, 0.50000000 },  { 0.86602540, 0.00000000, 0.50000000 },    { 0.75576131, 0.57735027, -0.30901699 },   { 0.93417236, -0.35682209, 0.00000000 },   { 0.75576131, 0.57735027, 0.30901699 },    { 0.86602540, 0.00000000, -0.50000000 } },
        { { 1.35714888, -0.18759247, 1.35065081 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.64549722, -0.57735027, 0.50000000 },   { 0.46708618, 0.35682209, 0.80901699 },    { 0.11026409, -0.57735027, 0.80901699 } },
        { { -0.53269207, -0.74535599, 1.07735027 },  { -0.86602540, 0.00000000, 0.50000000 },   { -0.75576131, -0.57735027, -0.30901699 }, { 0.11026409, -0.57735027, -0.80901699 },  { 0.86602540, 0.00000000, -0.50000000 },   { 0.75576131, 0.57735027, 0.30901699 },   { -0.11026409, 0.57735027, 0.80901699 } },
        { { -1.25255922, 1.37200474, 0.50000000 },   { -0.64549722, 0.57735027, 0.50000000 },   { -0.17841104, 0.93417236, -0.30901699 },  { -0.93417236, 0.35682209, 0.00000000 },   { -0.17841104, 0.93417236, 0.30901699 },   { -0.64549722, 0.57735027, -0.50000000 } },
        { { -0.15437375, 0.38975780, -0.35065081 },  { -0.64549722, 0.57735027, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.86602540, 0.00000000, 0.50000000 },   { -0.11026409, 0.57735027, 0.80901699 },   { -0.46708618, -0.35682209, 0.80901699 } },
        { { 1.39085322, -0.24401694, -0.07735027 },  { 0.64549722, -0.57735027, 0.50000000 },   { 0.17841104, -0.93417236, -0.30901699 },  { -0.46708618, -0.35682209, -0.80901699 }, { -0.64549722, 0.57735027, -0.50000000 },  { -0.17841104, 0.93417236, 0.30901699 },  { 0.46708618, 0.35682209, 0.80901699 } },
        { { -0.02116944, -1.32270626, 0.50000000 },  { 0.64549722, -0.57735027, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.64549722, 0.57735027, 0.50000000 },   { -0.64549722, 0.57735027, -0.50000000 },  { 0.00000000, 0.00000000, -1.00000000 },  { 0.64549722, -0.57735027, -0.50000000 } },
        { { 1.06149436, -0.02348876, -0.93417236 },  { 0.93417236, -0.35682209, 0.00000000 },   { 0.17841104, -0.93417236, -0.30901699 },  { -0.75576131, -0.57735027, -0.30901699 }, { -0.93417236, 0.35682209, 0.00000000 },   { -0.17841104, 0.93417236, 0.30901699 },  { 0.75576131, 0.57735027, 0.30901699 } },
        { { -0.45223031, 0.21730420, 0.21671412 },   { -0.75576131, -0.57735027, -0.30901699 }, { 0.17841104, -0.93417236, -0.30901699 },  { -0.46708618, -0.35682209, -0.80901699 }, { -0.35682209, -0.93417236, 0.00000000 },  { 0.11026409, -0.57735027, -0.80901699 } },
        { { -0.37490193, -0.18759247, 0.35065081 },  { -0.86602540, 0.00000000, -0.50000000 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.64549722, 0.57735027, -0.50000000 },  { -0.46708618, -0.35682209, -0.80901699 }, { -0.11026409, 0.57735027, -0.80901699 } },
        { { 0.05108904, -1.26750569, -0.62515536 },  { 0.17841104, -0.93417236, 0.30901699 },   { -0.75576131, -0.57735027, 0.30901699 },  { -0.93417236, 0.35682209, 0.00000000 },   { -0.17841104, 0.93417236, -0.30901699 },  { 0.75576131, 0.57735027, -0.30901699 },  { 0.93417236, -0.35682209, 0.00000000 } },
        { { 0.40559182, -0.69015542, -1.16583908 },  { -0.46708618, -0.35682209, -0.80901699 }, { -0.11026409, 0.57735027, -0.80901699 },  { 0.35682209, 0.93417236, 0.00000000 },    { 0.46708618, 0.35682209, 0.80901699 },    { 0.11026409, -0.57735027, 0.80901699 },  { -0.35682209, -0.93417236, 0.00000000 } },
        { { -0.12511995, -1.72882683, 0.83474811 },  { 0.17841104, -0.93417236, 0.30901699 },   { -0.46708618, -0.35682209, 0.80901699 },  { -0.35682209, -0.93417236, 0.00000000 },  { 0.11026409, -0.57735027, 0.80901699 },   { -0.75576131, -0.57735027, 0.30901699 } },
        { { 1.13662070, -0.76494274, -1.35065081 },  { 0.64549722, -0.57735027, -0.50000000 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.11026409, -0.57735027, -0.80901699 },  { 0.46708618, 0.35682209, -0.80901699 } },
        { { 0.19326691, 1.37200474, -1.33474811 },   { -0.11026409, 0.57735027, -0.80901699 },  { 0.35682209, 0.93417236, 0.00000000 },    { 0.46708618, 0.35682209, -0.80901699 },   { -0.17841104, 0.93417236, -0.30901699 },  { 0.75576131, 0.57735027, -0.30901699 } },
        { { 1.05929231, 1.37200474, 0.83474811 },    { 0.75576131, 0.57735027, 0.30901699 },    { -0.17841104, 0.93417236, 0.30901699 },   { 0.46708618, 0.35682209, 0.80901699 },    { 0.35682209, 0.93417236, 0.00000000 },    { -0.11026409, 0.57735027, 0.80901699 } },
        { { -0.98294209, 0.91068360, 0.45219490 },   { -0.11026409, 0.57735027, 0.80901699 },   { 0.35682209, 0.93417236, 0.00000000 },    { 0.46708618, 0.35682209, -0.80901699 },   { 0.11026409, -0.57735027, -0.80901699 },  { -0.35682209, -0.93417236, 0.00000000 }, { -0.46708618, -0.35682209, 0.80901699 } }
    },
    ["小星形十二面体"] = {
        { { 1.61803399, 0.52573111, -0.00000000 },   { 0.89442719, 0.00000000, -0.44721360 },   { -0.27639320, 0.85065081, 0.44721360 },  { 0.72360680, -0.52573111, 0.44721360 },   { 0.27639320, 0.85065081, -0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.00000000, -1.70130162, -0.00000000 }, { -0.27639320, -0.85065081, 0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },  { 0.72360680, -0.52573111, 0.44721360 },   { -0.72360680, -0.52573111, -0.44721360 }, { 0.89442719, 0.00000000, -0.44721360 } },
        { { 1.61803399, -0.52573111, -0.00000000 },  { 0.72360680, -0.52573111, 0.44721360 },   { 0.00000000, 0.00000000, -1.00000000 },  { 0.72360680, 0.52573111, 0.44721360 },    { 0.27639320, -0.85065081, -0.44721360 },  { 0.27639320, 0.85065081, -0.44721360 } },
        { { 1.00000000, 1.37638192, -0.00000000 },   { 0.72360680, 0.52573111, 0.44721360 },    { 0.00000000, 0.00000000, -1.00000000 },  { -0.27639320, 0.85065081, 0.44721360 },   { 0.89442719, 0.00000000, -0.44721360 },   { -0.72360680, 0.52573111, -0.44721360 } },
        { { -1.00000000, 1.37638192, 0.00000000 },   { -0.27639320, 0.85065081, 0.44721360 },   { 0.00000000, 0.00000000, -1.00000000 },  { -0.89442719, 0.00000000, 0.44721360 },   { 0.27639320, 0.85065081, -0.44721360 },   { -0.72360680, -0.52573111, -0.44721360 } },
        { { -1.61803399, -0.52573111, 0.00000000 },  { -0.89442719, 0.00000000, 0.44721360 },   { 0.00000000, 0.00000000, -1.00000000 },  { -0.27639320, -0.85065081, 0.44721360 },  { -0.72360680, 0.52573111, -0.44721360 },  { 0.27639320, -0.85065081, -0.44721360 } },
        { { 1.61803399, -0.52573111, -0.00000000 },  { 0.89442719, 0.00000000, -0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.27639320, -0.85065081, -0.44721360 },  { 0.72360680, 0.52573111, 0.44721360 },    { -0.27639320, -0.85065081, 0.44721360 } },
        { { -1.00000000, 1.37638192, -0.00000000 },  { -0.72360680, 0.52573111, -0.44721360 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.27639320, 0.85065081, -0.44721360 },   { -0.89442719, 0.00000000, 0.44721360 },   { 0.72360680, 0.52573111, 0.44721360 } },
        { { -0.72360680, -0.52573111, -1.44721360 }, { -0.72360680, -0.52573111, -0.44721360 }, { 0.27639320, 0.85065081, -0.44721360 },  { 0.27639320, -0.85065081, -0.44721360 },  { -0.72360680, 0.52573111, -0.44721360 },  { 0.89442719, 0.00000000, -0.44721360 } },
        { { 0.72360680, 0.52573111, 1.44721360 },    { 0.72360680, 0.52573111, 0.44721360 },    { -0.89442719, 0.00000000, 0.44721360 },  { 0.72360680, -0.52573111, 0.44721360 },   { -0.27639320, 0.85065081, 0.44721360 },   { -0.27639320, -0.85065081, 0.44721360 } },
        { { -1.61803399, 0.52573111, 0.00000000 },   { -0.72360680, 0.52573111, -0.44721360 },  { -0.27639320, -0.85065081, 0.44721360 }, { -0.27639320, 0.85065081, 0.44721360 },   { -0.72360680, -0.52573111, -0.44721360 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.00000000, -1.70130162, 0.00000000 },  { 0.27639320, -0.85065081, -0.44721360 },  { 0.00000000, 0.00000000, 1.00000000 },   { -0.72360680, -0.52573111, -0.44721360 }, { 0.72360680, -0.52573111, 0.44721360 },   { -0.89442719, 0.00000000, 0.44721360 } }
    },
    ["截角立方体"] = {
        { { 0.73826114, 0.70710678, 1.52058120 },    { 0.53950429, 0.00000000, 0.84198285 },    { 0.84198285, 0.28108464, 0.46049571 },    { 0.73024786, 0.67859834, 0.07900857 },   { 0.26975214, 0.95968298, -0.07900857 },  { -0.26975214, 0.95968298, 0.07900857 },  { -0.57223071, 0.67859834, 0.46049571 },   { -0.46049571, 0.28108464, 0.84198285 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.06575173, -0.97984149, 1.12306749 },   { 0.24661107, -0.47984149, 0.84198285 },   { 0.13487607, -0.87735520, 0.46049571 },   { 0.26975214, -0.95968298, -0.07900857 }, { 0.57223071, -0.67859834, -0.46049571 }, { 0.86512393, -0.19875685, -0.46049571 }, { 0.97685892, 0.19875685, -0.07900857 },   { 0.84198285, 0.28108464, 0.46049571 },   { 0.53950429, 0.00000000, 0.84198285 } },
        { { -1.24105626, 1.08684664, 1.08178930 },   { -0.57223071, 0.67859834, 0.46049571 },   { -0.86512393, 0.19875685, 0.46049571 },   { -0.46049571, 0.28108464, 0.84198285 } },
        { { -0.29144496, -0.97984149, 1.52058120 },  { 0.24661107, -0.47984149, 0.84198285 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.46049571, 0.28108464, 0.84198285 },  { -0.86512393, 0.19875685, 0.46049571 },  { -0.97685892, -0.19875685, 0.07900857 }, { -0.73024786, -0.67859834, -0.07900857 }, { -0.26975214, -0.95968298, 0.07900857 }, { 0.13487607, -0.87735520, 0.46049571 } },
        { { 1.40317995, 0.30124315, -1.13909406 },   { 0.86512393, -0.19875685, -0.46049571 },  { 0.46049571, -0.28108464, -0.84198285 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.24661107, 0.47984149, -0.84198285 }, { -0.13487607, 0.87735520, -0.46049571 }, { 0.26975214, 0.95968298, -0.07900857 },   { 0.73024786, 0.67859834, 0.07900857 },   { 0.97685892, 0.19875685, -0.07900857 } },
        { { -1.74031305, -0.68933293, -0.62278000 }, { -0.84198285, -0.28108464, -0.46049571 }, { -0.73024786, -0.67859834, -0.07900857 }, { -0.97685892, -0.19875685, 0.07900857 } },
        { { 0.22222017, 1.94528154, -0.24129286 },   { 0.26975214, 0.95968298, -0.07900857 },   { -0.13487607, 0.87735520, -0.46049571 },  { -0.26975214, 0.95968298, 0.07900857 } },
        { { -0.92900471, -1.38570513, -0.75760692 }, { -0.73024786, -0.67859834, -0.07900857 }, { -0.84198285, -0.28108464, -0.46049571 }, { -0.53950429, 0.00000000, -0.84198285 }, { 0.00000000, 0.00000000, -1.00000000 },  { 0.46049571, -0.28108464, -0.84198285 }, { 0.57223071, -0.67859834, -0.46049571 },  { 0.26975214, -0.95968298, -0.07900857 }, { -0.26975214, -0.95968298, 0.07900857 } },
        { { -1.79599959, 0.30124315, -0.20207606 },  { -0.97685892, -0.19875685, 0.07900857 },  { -0.86512393, 0.19875685, 0.46049571 },   { -0.57223071, 0.67859834, 0.46049571 },  { -0.26975214, 0.95968298, 0.07900857 },  { -0.13487607, 0.87735520, -0.46049571 }, { -0.24661107, 0.47984149, -0.84198285 },  { -0.53950429, 0.00000000, -0.84198285 }, { -0.84198285, -0.28108464, -0.46049571 } },
        { { -0.52364768, 0.64894347, -1.78784502 },  { -0.24661107, 0.47984149, -0.84198285 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.53950429, 0.00000000, -0.84198285 } },
        { { 0.81654090, -0.16910198, 1.78784502 },   { 0.53950429, 0.00000000, 0.84198285 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.24661107, -0.47984149, 0.84198285 } },
        { { 1.87518912, 0.60700514, 0.08327572 },    { 0.97685892, 0.19875685, -0.07900857 },   { 0.73024786, 0.67859834, 0.07900857 },    { 0.84198285, 0.28108464, 0.46049571 } },
        { { -0.22222017, -1.94528154, 0.24129286 },  { -0.26975214, -0.95968298, 0.07900857 },  { 0.26975214, -0.95968298, -0.07900857 },  { 0.13487607, -0.87735520, 0.46049571 } },
        { { 1.24105626, -1.08684664, -1.08178930 },  { 0.57223071, -0.67859834, -0.46049571 },  { 0.46049571, -0.28108464, -0.84198285 },  { 0.86512393, -0.19875685, -0.46049571 } }
    },
    ["小二十面化截半二十面体"] = {
        { { 0.80291914, 0.52573111, 1.64526241 },    { 0.55585086, 0.00000000, 0.83128203 },    { 0.75695960, 0.42793481, 0.49384610 },    { 0.40221746, 0.85586962, 0.32512813 },    { -0.15363340, 0.85586962, 0.49384610 },   { -0.35474213, 0.42793481, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.00095075, -0.95407659, 1.30988405 },   { 0.25231987, -0.49528262, 0.83128203 },   { 0.30583985, -0.86873191, 0.38957266 },   { 0.66289084, -0.74689859, -0.05213672 },  { 0.96642184, -0.25161597, -0.05213672 },  { 0.91290185, 0.12183332, 0.38957266 },    { 0.55585086, 0.00000000, 0.83128203 } },
        { { -0.57283991, 1.53127673, 1.10055125 },   { -0.15363340, 0.85586962, 0.49384610 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.35474213, 0.42793481, 0.83128203 } },
        { { -0.43876742, 1.02804478, 1.54226063 },   { -0.01956091, 0.35263768, 0.93555547 },   { 0.18154782, 0.78057249, 0.59811953 },    { -0.14011714, 0.97770295, 0.15641016 },   { -0.66289084, 0.74689859, 0.05213672 },   { -0.86399957, 0.31896378, 0.38957266 },   { -0.54233461, 0.12183332, 0.83128203 } },
        { { 0.15863904, -1.60565787, 1.14067925 },   { -0.03769488, -0.86873191, 0.49384610 },  { 0.48507882, -0.63792755, 0.59811953 },   { -0.07077205, -0.63792755, 0.76683750 },  { 0.30583985, -0.86873191, 0.38957266 },   { 0.25231987, -0.49528262, 0.83128203 } },
        { { 1.30160047, 0.15957569, 1.47811518 },    { 0.55585086, 0.00000000, 0.83128203 },    { 0.91290185, 0.12183332, 0.38957266 },    { 0.53628995, 0.35263768, 0.76683750 },    { 0.78860982, -0.14264494, 0.59811953 },   { 0.75695960, 0.42793481, 0.49384610 } },
        { { -1.14684583, 0.49487195, 1.43798719 },   { -0.35474213, 0.42793481, 0.83128203 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.96642184, 0.25161597, 0.05213672 },   { -0.93477161, -0.31896378, 0.15641016 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.32309191, -0.14264494, 0.93555547 } },
        { { -1.33443831, 0.18877046, 1.43798719 },   { -0.54233461, 0.12183332, 0.83128203 },   { -0.86399957, 0.31896378, 0.38957266 },   { -0.83234935, -0.25161597, 0.49384610 } },
        { { -0.80272009, 0.28140901, 1.78350837 },   { -0.54233461, 0.12183332, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.35474213, 0.42793481, 0.83128203 },   { -0.32309191, -0.14264494, 0.93555547 },  { -0.01956091, 0.35263768, 0.93555547 } },
        { { -0.10397219, -0.95407659, 1.64526241 },  { 0.25231987, -0.49528262, 0.83128203 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.54233461, 0.12183332, 0.83128203 },   { -0.83234935, -0.25161597, 0.49384610 },  { -0.58002948, -0.74689859, 0.32512813 },  { -0.03769488, -0.86873191, 0.49384610 } },
        { { 0.82224150, 0.17739397, 1.70892102 },    { 0.53628995, 0.35263768, 0.76683750 },    { -0.01956091, 0.35263768, 0.93555547 },   { -0.32309191, -0.14264494, 0.93555547 },  { -0.07077205, -0.63792755, 0.76683750 },  { 0.48507882, -0.63792755, 0.59811953 },   { 0.78860982, -0.14264494, 0.59811953 } },
        { { 1.61768500, 0.76801375, -0.83528606 },   { 0.83234935, 0.25161597, -0.49384610 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.93477161, 0.31896378, -0.15641016 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.77882936, 0.62506527, -0.05213672 } },
        { { 1.06937046, 1.54265321, -0.32346351 },   { 0.77882936, 0.62506527, -0.05213672 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.07077205, 0.63792755, -0.76683750 },   { -0.30583985, 0.86873191, -0.38957266 },  { -0.14011714, 0.97770295, 0.15641016 },   { 0.40221746, 0.85586962, 0.32512813 } },
        { { 1.50551595, -1.26329637, -0.20483331 },  { 0.66289084, -0.74689859, -0.05213672 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.84212980, -0.51609423, 0.15641016 },   { 0.67640709, -0.62506527, -0.38957266 },  { 0.96642184, -0.25161597, -0.05213672 } },
        { { 1.75852554, -0.31855311, -0.65884188 },  { 0.96642184, -0.25161597, -0.05213672 },  { 0.67640709, -0.62506527, -0.38957266 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.32309191, 0.14264494, -0.93555547 },   { 0.61310665, 0.51609423, -0.59811953 },   { 0.93477161, 0.31896378, -0.15641016 } },
        { { 0.42861610, 1.30630360, 1.41209992 },    { 0.18154782, 0.78057249, 0.59811953 },    { -0.01956091, 0.35263768, 0.93555547 },   { 0.53628995, 0.35263768, 0.76683750 } },
        { { -1.72010727, -0.83536156, 0.49785012 },  { -0.93477161, -0.31896378, 0.15641016 },  { -0.58002948, -0.74689859, 0.32512813 },  { -0.83234935, -0.25161597, 0.49384610 },  { -0.77882936, -0.62506527, 0.05213672 },  { -0.61310665, -0.51609423, 0.59811953 } },
        { { -0.90364775, -1.43368218, 0.86944633 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.77882936, -0.62506527, 0.05213672 },  { -0.40221746, -0.85586962, -0.32512813 }, { 0.14011714, -0.97770295, -0.15641016 },  { 0.30583985, -0.86873191, 0.38957266 },   { -0.07077205, -0.63792755, 0.76683750 } },
        { { -1.23370970, 1.09672153, -1.07672155 },  { -0.48507882, 0.63792755, -0.59811953 },  { -0.78860982, 0.14264494, -0.59811953 },  { -0.84212980, 0.51609423, -0.15641016 } },
        { { -1.41152172, 1.20569256, -0.42646530 },  { -0.66289084, 0.74689859, 0.05213672 },   { -0.30583985, 0.86873191, -0.38957266 },  { -0.25231987, 0.49528262, -0.83128203 },  { -0.55585086, 0.00000000, -0.83128203 },  { -0.91290185, -0.12183332, -0.38957266 }, { -0.96642184, 0.25161597, 0.05213672 } },
        { { 0.86726424, 1.45597959, 0.86944633 },    { 0.18154782, 0.78057249, 0.59811953 },    { 0.53628995, 0.35263768, 0.76683750 },    { 0.91290185, 0.12183332, 0.38957266 },    { 0.93477161, 0.31896378, -0.15641016 },   { 0.58002948, 0.74689859, -0.32512813 },   { 0.20341758, 0.97770295, 0.05213672 } },
        { { -1.44267602, -1.10334192, -0.76517289 }, { -0.75695960, -0.42793481, -0.49384610 }, { -0.40221746, -0.85586962, -0.32512813 }, { -0.77882936, -0.62506527, 0.05213672 } },
        { { -1.62048804, -0.99437088, -0.11491664 }, { -0.93477161, -0.31896378, 0.15641016 },  { -0.91290185, -0.12183332, -0.38957266 }, { -0.53628995, -0.35263768, -0.76683750 }, { -0.18154782, -0.78057249, -0.59811953 }, { -0.20341758, -0.97770295, -0.05213672 }, { -0.58002948, -0.74689859, 0.32512813 } },
        { { -0.53245597, 1.89529089, 0.09235859 },   { -0.14011714, 0.97770295, 0.15641016 },   { -0.30583985, 0.86873191, -0.38957266 },  { -0.66289084, 0.74689859, 0.05213672 } },
        { { -0.50585508, -1.79004198, -0.66656809 }, { -0.40221746, -0.85586962, -0.32512813 }, { 0.15363340, -0.85586962, -0.49384610 },  { -0.20341758, -0.97770295, -0.05213672 }, { -0.18154782, -0.78057249, -0.59811953 }, { 0.14011714, -0.97770295, -0.15641016 } },
        { { 0.55932365, -1.65311005, -0.76311531 },  { 0.14011714, -0.97770295, -0.15641016 },  { -0.18154782, -0.78057249, -0.59811953 }, { 0.01956091, -0.35263768, -0.93555547 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.66289084, -0.74689859, -0.05213672 } },
        { { 1.59076068, -0.97488820, 0.63501218 },   { 0.84212980, -0.51609423, 0.15641016 },   { 0.78860982, -0.14264494, 0.59811953 },   { 0.48507882, -0.63792755, 0.59811953 } },
        { { 1.77452852, 0.69200241, 0.01191485 },    { 0.77882936, 0.62506527, -0.05213672 },   { 0.75695960, 0.42793481, 0.49384610 },    { 0.78860982, -0.14264494, 0.59811953 },   { 0.84212980, -0.51609423, 0.15641016 },   { 0.86399957, -0.31896378, -0.38957266 },  { 0.83234935, 0.25161597, -0.49384610 } },
        { { -1.23446863, 1.43368218, -0.22046173 },  { -0.84212980, 0.51609423, -0.15641016 },  { -0.67640709, 0.62506527, 0.38957266 },   { -0.15363340, 0.85586962, 0.49384610 },   { 0.20341758, 0.97770295, 0.05213672 },    { 0.03769488, 0.86873191, -0.49384610 },   { -0.48507882, 0.63792755, -0.59811953 } },
        { { 0.49395868, 1.89529089, -0.21919007 },   { 0.20341758, 0.97770295, 0.05213672 },    { 0.58002948, 0.74689859, -0.32512813 },   { 0.03769488, 0.86873191, -0.49384610 } },
        { { -1.77452852, -0.69200241, -0.01191485 }, { -0.77882936, -0.62506527, 0.05213672 },  { -0.83234935, -0.25161597, 0.49384610 },  { -0.86399957, 0.31896378, 0.38957266 },   { -0.84212980, 0.51609423, -0.15641016 },  { -0.78860982, 0.14264494, -0.59811953 },  { -0.75695960, -0.42793481, -0.49384610 } },
        { { 0.61512761, -0.58751050, -1.78350837 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.54233461, -0.12183332, -0.83128203 },  { 0.01956091, -0.35263768, -0.93555547 },  { 0.32309191, 0.14264494, -0.93555547 } },
        { { 0.03714036, 0.31788864, -1.87763899 },   { 0.32309191, 0.14264494, -0.93555547 },   { 0.01956091, -0.35263768, -0.93555547 },  { -0.53628995, -0.35263768, -0.76683750 }, { -0.78860982, 0.14264494, -0.59811953 },  { -0.48507882, 0.63792755, -0.59811953 },  { 0.07077205, 0.63792755, -0.76683750 } },
        { { -0.09343488, -1.38160074, -1.30782648 }, { 0.15363340, -0.85586962, -0.49384610 },  { -0.40221746, -0.85586962, -0.32512813 }, { -0.75695960, -0.42793481, -0.49384610 }, { -0.55585086, 0.00000000, -0.83128203 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.35474213, -0.42793481, -0.83128203 } },
        { { -0.22750737, -0.87836879, -1.74953585 }, { 0.01956091, -0.35263768, -0.93555547 },  { -0.18154782, -0.78057249, -0.59811953 }, { -0.53628995, -0.35263768, -0.76683750 } },
        { { -0.53827142, 0.67052632, -1.77336555 },  { -0.25231987, 0.49528262, -0.83128203 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.55585086, 0.00000000, -0.83128203 } },
        { { 1.96212100, -0.18467883, 0.01191485 },   { 0.96642184, -0.25161597, -0.05213672 },  { 0.93477161, 0.31896378, -0.15641016 },   { 0.91290185, 0.12183332, 0.38957266 } },
        { { -0.96939870, -0.97488820, 1.41209992 },  { -0.61310665, -0.51609423, 0.59811953 },  { -0.07077205, -0.63792755, 0.76683750 },  { -0.32309191, -0.14264494, 0.93555547 } },
        { { 0.50585508, 1.79004198, 0.66656809 },    { 0.40221746, 0.85586962, 0.32512813 },    { -0.14011714, 0.97770295, 0.15641016 },   { 0.18154782, 0.78057249, 0.59811953 },    { 0.20341758, 0.97770295, 0.05213672 },    { -0.15363340, 0.85586962, 0.49384610 } },
        { { -1.50551595, 1.26329637, 0.20483331 },   { -0.66289084, 0.74689859, 0.05213672 },   { -0.96642184, 0.25161597, 0.05213672 },   { -0.67640709, 0.62506527, 0.38957266 },   { -0.84212980, 0.51609423, -0.15641016 },  { -0.86399957, 0.31896378, 0.38957266 } },
        { { -0.87057058, -1.66448654, 0.59645492 },  { -0.58002948, -0.74689859, 0.32512813 },  { -0.20341758, -0.97770295, -0.05213672 }, { -0.03769488, -0.86873191, 0.49384610 } },
        { { -1.90860101, -0.18877046, -0.45362422 }, { -0.91290185, -0.12183332, -0.38957266 }, { -0.93477161, -0.31896378, 0.15641016 },  { -0.96642184, 0.25161597, 0.05213672 } },
        { { 0.87741765, -1.55551550, 0.66217110 },   { 0.48507882, -0.63792755, 0.59811953 },   { -0.03769488, -0.86873191, 0.49384610 },  { -0.20341758, -0.97770295, -0.05213672 }, { 0.15363340, -0.85586962, -0.49384610 },  { 0.67640709, -0.62506527, -0.38957266 },  { 0.84212980, -0.51609423, 0.15641016 } },
        { { 1.65610327, -0.38590092, -0.99627781 },  { 0.86399957, -0.31896378, -0.38957266 },  { 0.54233461, -0.12183332, -0.83128203 },  { 0.83234935, 0.25161597, -0.49384610 } },
        { { 1.18864140, 0.71040995, -1.30782648 },   { 0.83234935, 0.25161597, -0.49384610 },   { 0.54233461, -0.12183332, -0.83128203 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.25231987, 0.49528262, -0.83128203 },  { 0.03769488, 0.86873191, -0.49384610 },   { 0.58002948, 0.74689859, -0.32512813 } },
        { { -0.15863904, 1.60565787, -1.14067925 },  { 0.03769488, 0.86873191, -0.49384610 },   { -0.25231987, 0.49528262, -0.83128203 },  { -0.30583985, 0.86873191, -0.38957266 },  { 0.07077205, 0.63792755, -0.76683750 },   { -0.48507882, 0.63792755, -0.59811953 } },
        { { -1.30160047, -0.15957569, -1.47811518 }, { -0.55585086, 0.00000000, -0.83128203 },  { -0.75695960, -0.42793481, -0.49384610 }, { -0.78860982, 0.14264494, -0.59811953 },  { -0.53628995, -0.35263768, -0.76683750 }, { -0.91290185, -0.12183332, -0.38957266 } },
        { { 0.84180242, -0.17524370, 1.77336555 },   { 0.55585086, 0.00000000, 0.83128203 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.25231987, -0.49528262, 0.83128203 } },
        { { 1.46454579, 1.30047237, 0.21919007 },    { 0.77882936, 0.62506527, -0.05213672 },   { 0.40221746, 0.85586962, 0.32512813 },    { 0.75695960, 0.42793481, 0.49384610 } },
        { { 0.53245597, -1.89529089, -0.09235859 },  { 0.14011714, -0.97770295, -0.15641016 },  { 0.66289084, -0.74689859, -0.05213672 },  { 0.30583985, -0.86873191, 0.38957266 } },
        { { 0.67938396, 0.60143891, -1.74953585 },   { 0.32309191, 0.14264494, -0.93555547 },   { 0.07077205, 0.63792755, -0.76683750 },   { 0.61310665, 0.51609423, -0.59811953 } },
        { { 0.57283991, -1.53127673, -1.10055125 },  { 0.15363340, -0.85586962, -0.49384610 },  { 0.35474213, -0.42793481, -0.83128203 },  { 0.67640709, -0.62506527, -0.38957266 } }
    },
    ["大截半二十面体"] = {
        { { 1.67466331, 0.44721360, 0.21671412 },    { 0.95105652, 0.00000000, -0.30901699 },   { -0.16245985, 0.85065081, 0.50000000 },   { 0.68819096, -0.52573111, 0.50000000 },  { 0.42532540, 0.85065081, -0.30901699 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.14893220, -1.29786440, -1.15966780 }, { -0.42532540, -0.85065081, -0.30901699 }, { 0.26286556, 0.52573111, -0.80901699 },   { 0.52573111, -0.85065081, -0.00000000 }, { -0.58778525, 0.00000000, -0.80901699 }, { 0.95105652, 0.00000000, -0.30901699 } },
        { { 1.48284543, -0.71332359, -0.07735027 },  { 0.68819096, -0.52573111, 0.50000000 },   { -0.26286556, -0.52573111, -0.80901699 }, { 0.42532540, 0.85065081, -0.30901699 } },
        { { 0.14893220, 1.29786440, -1.15966780 },   { 0.42532540, 0.85065081, -0.30901699 },   { -0.26286556, -0.52573111, -0.80901699 }, { -0.52573111, 0.85065081, 0.00000000 },  { 0.58778525, -0.00000000, -0.80901699 }, { -0.95105652, 0.00000000, -0.30901699 } },
        { { -1.48284543, 0.71332359, -0.07735027 },  { -0.68819096, 0.52573111, 0.50000000 },   { 0.26286556, 0.52573111, -0.80901699 },   { -0.42532540, -0.85065081, -0.30901699 } },
        { { 1.13864899, 0.79465447, -0.88636726 },   { 0.95105652, 0.00000000, -0.30901699 },   { -0.58778525, 0.00000000, -0.80901699 },  { -0.16245985, 0.85065081, 0.50000000 } },
        { { -1.13864899, -0.79465447, -0.88636726 }, { -0.95105652, 0.00000000, -0.30901699 },  { 0.58778525, -0.00000000, -0.80901699 },  { 0.16245985, -0.85065081, 0.50000000 } },
        { { -1.14893220, -1.29786440, 0.21671412 },  { -0.42532540, -0.85065081, -0.30901699 }, { 0.00000000, 0.00000000, 1.00000000 },    { -0.95105652, 0.00000000, -0.30901699 }, { 0.16245985, -0.85065081, 0.50000000 },  { -0.68819096, 0.52573111, 0.50000000 } },
        { { -0.46599085, 0.66305833, -1.43417236 },  { -0.16245985, 0.85065081, -0.50000000 },  { 0.68819096, -0.52573111, -0.50000000 },  { -0.85065081, -0.52573111, 0.00000000 } },
        { { 1.24511250, 0.71332359, -0.80901699 },   { 0.26286556, 0.52573111, -0.80901699 },   { 0.26286556, 0.52573111, 0.80901699 },    { 0.52573111, -0.85065081, -0.00000000 } },
        { { 0.80212431, -1.29786440, 0.85065081 },   { 0.52573111, -0.85065081, -0.00000000 },  { 0.26286556, 0.52573111, 0.80901699 },    { -0.42532540, -0.85065081, 0.30901699 }, { 0.95105652, 0.00000000, 0.30901699 },   { -0.58778525, -0.00000000, 0.80901699 } },
        { { 1.48284543, -0.71332359, 0.07735027 },   { 0.68819096, -0.52573111, -0.50000000 },  { 0.42532540, 0.85065081, 0.30901699 },    { -0.26286556, -0.52573111, 0.80901699 } },
        { { -0.53925876, -0.07851752, 1.65966780 },  { -0.26286556, -0.52573111, 0.80901699 },  { 0.42532540, 0.85065081, 0.30901699 },    { -0.95105652, 0.00000000, 0.30901699 },  { 0.58778525, 0.00000000, 0.80901699 },   { -0.52573111, 0.85065081, 0.00000000 } },
        { { 0.46599085, -0.66305833, -1.43417236 },  { 0.16245985, -0.85065081, -0.50000000 },  { -0.68819096, 0.52573111, -0.50000000 },  { 0.85065081, 0.52573111, 0.00000000 } },
        { { -1.48284543, 0.71332359, 0.07735027 },   { -0.68819096, 0.52573111, -0.50000000 },  { -0.42532540, -0.85065081, 0.30901699 },  { 0.26286556, 0.52573111, 0.80901699 } },
        { { -1.74507800, -0.07851752, -0.00000000 }, { -0.85065081, -0.52573111, 0.00000000 },  { -0.16245985, 0.85065081, 0.50000000 },   { -0.58778525, 0.00000000, -0.80901699 }, { -0.58778525, -0.00000000, 0.80901699 }, { -0.16245985, 0.85065081, -0.50000000 } },
        { { 1.74507800, 0.07851752, -0.00000000 },   { 0.85065081, 0.52573111, 0.00000000 },    { 0.16245985, -0.85065081, 0.50000000 },   { 0.58778525, -0.00000000, -0.80901699 }, { 0.58778525, 0.00000000, 0.80901699 },   { 0.16245985, -0.85065081, -0.50000000 } },
        { { -1.14893220, -1.29786440, -0.21671412 }, { -0.42532540, -0.85065081, 0.30901699 },  { -0.68819096, 0.52573111, -0.50000000 },  { 0.16245985, -0.85065081, -0.50000000 }, { -0.95105652, 0.00000000, 0.30901699 },  { 0.00000000, -0.00000000, -1.00000000 } },
        { { -0.06579807, 1.64530528, 0.04780510 },   { 0.42532540, 0.85065081, -0.30901699 },   { -0.95105652, 0.00000000, -0.30901699 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.08133089, -1.64530528, -0.00000000 }, { 0.52573111, -0.85065081, -0.00000000 },  { -0.58778525, -0.00000000, 0.80901699 },  { -0.58778525, 0.00000000, -0.80901699 } },
        { { 0.68819096, -1.52573111, 0.50000000 },   { 0.68819096, -0.52573111, 0.50000000 },   { -0.85065081, -0.52573111, 0.00000000 },  { 0.68819096, -0.52573111, -0.50000000 }, { -0.26286556, -0.52573111, 0.80901699 }, { -0.26286556, -0.52573111, -0.80901699 } },
        { { -0.46599085, 0.66305833, 1.43417236 },   { -0.16245985, 0.85065081, 0.50000000 },   { -0.85065081, -0.52573111, 0.00000000 },  { 0.68819096, -0.52573111, 0.50000000 } },
        { { 0.08133089, 1.64530528, -0.00000000 },   { -0.52573111, 0.85065081, 0.00000000 },   { 0.58778525, 0.00000000, 0.80901699 },    { 0.58778525, -0.00000000, -0.80901699 } },
        { { -0.68819096, 1.52573111, 0.50000000 },   { -0.68819096, 0.52573111, 0.50000000 },   { 0.85065081, 0.52573111, 0.00000000 },    { -0.68819096, 0.52573111, -0.50000000 }, { 0.26286556, 0.52573111, 0.80901699 },   { 0.26286556, 0.52573111, -0.80901699 } },
        { { 0.46599085, -0.66305833, 1.43417236 },   { 0.16245985, -0.85065081, 0.50000000 },   { 0.85065081, 0.52573111, 0.00000000 },    { -0.68819096, 0.52573111, 0.50000000 } },
        { { 1.13864899, 0.79465447, 0.88636726 },    { 0.95105652, 0.00000000, 0.30901699 },    { -0.16245985, 0.85065081, -0.50000000 },  { -0.58778525, -0.00000000, 0.80901699 } },
        { { -1.13864899, -0.79465447, 0.88636726 },  { -0.95105652, 0.00000000, 0.30901699 },   { 0.16245985, -0.85065081, -0.50000000 },  { 0.58778525, 0.00000000, 0.80901699 } },
        { { 0.56114695, 1.29786440, -1.02573111 },   { -0.16245985, 0.85065081, -0.50000000 },  { 0.95105652, 0.00000000, 0.30901699 },    { 0.00000000, -0.00000000, -1.00000000 }, { 0.42532540, 0.85065081, 0.30901699 },   { 0.68819096, -0.52573111, -0.50000000 } },
        { { 0.06579807, -1.64530528, -0.04780510 },  { -0.42532540, -0.85065081, 0.30901699 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.95105652, 0.00000000, 0.30901699 } },
        { { -0.06579807, 1.64530528, -0.04780510 },  { 0.42532540, 0.85065081, 0.30901699 },    { 0.00000000, -0.00000000, -1.00000000 },  { -0.95105652, 0.00000000, 0.30901699 } },
        { { 1.44217999, -0.79465447, 0.04780510 },   { 0.95105652, 0.00000000, -0.30901699 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.42532540, -0.85065081, -0.30901699 } },
        { { -1.24511250, -0.71332359, 0.80901699 },  { -0.26286556, -0.52573111, 0.80901699 },  { -0.52573111, 0.85065081, 0.00000000 },   { -0.26286556, -0.52573111, -0.80901699 } }
    },
    ["扭稜大星形十二面体"] = {
        { { 1.51633282, 0.44757843, 0.95598158 },    { 0.96844295, 0.00000000, 0.24923535 },    { 0.19321436, 0.94897310, 0.24923535 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.54788988, -0.44757843, 1.70674623 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.19321436, -0.94897310, 0.24923535 },   { 0.96844295, 0.00000000, 0.24923535 } },
        { { -0.32927050, 0.62617146, 1.70674623 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.19321436, 0.94897310, 0.24923535 },    { -0.89134643, 0.37865986, 0.24923535 } },
        { { -0.64421463, 0.00000000, 1.76484476 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.89134643, 0.37865986, 0.24923535 },   { -0.34046404, -0.61268452, 0.71323342 },  { -0.34046404, 0.61268452, 0.71323342 },   { -0.89134643, -0.37865986, 0.24923535 } },
        { { -0.32927050, -0.62617146, 1.70674623 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.89134643, -0.37865986, 0.24923535 },  { 0.19321436, -0.94897310, 0.24923535 } },
        { { 1.73495220, -0.62617146, 0.10650179 },   { 0.96844295, 0.00000000, 0.24923535 },    { 0.19321436, -0.94897310, 0.24923535 },   { 0.46352525, -0.37865986, -0.80109990 } },
        { { 1.82218584, 0.19772309, -0.23245818 },   { 0.96844295, 0.00000000, 0.24923535 },    { 0.46352525, -0.37865986, -0.80109990 },  { 0.37817051, 0.79788000, -0.46944070 } },
        { { 0.96595647, 1.58023627, 0.31539018 },    { 0.19321436, 0.94897310, 0.24923535 },    { 0.96844295, 0.00000000, 0.24923535 },    { 0.37817051, 0.79788000, -0.46944070 },   { 0.55802279, 0.45585614, 0.69340157 },    { 0.85728812, 0.21138237, -0.46944070 } },
        { { 0.55729289, 1.74610432, -0.23245818 },   { 0.19321436, 0.94897310, 0.24923535 },    { 0.85728812, 0.21138237, -0.46944070 },   { -0.27856911, 0.52975296, -0.80109990 } },
        { { -1.75443338, 0.53048955, -0.23245818 },  { -0.89134643, 0.37865986, 0.24923535 },   { -0.27856911, 0.52975296, -0.80109990 },  { -0.66003482, -0.58649763, -0.46944070 } },
        { { -1.78362582, -0.00833539, 0.48176958 },  { -0.89134643, 0.37865986, 0.24923535 },   { -0.66003482, -0.58649763, -0.46944070 }, { -0.34046404, -0.61268452, 0.71323342 } },
        { { -1.78362582, 0.00833539, 0.48176958 },   { -0.89134643, -0.37865986, 0.24923535 },  { -0.34046404, 0.61268452, 0.71323342 },   { -0.66003482, 0.58649763, -0.46944070 } },
        { { -1.75443338, -0.53048955, -0.23245818 }, { -0.89134643, -0.37865986, 0.24923535 },  { -0.66003482, 0.58649763, -0.46944070 },  { -0.27856911, -0.52975296, -0.80109990 } },
        { { 0.64333783, -1.26181006, -1.23435867 },  { 0.46352525, -0.37865986, -0.80109990 },  { 0.19321436, -0.94897310, 0.24923535 },   { -0.27856911, -0.52975296, -0.80109990 }, { 0.75510347, -0.63775216, -0.15195702 },  { -0.44563042, -0.88222593, -0.15195702 } },
        { { 0.17360783, -0.89445476, -1.60726583 },  { 0.46352525, -0.37865986, -0.80109990 },  { -0.44563042, -0.88222593, -0.15195702 }, { -0.63258896, 0.16727749, -0.75620728 } },
        { { -0.00832462, 1.61332363, -0.90033885 },  { 0.37817051, 0.79788000, -0.46944070 },   { -0.63258896, 0.16727749, -0.75620728 },  { -0.56504347, 0.76377763, 0.31204105 } },
        { { 0.55322148, 1.74943031, -0.21663806 },   { 0.37817051, 0.79788000, -0.46944070 },   { -0.56504347, 0.76377763, 0.31204105 },   { 0.55802279, 0.45585614, 0.69340157 } },
        { { 1.82463267, 0.19306996, -0.21663806 },   { 0.85728812, 0.21138237, -0.46944070 },   { 0.55802279, 0.45585614, 0.69340157 },    { 0.63569043, -0.70606520, 0.31204105 } },
        { { 1.57922808, -0.33003197, -0.90033885 },  { 0.85728812, 0.21138237, -0.46944070 },   { 0.63569043, -0.70606520, 0.31204105 },   { 0.03770647, -0.65324480, -0.75620728 } },
        { { -1.04780921, -0.72475269, -1.38076751 }, { -0.66003482, -0.58649763, -0.46944070 }, { -0.27856911, 0.52975296, -0.80109990 },  { 0.03770647, -0.65324480, -0.75620728 },  { -0.85550387, 0.14463520, -0.49718587 },  { 0.27346525, 0.03663600, -0.96118394 } },
        { { -0.61024931, -1.25011156, -1.21585744 }, { -0.66003482, -0.58649763, -0.46944070 }, { 0.27346525, 0.03663600, -0.96118394 },   { 0.49212673, -0.85715830, -0.15195702 } },
        { { 0.07091137, -1.30592856, 1.30499603 },   { -0.34046404, -0.61268452, 0.71323342 },  { 0.49212673, -0.85715830, -0.15195702 },  { 0.72055136, -0.00000000, 0.69340157 } },
        { { 0.07091137, 1.30592856, 1.30499603 },    { -0.34046404, 0.61268452, 0.71323342 },   { 0.72055136, -0.00000000, 0.69340157 },   { 0.49212673, 0.85715830, -0.15195702 } },
        { { -0.68135862, 1.38420151, -1.07211293 },  { -0.66003482, 0.58649763, -0.46944070 },  { 0.49212673, 0.85715830, -0.15195702 },   { -0.19525091, 0.23402466, -0.95242298 },  { -0.23521207, 0.97161540, 0.02527448 },   { 0.51682408, 0.40130216, -0.75620728 } },
        { { 0.18994345, -0.89112877, -1.60726583 },  { -0.27856911, -0.52975296, -0.80109990 }, { 0.51682408, 0.40130216, -0.75620728 },   { 0.75510347, -0.63775216, -0.15195702 } },
        { { -0.25337907, -1.82646921, 0.11533318 },  { -0.44563042, -0.88222593, -0.15195702 }, { 0.75510347, -0.63775216, -0.15195702 },  { 0.09814571, -0.48204304, 0.87063306 } },
        { { -1.03105590, -1.48163406, 0.39392475 },  { -0.44563042, -0.88222593, -0.15195702 }, { 0.09814571, -0.48204304, 0.87063306 },   { -0.89375704, 0.09338067, 0.43872360 } },
        { { -1.46209469, 1.17133941, 0.14118295 },   { -0.56504347, 0.76377763, 0.31204105 },   { -0.63258896, 0.16727749, -0.75620728 },  { -0.89375704, 0.09338067, 0.43872360 },   { -0.40363271, 0.80944837, -0.42646684 },  { -0.93550246, -0.27527669, -0.22149018 } },
        { { -1.45245196, 0.84739085, 0.76537866 },   { -0.56504347, 0.76377763, 0.31204105 },   { -0.93550246, -0.27527669, -0.22149018 }, { -0.38097190, -0.31122095, 0.87063306 } },
        { { 0.65701423, -1.50376907, 0.91471329 },   { 0.63569043, -0.70606520, 0.31204105 },   { -0.38097190, -0.31122095, 0.87063306 },  { 0.03974302, -0.99780229, -0.05301964 },  { 0.37567431, -0.28173459, 0.88288982 },   { -0.58858886, -0.75377512, 0.29220921 } },
        { { -0.62560859, -1.24864227, -1.20954489 }, { 0.03770647, -0.65324480, -0.75620728 },  { -0.58858886, -0.75377512, 0.29220921 },  { -0.85550387, 0.14463520, -0.49718587 } },
        { { 0.00001304, 0.58206101, -1.75348152 },   { 0.27346525, 0.03663600, -0.96118394 },   { -0.85550387, 0.14463520, -0.49718587 },  { 0.00225469, 0.97516000, -0.22149018 } },
        { { 0.85889073, 0.63604413, -1.50706571 },   { 0.27346525, 0.03663600, -0.96118394 },   { 0.00225469, 0.97516000, -0.22149018 },   { 0.96552182, 0.25909230, 0.02527448 } },
        { { 1.61760258, -0.40756178, 0.86425968 },   { 0.72055136, -0.00000000, 0.69340157 },   { 0.49212673, -0.85715830, -0.15195702 },  { 0.96552182, 0.25909230, 0.02527448 },    { 0.42797710, -0.68988081, 0.58386648 },   { 0.82434763, -0.27066067, -0.49718587 } },
        { { 1.02094617, 1.24415355, -0.90732757 },   { 0.49212673, 0.85715830, -0.15195702 },   { 0.82434763, -0.27066067, -0.49718587 },  { -0.19525091, 0.23402466, -0.95242298 } },
        { { 1.02040251, 1.25418825, -0.89402629 },   { 0.51682408, 0.40130216, -0.75620728 },   { -0.23521207, 0.97161540, 0.02527448 },   { 0.78609446, 0.43540453, 0.43872360 } },
        { { 0.48592011, -0.34378798, 1.78195987 },   { 0.09814571, -0.48204304, 0.87063306 },   { 0.78609446, 0.43540453, 0.43872360 },    { -0.29701064, 0.16012785, 0.94135209 },   { 0.76754147, -0.31191269, 0.55999157 },   { 0.12816507, 0.72714162, 0.67441736 } },
        { { -1.44521604, 0.86214821, 0.76259002 },   { -0.89375704, 0.09338067, 0.43872360 },   { 0.12816507, 0.72714162, 0.67441736 },    { -0.40363271, 0.80944837, -0.42646684 } },
        { { -1.55599381, -0.11613996, -0.98938730 }, { -0.93550246, -0.27527669, -0.22149018 }, { -0.40363271, 0.80944837, -0.42646684 },  { 0.02354539, -0.19676385, -0.98016815 } },
        { { -1.34687786, -0.96852072, -0.81325279 }, { -0.93550246, -0.27527669, -0.22149018 }, { 0.02354539, -0.19676385, -0.98016815 },  { 0.03974302, -0.99780229, -0.05301964 } },
        { { -0.97856563, -1.04870622, 1.16452438 },  { -0.58858886, -0.75377512, 0.29220921 },  { 0.37567431, -0.28173459, 0.88288982 },   { -0.61392928, 0.41018540, 0.67441736 } },
        { { -0.17755789, 1.85831019, 0.21176859 },   { 0.00225469, 0.97516000, -0.22149018 },   { -0.61392928, 0.41018540, 0.67441736 },   { 0.49352020, 0.80502965, 0.32918851 },    { -0.68218673, 0.73113283, -0.00812702 },  { 0.11269756, 0.45585614, 0.88288982 } },
        { { 1.67591188, 0.27091532, 0.72898335 },    { 0.96552182, 0.25909230, 0.02527448 },    { 0.11269756, 0.45585614, 0.88288982 },    { 0.42797710, -0.68988081, 0.58386648 } },
        { { 1.30128478, -1.13486445, -0.65744434 },  { 0.82434763, -0.27066067, -0.49718587 },  { 0.42797710, -0.68988081, 0.58386648 },   { -0.24110415, -0.87177682, -0.42646684 } },
        { { -0.87197536, -0.05913467, -1.62777594 }, { -0.19525091, 0.23402466, -0.95242298 },  { -0.24110415, -0.87177682, -0.42646684 }, { -0.99846231, 0.01618439, -0.05301964 } },
        { { -0.95715203, 1.51302974, 0.45617262 },   { -0.23521207, 0.97161540, 0.02527448 },   { -0.99846231, 0.01618439, -0.05301964 },  { -0.29701064, 0.16012785, 0.94135209 } },
        { { 0.92031471, 1.16811999, 1.09636170 },    { 0.12816507, 0.72714162, 0.67441736 },    { 0.76754147, -0.31191269, 0.55999157 },   { 0.78383977, 0.51975046, -0.33978622 } },
        { { 0.66776003, -0.19676385, -1.74501291 },  { 0.02354539, -0.19676385, -0.98016815 },  { 0.78383977, 0.51975046, -0.33978622 },   { 0.49086807, -0.64421006, -0.58655088 },  { 0.20461186, 0.52260332, -0.82765921 },   { 0.96075584, -0.20137987, -0.19077308 } },
        { { 1.23876126, -0.12990490, 1.36458335 },   { 0.37567431, -0.28173459, 0.88288982 },   { 0.96075584, -0.20137987, -0.19077308 },  { 0.49352020, 0.80502965, 0.32918851 } },
        { { -0.50952985, 0.84945145, 1.55958456 },   { 0.11269756, 0.45585614, 0.88288982 },    { -0.68218673, 0.73113283, -0.00812702 },  { -0.74978146, -0.35247297, 0.55999157 } },
        { { -1.77120441, -0.61507877, -0.11917447 }, { -0.99846231, 0.01618439, -0.05301964 },  { -0.24110415, -0.87177682, -0.42646684 }, { -0.74978146, -0.35247297, 0.55999157 },  { -0.68408244, -0.30476304, -0.66268447 }, { -0.28170838, -0.90126318, 0.32918851 } },
        { { 1.22819771, -1.18793949, 0.70272513 },   { 0.76754147, -0.31191269, 0.55999157 },   { -0.28170838, -0.90126318, 0.32918851 },  { 0.49086807, -0.64421006, -0.58655088 } },
        { { -1.23007661, 1.17871126, -0.71487325 },  { -0.68218673, 0.73113283, -0.00812702 },  { 0.20461186, 0.52260332, -0.82765921 },   { -0.68408244, -0.30476304, -0.66268447 } },
        { { -0.26744187, 1.82499991, 0.10650179 },   { 0.19321436, 0.94897310, 0.24923535 },    { -0.27856911, 0.52975296, -0.80109990 },  { -0.89134643, 0.37865986, 0.24923535 } },
        { { -1.35200266, -1.25468667, 0.10650179 },  { -0.89134643, -0.37865986, 0.24923535 },  { -0.27856911, -0.52975296, -0.80109990 }, { 0.19321436, -0.94897310, 0.24923535 } },
        { { 0.56214943, -0.10204118, -1.75700543 },  { 0.46352525, -0.37865986, -0.80109990 },  { -0.63258896, 0.16727749, -0.75620728 },  { 0.37817051, 0.79788000, -0.46944070 } },
        { { 1.14802213, 0.25283550, -1.42534622 },   { 0.85728812, 0.21138237, -0.46944070 },   { 0.03770647, -0.65324480, -0.75620728 },  { -0.27856911, 0.52975296, -0.80109990 } },
        { { -0.89980599, -1.55636035, -0.42612685 }, { -0.66003482, -0.58649763, -0.46944070 }, { 0.49212673, -0.85715830, -0.15195702 },  { -0.34046404, -0.61268452, 0.71323342 } },
        { { -0.32177592, -0.61268452, 1.71305878 },  { -0.34046404, -0.61268452, 0.71323342 },  { 0.72055136, -0.00000000, 0.69340157 },   { -0.34046404, 0.61268452, 0.71323342 } },
        { { -0.58023522, 1.58254724, 0.75654727 },   { -0.34046404, 0.61268452, 0.71323342 },   { 0.49212673, 0.85715830, -0.15195702 },   { -0.66003482, 0.58649763, -0.46944070 } },
        { { -0.85896517, 0.80253313, -1.42534622 },  { -0.66003482, 0.58649763, -0.46944070 },  { 0.51682408, 0.40130216, -0.75620728 },   { -0.27856911, -0.52975296, -0.80109990 } },
        { { -1.37570327, -1.17538527, -0.37336638 }, { -0.44563042, -0.88222593, -0.15195702 }, { -0.89375704, 0.09338067, 0.43872360 },   { -0.63258896, 0.16727749, -0.75620728 } },
        { { -0.74803823, 1.19222600, 1.19688280 },   { -0.56504347, 0.76377763, 0.31204105 },   { -0.38097190, -0.31122095, 0.87063306 },  { 0.55802279, 0.45585614, 0.69340157 } },
        { { 0.94134818, 0.19106048, 1.57824331 },    { 0.55802279, 0.45585614, 0.69340157 },    { -0.38097190, -0.31122095, 0.87063306 },  { 0.63569043, -0.70606520, 0.31204105 } },
        { { 0.67568971, -1.70269126, 0.24037129 },   { 0.63569043, -0.70606520, 0.31204105 },   { -0.58858886, -0.75377512, 0.29220921 },  { 0.03770647, -0.65324480, -0.75620728 } },
        { { 1.08993643, -0.22815966, -1.47427074 },  { 0.27346525, 0.03663600, -0.96118394 },   { 0.96552182, 0.25909230, 0.02527448 },    { 0.49212673, -0.85715830, -0.15195702 } },
        { { 1.68130438, 0.27661868, 0.71427596 },    { 0.72055136, -0.00000000, 0.69340157 },   { 0.82434763, -0.27066067, -0.49718587 },  { 0.49212673, 0.85715830, -0.15195702 } },
        { { 1.48747990, 0.49513807, -0.97761664 },   { 0.51682408, 0.40130216, -0.75620728 },   { 0.78609446, 0.43540453, 0.43872360 },    { 0.75510347, -0.63775216, -0.15195702 } },
        { { 1.52829172, -0.96054160, 0.39392475 },   { 0.75510347, -0.63775216, -0.15195702 },  { 0.78609446, 0.43540453, 0.43872360 },    { 0.09814571, -0.48204304, 0.87063306 } },
        { { -0.21665199, -0.32240098, 1.80627018 },  { 0.09814571, -0.48204304, 0.87063306 },   { 0.12816507, 0.72714162, 0.67441736 },    { -0.89375704, 0.09338067, 0.43872360 } },
        { { -1.53766643, -1.02250384, 0.05966837 },  { -0.93550246, -0.27527669, -0.22149018 }, { 0.03974302, -0.99780229, -0.05301964 },  { -0.38097190, -0.31122095, 0.87063306 } },
        { { -1.55924468, -0.84761103, 0.51361857 },  { -0.58858886, -0.75377512, 0.29220921 },  { -0.61392928, 0.41018540, 0.67441736 },   { -0.85550387, 0.14463520, -0.49718587 } },
        { { -1.54749128, 0.86624291, -0.51806025 },  { -0.85550387, 0.14463520, -0.49718587 },  { -0.61392928, 0.41018540, 0.67441736 },   { 0.00225469, 0.97516000, -0.22149018 } },
        { { 0.51185490, 1.77229121, 0.10237624 },    { 0.00225469, 0.97516000, -0.22149018 },   { 0.11269756, 0.45585614, 0.88288982 },    { 0.96552182, 0.25909230, 0.02527448 } },
        { { 1.00734239, -0.69910904, -1.38202761 },  { 0.82434763, -0.27066067, -0.49718587 },  { -0.24110415, -0.87177682, -0.42646684 }, { -0.19525091, 0.23402466, -0.95242298 } },
        { { -0.86919640, 0.81029207, -1.41471440 },  { -0.19525091, 0.23402466, -0.95242298 },  { -0.99846231, 0.01618439, -0.05301964 },  { -0.23521207, 0.97161540, 0.02527448 } },
        { { -0.11547473, 1.71075283, 0.68810087 },   { -0.23521207, 0.97161540, 0.02527448 },   { -0.29701064, 0.16012785, 0.94135209 },   { 0.78609446, 0.43540453, 0.43872360 } },
        { { 0.36793625, 1.69700434, 0.63110351 },    { 0.12816507, 0.72714162, 0.67441736 },    { 0.78383977, 0.51975046, -0.33978622 },   { -0.40363271, 0.80944837, -0.42646684 } },
        { { -0.21320488, 1.34355568, -1.25015769 },  { -0.40363271, 0.80944837, -0.42646684 },  { 0.78383977, 0.51975046, -0.33978622 },   { 0.02354539, -0.19676385, -0.98016815 } },
        { { 0.50653075, -0.85515482, -1.55744319 },  { 0.02354539, -0.19676385, -0.98016815 },  { 0.96075584, -0.20137987, -0.19077308 },  { 0.03974302, -0.99780229, -0.05301964 } },
        { { 0.68880822, -1.69626929, 0.24840732 },   { 0.03974302, -0.99780229, -0.05301964 },  { 0.96075584, -0.20137987, -0.19077308 },  { 0.37567431, -0.28173459, 0.88288982 } },
        { { 0.49606888, 0.15853681, 1.77264610 },    { 0.37567431, -0.28173459, 0.88288982 },   { 0.49352020, 0.80502965, 0.32918851 },    { -0.61392928, 0.41018540, 0.67441736 } },
        { { 0.01407338, 0.17923746, 1.83879535 },    { 0.11269756, 0.45585614, 0.88288982 },    { -0.74978146, -0.35247297, 0.55999157 },  { 0.42797710, -0.68988081, 0.58386648 } },
        { { 0.16248411, -1.59267095, 0.92222047 },   { 0.42797710, -0.68988081, 0.58386648 },   { -0.74978146, -0.35247297, 0.55999157 },  { -0.24110415, -0.87177682, -0.42646684 } },
        { { -1.74233201, -0.32573511, 0.52121804 },  { -0.99846231, 0.01618439, -0.05301964 },  { -0.28170838, -0.90126318, 0.32918851 },  { -0.29701064, 0.16012785, 0.94135209 } },
        { { -0.20795347, -0.33653700, 1.80471346 },  { -0.29701064, 0.16012785, 0.94135209 },   { -0.28170838, -0.90126318, 0.32918851 },  { 0.76754147, -0.31191269, 0.55999157 } },
        { { 1.73075818, -0.51772550, 0.38720653 },   { 0.76754147, -0.31191269, 0.55999157 },   { 0.49086807, -0.64421006, -0.58655088 },  { 0.78383977, 0.51975046, -0.33978622 } },
        { { 0.98701806, 1.05379497, -1.15273759 },   { 0.20461186, 0.52260332, -0.82765921 },   { 0.49352020, 0.80502965, 0.32918851 },    { 0.96075584, -0.20137987, -0.19077308 } },
        { { 0.50104074, 1.77603626, 0.09025423 },    { 0.49352020, 0.80502965, 0.32918851 },    { 0.20461186, 0.52260332, -0.82765921 },   { -0.68218673, 0.73113283, -0.00812702 } },
        { { -1.68021146, 0.76598589, -0.06039468 },  { -0.68218673, 0.73113283, -0.00812702 },  { -0.68408244, -0.30476304, -0.66268447 }, { -0.74978146, -0.35247297, 0.55999157 } },
        { { -0.90807738, -1.17741775, -1.09661997 }, { -0.68408244, -0.30476304, -0.66268447 }, { 0.49086807, -0.64421006, -0.58655088 },  { -0.28170838, -0.90126318, 0.32918851 } },
        { { 0.49624364, -0.84530525, -1.56610783 },  { 0.49086807, -0.64421006, -0.58655088 },  { -0.68408244, -0.30476304, -0.66268447 }, { 0.20461186, 0.52260332, -0.82765921 } }
    },
    ["截角大十二面体"] = {
        { { 0.65361158, 0.85065081, 1.36478892 },    { 0.51355434, 0.00000000, 0.85805707 },    { 0.85805707, 0.16464716, 0.48644566 },    { 0.90191985, 0.43105186, 0.02710869 },    { 0.62838859, 0.69745656, -0.34450273 },   { 0.14194293, 0.86210372, -0.48644566 },   { -0.37161141, 0.86210372, -0.34450273 },  { -0.71611414, 0.69745656, 0.02710869 },   { -0.75997692, 0.43105186, 0.48644566 },   { -0.48644566, 0.16464716, 0.85805707 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.69866572, -1.07275727, 1.17240000 },   { 0.09058750, -0.31191206, 0.94578263 },   { -0.24928451, -0.65194921, 0.71611414 },  { -0.37624213, -0.89022882, 0.25677717 },  { -0.24179186, -0.93573617, -0.25677717 }, { 0.10271087, -0.77108901, -0.62838859 },  { 0.52567772, -0.45917695, -0.71611414 },  { 0.86554973, -0.11913980, -0.48644566 },  { 0.99250734, 0.11913980, -0.02710869 },   { 0.85805707, 0.16464716, 0.48644566 },    { 0.51355434, 0.00000000, 0.85805707 } },
        { { -1.45461528, 0.66616596, 1.16629778 },   { -0.75997692, 0.43105186, 0.48644566 },   { -0.69649811, -0.04550736, 0.71611414 },  { -0.52567772, 0.45917695, 0.71611414 },   { -0.86554973, 0.11913980, 0.48644566 },   { -0.48644566, 0.16464716, 0.85805707 } },
        { { 1.52684423, -0.41683511, 0.71306303 },   { 0.58166387, -0.65194921, 0.48644566 },   { 0.71611414, -0.69745656, -0.02710869 },  { 0.75997692, -0.43105186, -0.48644566 },  { 0.69649811, 0.04550736, -0.71611414 },   { 0.54992446, 0.55019167, -0.62838859 },   { 0.37624213, 0.89022882, -0.25677717 },   { 0.24179186, 0.93573617, 0.25677717 },    { 0.19792908, 0.66933147, 0.71611414 },    { 0.26140789, 0.19277225, 0.94578263 },    { 0.40798153, -0.31191206, 0.85805707 } },
        { { 0.77888259, -0.08980560, 1.81802367 },   { 0.51355434, 0.00000000, 0.85805707 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.40798153, -0.31191206, 0.85805707 },   { 0.26140789, 0.19277225, 0.94578263 },    { 0.09058750, -0.31191206, 0.94578263 } },
        { { 0.00259605, -1.07275727, 1.36478892 },   { 0.40798153, -0.31191206, 0.85805707 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.48644566, 0.16464716, 0.85805707 },   { -0.86554973, 0.11913980, 0.48644566 },   { -0.99250734, -0.11913980, 0.02710869 },  { -0.81882501, -0.45917695, -0.34450273 }, { -0.41084347, -0.77108901, -0.48644566 }, { 0.07560218, -0.93573617, -0.34450273 },  { 0.45470625, -0.89022882, 0.02710869 },   { 0.58166387, -0.65194921, 0.48644566 } },
        { { 1.27093521, 0.64170541, -0.99317751 },   { 0.86554973, -0.11913980, -0.48644566 },  { 0.48644566, -0.16464716, -0.85805707 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.40798153, 0.31191206, -0.85805707 },  { -0.58166387, 0.65194921, -0.48644566 },  { -0.45470625, 0.89022882, -0.02710869 },  { -0.07560218, 0.93573617, 0.34450273 },   { 0.41084347, 0.77108901, 0.48644566 },    { 0.81882501, 0.45917695, 0.34450273 },    { 0.99250734, 0.11913980, -0.02710869 } },
        { { 1.66003702, -0.28062146, -0.42307495 },  { 0.96539866, -0.04550736, 0.25677717 },   { 0.79457826, -0.55019167, 0.25677717 },   { 0.45470625, -0.89022882, 0.02710869 },   { 0.07560218, -0.93573617, -0.34450273 },  { -0.19792908, -0.66933147, -0.71611414 }, { -0.26140789, -0.19277225, -0.94578263 }, { -0.09058750, 0.31191206, -0.94578263 },  { 0.24928451, 0.65194921, -0.71611414 },   { 0.62838859, 0.69745656, -0.34450273 },   { 0.90191985, 0.43105186, 0.02710869 } },
        { { -1.03377407, -1.45830178, 0.85123458 },  { -0.62838859, -0.69745656, 0.34450273 },  { -0.14194293, -0.86210372, 0.48644566 },  { -0.54992446, -0.55019167, 0.62838859 },  { -0.37624213, -0.89022882, 0.25677717 },  { -0.24928451, -0.65194921, 0.71611414 } },
        { { -0.43116987, -0.13531295, 1.67608074 },  { -0.69649811, -0.04550736, 0.71611414 },  { -0.54992446, -0.55019167, 0.62838859 },  { -0.14194293, -0.86210372, 0.48644566 },  { 0.37161141, -0.86210372, 0.34450273 },   { 0.79457826, -0.55019167, 0.25677717 },   { 0.96539866, -0.04550736, 0.25677717 },   { 0.81882501, 0.45917695, 0.34450273 },    { 0.41084347, 0.77108901, 0.48644566 },    { -0.10271087, 0.77108901, 0.62838859 },   { -0.52567772, 0.45917695, 0.71611414 } },
        { { -1.80323744, -0.39976126, -0.71306303 }, { -0.85805707, -0.16464716, -0.48644566 }, { -0.90191985, -0.43105186, -0.02710869 }, { -0.96539866, 0.04550736, -0.25677717 },  { -0.81882501, -0.45917695, -0.34450273 }, { -0.99250734, -0.11913980, 0.02710869 } },
        { { -0.97968964, 1.62294894, -0.57112010 },  { -0.37161141, 0.86210372, -0.34450273 },  { -0.79457826, 0.55019167, -0.25677717 },  { -0.45470625, 0.89022882, -0.02710869 },  { -0.58166387, 0.65194921, -0.48644566 },  { -0.71611414, 0.69745656, 0.02710869 } },
        { { 0.38184910, 1.78638698, 0.76350903 },    { 0.24179186, 0.93573617, 0.25677717 },    { -0.10271087, 0.77108901, 0.62838859 },   { 0.41084347, 0.77108901, 0.48644566 },    { -0.07560218, 0.93573617, 0.34450273 },   { 0.19792908, 0.66933147, 0.71611414 } },
        { { 0.23155417, -1.71275453, -0.16222913 },  { 0.37161141, -0.86210372, 0.34450273 },   { -0.14194293, -0.86210372, 0.48644566 },  { -0.62838859, -0.69745656, 0.34450273 },  { -0.90191985, -0.43105186, -0.02710869 }, { -0.85805707, -0.16464716, -0.48644566 }, { -0.51355434, 0.00000000, -0.85805707 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.48644566, -0.16464716, -0.85805707 },  { 0.75997692, -0.43105186, -0.48644566 },  { 0.71611414, -0.69745656, -0.02710869 } },
        { { 1.84710021, 0.66616596, 0.25372606 },    { 0.90191985, 0.43105186, 0.02710869 },    { 0.85805707, 0.16464716, 0.48644566 },    { 0.99250734, 0.11913980, -0.02710869 },   { 0.81882501, 0.45917695, 0.34450273 },    { 0.96539866, -0.04550736, 0.25677717 } },
        { { -0.94392287, -0.41683511, 1.39596626 },  { -0.24928451, -0.65194921, 0.71611414 },  { 0.09058750, -0.31191206, 0.94578263 },   { 0.26140789, 0.19277225, 0.94578263 },    { 0.19792908, 0.66933147, 0.71611414 },    { -0.07560218, 0.93573617, 0.34450273 },   { -0.45470625, 0.89022882, -0.02710869 },  { -0.79457826, 0.55019167, -0.25677717 },  { -0.96539866, 0.04550736, -0.25677717 },  { -0.90191985, -0.43105186, -0.02710869 }, { -0.62838859, -0.69745656, 0.34450273 } },
        { { -1.60058557, 0.64170541, -0.19950869 },  { -0.99250734, -0.11913980, 0.02710869 },  { -0.86554973, 0.11913980, 0.48644566 },   { -0.52567772, 0.45917695, 0.71611414 },   { -0.10271087, 0.77108901, 0.62838859 },   { 0.24179186, 0.93573617, 0.25677717 },    { 0.37624213, 0.89022882, -0.25677717 },   { 0.24928451, 0.65194921, -0.71611414 },   { -0.09058750, 0.31191206, -0.94578263 },  { -0.51355434, 0.00000000, -0.85805707 },  { -0.85805707, -0.16464716, -0.48644566 } },
        { { -1.64167848, -0.28062146, 0.48949677 },  { -0.69649811, -0.04550736, 0.71611414 },  { -0.75997692, 0.43105186, 0.48644566 },   { -0.71611414, 0.69745656, 0.02710869 },   { -0.58166387, 0.65194921, -0.48644566 },  { -0.40798153, 0.31191206, -0.85805707 },  { -0.26140789, -0.19277225, -0.94578263 }, { -0.19792908, -0.66933147, -0.71611414 }, { -0.24179186, -0.93573617, -0.25677717 }, { -0.37624213, -0.89022882, 0.25677717 },  { -0.54992446, -0.55019167, 0.62838859 } },
        { { 1.32419237, -1.45830178, 0.19950869 },   { 0.71611414, -0.69745656, -0.02710869 },  { 0.58166387, -0.65194921, 0.48644566 },   { 0.45470625, -0.89022882, 0.02710869 },   { 0.79457826, -0.55019167, 0.25677717 },   { 0.37161141, -0.86210372, 0.34450273 } },
        { { -0.16261737, -0.68128342, -1.58835519 }, { 0.10271087, -0.77108901, -0.62838859 },  { -0.41084347, -0.77108901, -0.48644566 }, { -0.81882501, -0.45917695, -0.34450273 }, { -0.96539866, 0.04550736, -0.25677717 },  { -0.79457826, 0.55019167, -0.25677717 },  { -0.37161141, 0.86210372, -0.34450273 },  { 0.14194293, 0.86210372, -0.48644566 },   { 0.54992446, 0.55019167, -0.62838859 },   { 0.69649811, 0.04550736, -0.71611414 },   { 0.52567772, -0.45917695, -0.71611414 } },
        { { -0.33798632, -1.51998228, -1.22284599 }, { -0.19792908, -0.66933147, -0.71611414 }, { 0.07560218, -0.93573617, -0.34450273 },  { -0.41084347, -0.77108901, -0.48644566 }, { 0.10271087, -0.77108901, -0.62838859 },  { -0.24179186, -0.93573617, -0.25677717 } },
        { { -0.35591574, 0.40171765, -1.90574923 },  { -0.09058750, 0.31191206, -0.94578263 },  { -0.26140789, -0.19277225, -0.94578263 }, { -0.40798153, 0.31191206, -0.85805707 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.51355434, 0.00000000, -0.85805707 } },
        { { 0.95530995, 1.31103688, -1.13512044 },   { 0.54992446, 0.55019167, -0.62838859 },   { 0.14194293, 0.86210372, -0.48644566 },   { 0.62838859, 0.69745656, -0.34450273 },   { 0.24928451, 0.65194921, -0.71611414 },   { 0.37624213, 0.89022882, -0.25677717 } },
        { { 1.22031608, -0.69429105, -1.39596626 },  { 0.52567772, -0.45917695, -0.71611414 },  { 0.69649811, 0.04550736, -0.71611414 },   { 0.75997692, -0.43105186, -0.48644566 },  { 0.48644566, -0.16464716, -0.85805707 },  { 0.86554973, -0.11913980, -0.48644566 } }
    },
    ["星形截角截半立方体"] = {
        { { 1.28951406, 0.22094238, 1.41752717 },    { 0.83050947, 0.00000000, 0.55700451 },    { 0.17404147, 0.64913052, 0.74049925 },    { 0.27191795, -0.26887866, 0.92399399 },   { 0.78996770, 0.38025185, 0.48099850 },    { -0.04054177, 0.38025185, 0.92399399 },   { 0.61592623, -0.26887866, 0.74049925 },  { 0.51804976, 0.64913052, 0.55700451 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.60505959, 0.95582325, -0.05329460 },   { 0.89132212, 0.31194997, -0.32898648 },   { 0.23485412, 0.96108048, -0.14549174 },   { 0.17404147, 0.64913052, 0.74049925 },    { 0.83050947, 0.00000000, 0.55700451 } },
        { { 1.07133740, -0.39643981, -0.14059599 },  { 0.61592623, -0.26887866, 0.74049925 },   { -0.05589411, -0.87493788, 0.48099850 },  { -0.82559093, -0.56298791, 0.03800301 },  { -0.92346741, 0.35502127, -0.14549174 },  { -0.25164707, 0.96108048, 0.11400902 },   { 0.51804976, 0.64913052, 0.55700451 } },
        { { -0.94907431, 1.65071244, 0.30895261 },   { -0.25164707, 0.96108048, 0.11400902 },   { -0.92346741, 0.35502127, -0.14549174 },  { -0.49141972, 0.56298791, 0.66449324 },   { -0.43060708, 0.87493788, -0.22149775 },  { -0.94865683, 0.22580736, 0.22149775 },   { -0.27683649, 0.83186658, 0.48099850 },  { -0.70888417, 0.62389993, -0.32898648 }, { -0.76969682, 0.31194997, 0.55700451 } },
        { { 0.65040507, -0.92387953, 0.21935230 },   { 0.83050947, 0.00000000, 0.55700451 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.76969682, 0.31194997, 0.55700451 },   { -0.70888417, 0.62389993, -0.32898648 },  { 0.12162530, 0.62389993, -0.77198197 },   { 0.89132212, 0.31194997, -0.32898648 } },
        { { 1.44169474, 1.00158192, -0.79962195 },   { 0.89132212, 0.31194997, -0.32898648 },   { 0.12162530, 0.62389993, -0.77198197 },   { 0.55367298, 0.83186658, 0.03800301 },    { 0.71236211, 0.22580736, -0.66449324 },   { 0.05589411, 0.87493788, -0.48099850 },   { 0.82559093, 0.56298791, -0.03800301 },  { 0.39354324, 0.35502127, -0.84798798 },  { 0.23485412, 0.96108048, -0.14549174 } },
        { { 1.24832787, -1.20635145, 0.69213322 },   { 0.43060708, -0.87493788, 0.22149775 },   { 0.94865683, -0.22580736, -0.22149775 },  { 0.78996770, 0.38025185, 0.48099850 },    { 0.27191795, -0.26887866, 0.92399399 } },
        { { -0.81286750, 1.59918680, -0.52393007 },  { -0.70888417, 0.62389993, -0.32898648 },  { -0.27683649, 0.83186658, 0.48099850 },   { 0.55367298, 0.83186658, 0.03800301 },    { 0.12162530, 0.62389993, -0.77198197 } },
        { { -1.70791868, -0.56298791, 0.50863848 },  { -0.82559093, -0.56298791, 0.03800301 },  { -0.39354324, -0.35502127, 0.84798798 },  { -0.49141972, 0.56298791, 0.66449324 },   { -0.92346741, 0.35502127, -0.14549174 } },
        { { 0.44005925, 1.04900910, -0.17499527 },   { 0.78996770, 0.38025185, 0.48099850 },    { 0.94865683, -0.22580736, -0.22149775 },  { 0.27683649, -0.83186658, -0.48099850 },  { -0.55367298, -0.83186658, -0.03800301 }, { -0.71236211, -0.22580736, 0.66449324 },  { -0.04054177, 0.38025185, 0.92399399 } },
        { { -1.26273473, -0.91543932, 1.13512871 },  { -0.71236211, -0.22580736, 0.66449324 },  { -0.55367298, -0.83186658, -0.03800301 }, { -0.12162530, -0.62389993, 0.77198197 },  { -0.89132212, -0.31194997, 0.32898648 },  { -0.23485412, -0.96108048, 0.14549174 },  { -0.39354324, -0.35502127, 0.84798798 }, { -0.82559093, -0.56298791, 0.03800301 }, { -0.05589411, -0.87493788, 0.48099850 } },
        { { -0.59874838, -0.44294988, 0.87749151 },  { -0.94865683, 0.22580736, 0.22149775 },   { -0.78996770, -0.38025185, -0.48099850 }, { 0.04054177, -0.38025185, -0.92399399 },  { 0.71236211, 0.22580736, -0.66449324 },   { 0.55367298, 0.83186658, 0.03800301 },    { -0.27683649, 0.83186658, 0.48099850 } },
        { { -0.71350606, -0.39643981, 0.81144325 },  { 0.27191795, -0.26887866, 0.92399399 },   { 0.17404147, 0.64913052, 0.74049925 },    { 0.23485412, 0.96108048, -0.14549174 },   { 0.39354324, 0.35502127, -0.84798798 },   { 0.49141972, -0.56298791, -0.66449324 },  { 0.43060708, -0.87493788, 0.22149775 } },
        { { -0.39951706, 1.00249902, 0.40009674 },   { 0.05589411, 0.87493788, -0.48099850 },   { -0.61592623, 0.26887866, -0.74049925 },  { -0.51804976, -0.64913052, -0.55700451 }, { 0.25164707, -0.96108048, -0.11400902 },  { 0.92346741, -0.35502127, 0.14549174 },   { 0.82559093, 0.56298791, -0.03800301 } },
        { { 1.62089465, -1.04465322, -0.04945186 },  { 0.92346741, -0.35502127, 0.14549174 },   { 0.25164707, -0.96108048, -0.11400902 },  { 0.76969682, -0.31194997, -0.55700451 },  { 0.70888417, -0.62389993, 0.32898648 },   { 0.27683649, -0.83186658, -0.48099850 },  { 0.94865683, -0.22580736, -0.22149775 }, { 0.43060708, -0.87493788, 0.22149775 },  { 0.49141972, -0.56298791, -0.66449324 } },
        { { 0.10514872, -0.04883828, -1.86526493 },  { 0.04054177, -0.38025185, -0.92399399 },  { -0.61592623, 0.26887866, -0.74049925 },  { 0.05589411, 0.87493788, -0.48099850 },   { 0.71236211, 0.22580736, -0.66449324 } },
        { { -1.08963874, 0.60029224, -1.39462946 },  { -0.27191795, 0.26887866, -0.92399399 },  { -0.78996770, -0.38025185, -0.48099850 }, { -0.94865683, 0.22580736, 0.22149775 },   { -0.43060708, 0.87493788, -0.22149775 } },
        { { 0.38081981, -1.80715344, -0.28605490 },  { 0.27683649, -0.83186658, -0.48099850 },  { 0.70888417, -0.62389993, 0.32898648 },   { -0.12162530, -0.62389993, 0.77198197 },  { -0.55367298, -0.83186658, -0.03800301 } },
        { { -0.73092254, 0.04793628, -1.78451665 },  { -0.27191795, 0.26887866, -0.92399399 },  { -0.17404147, -0.64913052, -0.74049925 }, { -0.83050947, -0.00000000, -0.55700451 }, { -0.00000000, -0.00000000, -1.00000000 }, { -0.51804976, -0.64913052, -0.55700451 }, { -0.61592623, 0.26887866, -0.74049925 }, { 0.04054177, -0.38025185, -0.92399399 }, { -0.78996770, -0.38025185, -0.48099850 } },
        { { 0.55481694, 1.00249902, -0.10894701 },   { -0.43060708, 0.87493788, -0.22149775 },  { -0.49141972, 0.56298791, 0.66449324 },   { -0.39354324, -0.35502127, 0.84798798 },  { -0.23485412, -0.96108048, 0.14549174 },  { -0.17404147, -0.64913052, -0.74049925 }, { -0.27191795, 0.26887866, -0.92399399 } },
        { { -0.34945948, -1.29300381, -1.30333185 }, { -0.51804976, -0.64913052, -0.55700451 }, { -0.00000000, -0.00000000, -1.00000000 }, { 0.76969682, -0.31194997, -0.55700451 },  { 0.25164707, -0.96108048, -0.11400902 } },
        { { 0.94980122, 0.61192957, -0.21935230 },   { 0.76969682, -0.31194997, -0.55700451 },  { -0.00000000, -0.00000000, -1.00000000 }, { -0.83050947, -0.00000000, -0.55700451 }, { -0.89132212, -0.31194997, 0.32898648 },  { -0.12162530, -0.62389993, 0.77198197 },  { 0.70888417, -0.62389993, 0.32898648 } },
        { { 0.34945948, 1.29300381, 1.30333185 },    { 0.51804976, 0.64913052, 0.55700451 },    { -0.25164707, 0.96108048, 0.11400902 },   { -0.76969682, 0.31194997, 0.55700451 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.10514872, 0.04883828, 1.86526493 },   { -0.04054177, 0.38025185, 0.92399399 },   { -0.71236211, -0.22580736, 0.66449324 },  { -0.05589411, -0.87493788, 0.48099850 },  { 0.61592623, -0.26887866, 0.74049925 } },
        { { 1.70791868, 0.56298791, -0.50863848 },   { 0.82559093, 0.56298791, -0.03800301 },   { 0.92346741, -0.35502127, 0.14549174 },   { 0.49141972, -0.56298791, -0.66449324 },  { 0.39354324, 0.35502127, -0.84798798 } },
        { { -1.60505959, -0.95582326, 0.05329460 },  { -0.89132212, -0.31194997, 0.32898648 },  { -0.83050947, -0.00000000, -0.55700451 }, { -0.17404147, -0.64913052, -0.74049925 }, { -0.23485412, -0.96108048, 0.14549174 } }
    },
    ["大十二面体"] = {
        { { 1.17082039, 0.85065081, 0.89442719 },    { 0.89442719, 0.00000000, 0.44721360 },    { 0.72360680, 0.52573111, -0.44721360 },  { -0.27639320, 0.85065081, -0.44721360 },  { -0.72360680, 0.52573111, 0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.44721360, 0.00000000, -0.89442719 },   { 0.72360680, -0.52573111, -0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.27639320, 0.85065081, -0.44721360 },  { 0.27639320, 0.85065081, 0.44721360 },    { 0.89442719, 0.00000000, 0.44721360 } },
        { { -1.17082039, 0.85065081, -0.89442719 },  { -0.27639320, 0.85065081, -0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.27639320, -0.85065081, -0.44721360 }, { -0.72360680, -0.52573111, 0.44721360 },  { -0.72360680, 0.52573111, 0.44721360 } },
        { { 0.44721360, -1.37638192, -0.89442719 },  { -0.27639320, -0.85065081, -0.44721360 }, { 0.00000000, 0.00000000, -1.00000000 },  { 0.72360680, 0.52573111, -0.44721360 },   { 0.89442719, 0.00000000, 0.44721360 },    { 0.27639320, -0.85065081, 0.44721360 } },
        { { 0.44721360, 1.37638192, -0.89442719 },   { 0.72360680, 0.52573111, -0.44721360 },   { 0.00000000, 0.00000000, -1.00000000 },  { -0.89442719, 0.00000000, -0.44721360 },  { -0.72360680, 0.52573111, 0.44721360 },   { 0.27639320, 0.85065081, 0.44721360 } },
        { { -1.17082039, -0.85065081, -0.89442719 }, { -0.89442719, 0.00000000, -0.44721360 },  { 0.00000000, 0.00000000, -1.00000000 },  { 0.72360680, -0.52573111, -0.44721360 },  { 0.27639320, -0.85065081, 0.44721360 },   { -0.72360680, -0.52573111, 0.44721360 } },
        { { 1.17082039, -0.85065081, 0.89442719 },   { 0.89442719, 0.00000000, 0.44721360 },    { 0.00000000, 0.00000000, 1.00000000 },   { -0.72360680, -0.52573111, 0.44721360 },  { -0.27639320, -0.85065081, -0.44721360 }, { 0.72360680, -0.52573111, -0.44721360 } },
        { { -0.44721360, -1.37638192, 0.89442719 },  { 0.27639320, -0.85065081, 0.44721360 },   { 0.00000000, 0.00000000, 1.00000000 },   { -0.72360680, 0.52573111, 0.44721360 },   { -0.89442719, 0.00000000, -0.44721360 },  { -0.27639320, -0.85065081, -0.44721360 } },
        { { 0.27639320, 0.85065081, 1.44721360 },    { 0.27639320, 0.85065081, 0.44721360 },    { -0.72360680, 0.52573111, 0.44721360 },  { -0.72360680, -0.52573111, 0.44721360 },  { 0.27639320, -0.85065081, 0.44721360 },   { 0.89442719, 0.00000000, 0.44721360 } },
        { { -0.27639320, -0.85065081, -1.44721360 }, { -0.27639320, -0.85065081, -0.44721360 }, { -0.89442719, 0.00000000, -0.44721360 }, { -0.27639320, 0.85065081, -0.44721360 },  { 0.72360680, 0.52573111, -0.44721360 },   { 0.72360680, -0.52573111, -0.44721360 } },
        { { 1.17082039, -0.85065081, 0.89442719 },   { 0.27639320, -0.85065081, 0.44721360 },   { 0.72360680, -0.52573111, -0.44721360 }, { 0.72360680, 0.52573111, -0.44721360 },   { 0.27639320, 0.85065081, 0.44721360 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { -1.44721360, 0.00000000, 0.89442719 },   { -0.72360680, -0.52573111, 0.44721360 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.27639320, 0.85065081, 0.44721360 },    { -0.27639320, 0.85065081, -0.44721360 },  { -0.89442719, 0.00000000, -0.44721360 } }
    },
    ["大二十面半十二面体"] = {
        { { 0.95105652, 1.00000000, -0.30901699 },   { 0.95105652, 0.00000000, -0.30901699 },   { -0.58778525, 0.00000000, -0.80901699 },  { -0.58778525, 0.00000000, 0.80901699 },  { 0.95105652, -0.00000000, 0.30901699 },   { -0.00000000, 0.00000000, -1.00000000 }, { -0.95105652, 0.00000000, 0.30901699 },   { 0.58778525, -0.00000000, 0.80901699 },  { 0.58778525, 0.00000000, -0.80901699 },   { -0.95105652, 0.00000000, -0.30901699 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.70171861, -0.40343721, -1.15966780 }, { -0.42532540, -0.85065081, -0.30901699 }, { -0.68819096, 0.52573111, 0.50000000 },   { 0.85065081, 0.52573111, 0.00000000 },   { 0.16245985, -0.85065081, -0.50000000 },  { -0.95105652, 0.00000000, 0.30901699 },  { 0.42532540, 0.85065081, 0.30901699 },    { 0.68819096, -0.52573111, -0.50000000 }, { -0.85065081, -0.52573111, -0.00000000 }, { -0.16245985, 0.85065081, 0.50000000 },  { 0.95105652, 0.00000000, -0.30901699 } },
        { { 0.40019278, -0.79465447, -1.38636726 },  { 0.58778525, 0.00000000, -0.80901699 },   { 0.16245985, -0.85065081, 0.50000000 },   { -0.95105652, 0.00000000, -0.30901699 } },
        { { -1.22744972, 0.44721360, 0.54163381 },   { -0.95105652, 0.00000000, -0.30901699 },  { 0.16245985, -0.85065081, 0.50000000 },   { 0.85065081, 0.52573111, 0.00000000 },   { -0.68819096, 0.52573111, -0.50000000 },  { -0.42532540, -0.85065081, 0.30901699 }, { 0.95105652, -0.00000000, 0.30901699 },   { -0.16245985, 0.85065081, -0.50000000 }, { -0.85065081, -0.52573111, -0.00000000 }, { 0.68819096, -0.52573111, 0.50000000 },  { 0.42532540, 0.85065081, -0.30901699 } },
        { { 1.05752003, 0.33813864, -0.23166673 },   { 0.26286556, 0.52573111, -0.80901699 },   { -0.68819096, 0.52573111, 0.50000000 },   { -0.42532540, -0.85065081, -0.30901699 } },
        { { 0.76346404, -0.79465447, 0.26833327 },   { 0.95105652, 0.00000000, -0.30901699 },   { -0.16245985, 0.85065081, 0.50000000 },   { -0.58778525, 0.00000000, -0.80901699 } },
        { { 1.21997988, 0.66305833, -0.88636726 },   { 0.42532540, 0.85065081, -0.30901699 },   { 0.68819096, -0.52573111, 0.50000000 },   { -0.26286556, -0.52573111, -0.80901699 } },
        { { -1.31975260, -0.40343721, -0.30901699 }, { -0.42532540, -0.85065081, -0.30901699 }, { 0.00000000, 0.00000000, 1.00000000 },    { 0.42532540, 0.85065081, -0.30901699 },  { -0.26286556, -0.52573111, -0.80901699 }, { -0.26286556, -0.52573111, 0.80901699 }, { 0.42532540, 0.85065081, 0.30901699 },    { -0.00000000, 0.00000000, -1.00000000 }, { -0.42532540, -0.85065081, 0.30901699 },  { 0.26286556, 0.52573111, 0.80901699 },   { 0.26286556, 0.52573111, -0.80901699 } },
        { { -0.46074124, 0.07851752, 1.33474811 },   { 0.26286556, 0.52573111, 0.80901699 },    { -0.68819096, 0.52573111, -0.50000000 },  { 0.16245985, -0.85065081, -0.50000000 }, { 0.58778525, -0.00000000, 0.80901699 },   { -0.52573111, 0.85065081, 0.00000000 },  { -0.26286556, -0.52573111, -0.80901699 }, { 0.68819096, -0.52573111, 0.50000000 },  { -0.16245985, 0.85065081, 0.50000000 },   { -0.58778525, 0.00000000, -0.80901699 }, { 0.52573111, -0.85065081, -0.00000000 } },
        { { 1.24933791, -0.40343721, 0.52573111 },   { 0.52573111, -0.85065081, -0.00000000 },  { 0.26286556, 0.52573111, -0.80901699 },   { -0.68819096, 0.52573111, 0.50000000 },  { 0.16245985, -0.85065081, 0.50000000 },   { 0.58778525, 0.00000000, -0.80901699 },  { -0.52573111, 0.85065081, 0.00000000 },   { -0.26286556, -0.52573111, 0.80901699 }, { 0.68819096, -0.52573111, -0.50000000 },  { -0.16245985, 0.85065081, -0.50000000 }, { -0.58778525, 0.00000000, 0.80901699 } },
        { { 0.99172196, -0.33813864, 0.43417236 },   { 0.68819096, -0.52573111, -0.50000000 },  { -0.16245985, 0.85065081, -0.50000000 },  { -0.85065081, -0.52573111, -0.00000000 } },
        { { -0.38465996, 0.71332359, 1.43417236 },   { -0.68819096, 0.52573111, 0.50000000 },   { 0.16245985, -0.85065081, 0.50000000 },   { 0.85065081, 0.52573111, 0.00000000 } },
        { { -1.13864899, -0.79465447, 0.88636726 },  { -0.95105652, 0.00000000, 0.30901699 },   { 0.16245985, -0.85065081, -0.50000000 },  { 0.58778525, -0.00000000, 0.80901699 } },
        { { 1.19484725, 0.79465447, 0.80901699 },    { 0.58778525, -0.00000000, 0.80901699 },   { 0.58778525, 0.00000000, -0.80901699 },   { -0.52573111, 0.85065081, 0.00000000 } },
        { { -1.50797806, 0.66305833, 0.00000000 },   { -0.52573111, 0.85065081, 0.00000000 },   { -0.26286556, -0.52573111, -0.80901699 }, { -0.26286556, -0.52573111, 0.80901699 } },
        { { 0.36932907, -1.03824328, -0.26833327 },  { -0.42532540, -0.85065081, 0.30901699 },  { -0.68819096, 0.52573111, -0.50000000 },  { 0.26286556, 0.52573111, 0.80901699 } },
        { { -0.77537773, -0.79465447, 0.23166673 },  { -0.58778525, 0.00000000, 0.80901699 },   { -0.16245985, 0.85065081, -0.50000000 },  { 0.95105652, -0.00000000, 0.30901699 } },
        { { 1.15418181, 0.71332359, -0.93417236 },   { 0.85065081, 0.52573111, 0.00000000 },    { 0.16245985, -0.85065081, -0.50000000 },  { -0.68819096, 0.52573111, -0.50000000 } },
        { { 0.53178892, -0.71332359, 1.38636726 },   { -0.26286556, -0.52573111, 0.80901699 },  { 0.68819096, -0.52573111, -0.50000000 },  { 0.42532540, 0.85065081, 0.30901699 } },
        { { -0.45993304, -0.79465447, -0.66583908 }, { -0.95105652, 0.00000000, -0.30901699 },  { 0.42532540, 0.85065081, -0.30901699 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -1.15418181, -0.71332359, 0.93417236 },  { -0.85065081, -0.52573111, -0.00000000 }, { 0.68819096, -0.52573111, 0.50000000 },   { -0.16245985, 0.85065081, 0.50000000 } },
        { { 1.24511250, 0.71332359, 0.80901699 },    { 0.26286556, 0.52573111, 0.80901699 },    { 0.52573111, -0.85065081, -0.00000000 },  { 0.26286556, 0.52573111, -0.80901699 } },
        { { 0.49112347, -0.79465447, -0.64317791 },  { -0.00000000, 0.00000000, -1.00000000 },  { 0.42532540, 0.85065081, 0.30901699 },    { -0.95105652, 0.00000000, 0.30901699 } },
        { { 0.49112347, -0.79465447, -1.35682209 },  { -0.00000000, 0.00000000, -1.00000000 },  { 0.95105652, -0.00000000, 0.30901699 },   { -0.42532540, -0.85065081, 0.30901699 } },
        { { 1.44217999, -0.79465447, 0.04780510 },   { 0.95105652, 0.00000000, -0.30901699 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.42532540, -0.85065081, -0.30901699 } },
        { { -1.19484725, -0.79465447, 0.80901699 },  { -0.58778525, 0.00000000, 0.80901699 },   { -0.58778525, 0.00000000, -0.80901699 },  { 0.52573111, -0.85065081, -0.00000000 } }
    },
    ["大反屈扭棱截半二十面体"] = {
        { { 0.71132558, 0.98208283, -0.58182345 },   { 0.87378185, 0.00000000, -0.48631809 },   { -0.82723552, -0.28138251, -0.48631809 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.16245627, -0.98208283, 0.90449465 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.82723552, 0.28138251, -0.48631809 },  { 0.87378185, 0.00000000, -0.48631809 } },
        { { 0.47006072, -0.87745179, 0.90449465 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.82723552, -0.28138251, -0.48631809 }, { 0.69255557, 0.53278654, -0.48631809 } },
        { { -0.72758493, 0.67933710, 0.90449465 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.69255557, 0.53278654, -0.48631809 },   { -0.48409080, -0.72742753, -0.48631809 } },
        { { 0.85814507, 0.29189633, 0.57764521 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.48409080, -0.72742753, -0.48631809 }, { -0.52805095, 0.73095744, 0.43227701 },   { 0.02716887, -0.90133148, 0.43227701 },  { -0.82723552, 0.28138251, -0.48631809 } },
        { { 1.01893003, 0.87745179, -0.02914159 },   { 0.87378185, 0.00000000, -0.48631809 },   { -0.82723552, 0.28138251, -0.48631809 },  { -0.08813362, -0.53278654, 0.84164777 } },
        { { 0.43649329, -0.67933710, -1.07562261 },  { 0.87378185, 0.00000000, -0.48631809 },   { -0.08813362, -0.53278654, 0.84164777 },  { -0.66035803, 0.72742753, -0.18648447 } },
        { { -0.77894999, -0.57327884, 0.46891227 },  { -0.82723552, -0.28138251, -0.48631809 }, { 0.87378185, 0.00000000, -0.48631809 },   { -0.66035803, 0.72742753, -0.18648447 },  { 0.12091507, -0.73095744, -0.67162546 }, { 0.39092851, 0.90133148, -0.18648447 } },
        { { -0.19447551, -0.78371204, -1.07562261 }, { -0.82723552, -0.28138251, -0.48631809 }, { 0.39092851, 0.90133148, -0.18648447 },   { 0.25501110, -0.47602350, 0.84164777 } },
        { { 0.05066453, 0.03897648, -1.07294192 },   { 0.69255557, 0.53278654, -0.48631809 },   { 0.25501110, -0.47602350, 0.84164777 },   { -0.12430236, 0.99202383, 0.02091973 },   { 0.92698418, -0.37451661, 0.02091973 },  { -0.39471972, 0.36854494, 0.84164777 } },
        { { -0.80737646, 0.01298220, -1.07562261 },  { -0.48409080, -0.72742753, -0.48631809 }, { -0.39471972, 0.36854494, 0.84164777 },   { 0.97143705, 0.14674331, -0.18648447 } },
        { { -0.34202303, -1.25191199, 0.35316556 },  { -0.48409080, -0.72742753, -0.48631809 }, { 0.97143705, 0.14674331, -0.18648447 },   { -0.52805095, 0.73095744, 0.43227701 } },
        { { -1.03443647, 0.78371204, 0.35316556 },   { -0.82723552, 0.28138251, -0.48631809 },  { 0.02716887, -0.90133148, 0.43227701 },   { 0.85943305, 0.47602350, -0.18648447 } },
        { { -0.91287809, -0.03897648, 0.56606081 },  { -0.08813362, -0.53278654, 0.84164777 },  { 0.85943305, 0.47602350, -0.18648447 },   { -0.04217121, -0.99202383, -0.11878679 }, { 0.46908846, 0.37451661, 0.79980831 },   { 0.54345720, -0.36854494, -0.75420746 } },
        { { -1.33250129, -0.01298220, -0.18237616 }, { -0.66035803, 0.72742753, -0.18648447 },  { 0.54345720, -0.36854494, -0.75420746 },  { 0.30948067, -0.14674331, 0.93951483 } },
        { { 0.14225767, 1.25191199, -0.47060432 },   { -0.66035803, 0.72742753, -0.18648447 },  { 0.30948067, -0.14674331, 0.93951483 },   { 0.12091507, -0.73095744, -0.67162546 } },
        { { -0.53783073, 1.13941168, -0.47060432 },  { 0.39092851, 0.90133148, -0.18648447 },   { 0.12091507, -0.73095744, -0.67162546 },  { -0.24573914, -0.23858784, 0.93951483 } },
        { { 1.26569963, 0.41681253, -0.18237616 },   { 0.39092851, 0.90133148, -0.18648447 },   { -0.24573914, -0.23858784, 0.93951483 },  { -0.39582534, -0.52392118, -0.75420746 } },
        { { 1.18032260, -0.44837812, 0.46344893 },   { 0.25501110, -0.47602350, 0.84164777 },   { -0.39582534, -0.52392118, -0.75420746 }, { -0.12430236, 0.99202383, 0.02091973 } },
        { { -0.13073460, 1.25583153, 0.46344893 },   { -0.39471972, 0.36854494, 0.84164777 },   { 0.92698418, -0.37451661, 0.02091973 },   { -0.60790044, -0.24825020, -0.75420746 } },
        { { 0.57324515, 0.76534291, 0.49084687 },    { 0.97143705, 0.14674331, -0.18648447 },   { -0.60790044, -0.24825020, -0.75420746 }, { 0.62064117, -0.69034438, 0.37179184 },   { 0.21215658, 0.41997254, -0.88239031 },  { -0.35544308, -0.93446379, 0.02091973 } },
        { { 0.10741226, 0.60851583, 1.19463818 },    { -0.52805095, 0.73095744, 0.43227701 },   { -0.35544308, -0.93446379, 0.02091973 },  { 0.70142361, 0.23858784, -0.67162546 } },
        { { 0.45617565, -0.41681253, 1.19463818 },   { 0.02716887, -0.90133148, 0.43227701 },   { 0.70142361, 0.23858784, -0.67162546 },   { -0.85150981, 0.52392118, 0.02091973 } },
        { { 0.97896550, 0.44837812, 0.80596086 },    { 0.85943305, 0.47602350, -0.18648447 },   { -0.85150981, 0.52392118, 0.02091973 },   { -0.04217121, -0.99202383, -0.11878679 } },
        { { 0.34137466, -1.25583153, -0.33961712 },  { 0.54345720, -0.36854494, -0.75420746 },  { 0.46908846, 0.37451661, 0.79980831 },    { -0.95464577, 0.24825020, -0.16438764 } },
        { { 0.70767257, -0.76534291, 0.26218349 },   { 0.30948067, -0.14674331, 0.93951483 },   { -0.95464577, 0.24825020, -0.16438764 },  { 0.62669399, 0.69034438, 0.36149589 },    { -0.66784105, -0.41997254, 0.61450094 }, { -0.15457912, 0.93446379, -0.32075336 } },
        { { -1.07205689, -0.61978834, 0.52492449 },  { -0.24573914, -0.23858784, 0.93951483 },  { -0.15457912, 0.93446379, -0.32075336 },  { 0.63707157, -0.58665589, -0.49997468 } },
        { { -0.29349652, 0.45548213, -0.92827057 },  { -0.39582534, -0.52392118, -0.75420746 }, { -0.24573914, -0.23858784, 0.93951483 },  { 0.63707157, -0.58665589, -0.49997468 },  { -0.94143237, -0.30880330, 0.13544599 }, { 0.72982994, -0.41031018, 0.54680326 } },
        { { 0.38243840, 0.97742338, -0.84105511 },   { -0.12430236, 0.99202383, 0.02091973 },   { 0.72982994, -0.41031018, 0.54680326 },   { -0.75071695, -0.57753039, -0.32075336 } },
        { { 1.04280795, 0.11902592, -0.84105511 },   { 0.92698418, -0.37451661, 0.02091973 },   { -0.75071695, -0.57753039, -0.32075336 }, { -0.20945260, 0.81063913, 0.54680326 } },
        { { 0.07866447, 0.19834064, -1.32795413 },   { -0.60790044, -0.24825020, -0.75420746 }, { -0.20945260, 0.81063913, 0.54680326 },   { 0.62064117, -0.69034438, 0.37179184 } },
        { { 0.58808473, -1.18633322, 0.23613373 },   { -0.35544308, -0.93446379, 0.02091973 },  { 0.21215658, 0.41997254, -0.88239031 },   { -0.12704937, 0.58665589, 0.79980831 } },
        { { -0.95383864, -0.45548213, 0.19498284 },  { -0.85150981, 0.52392118, 0.02091973 },   { 0.70142361, 0.23858784, -0.67162546 },   { -0.12704937, 0.58665589, 0.79980831 },   { -0.33948535, 0.30880330, -0.88847635 }, { 0.83271627, 0.41031018, 0.37179184 } },
        { { -0.54891197, -0.97742338, 0.74318805 },  { -0.04217121, -0.99202383, -0.11878679 }, { 0.83271627, 0.41031018, 0.37179184 },    { -0.64535569, 0.57753039, -0.49997468 } },
        { { -0.22776231, -0.11902592, 1.32020697 },  { 0.46908846, 0.37451661, 0.79980831 },    { -0.64535569, 0.57753039, -0.49997468 },  { 0.37592617, -0.81063913, -0.44893620 } },
        { { -1.12208626, -0.19834064, 0.71454371 },  { -0.95464577, 0.24825020, -0.16438764 },  { 0.37592617, -0.81063913, -0.44893620 },  { 0.62669399, 0.69034438, 0.36149589 } },
        { { 0.00160836, -0.46421427, -1.26233586 },  { 0.63707157, -0.58665589, -0.49997468 },  { -0.66784105, -0.41997254, 0.61450094 },  { 0.21283989, 0.97154694, 0.10390247 } },
        { { 0.95649836, -0.85221781, 0.40966447 },   { 0.63707157, -0.58665589, -0.49997468 },  { 0.21283989, 0.97154694, 0.10390247 },    { -0.94143237, -0.30880330, 0.13544599 } },
        { { 0.89649199, -0.96629771, -0.26750726 },  { 0.72982994, -0.41031018, 0.54680326 },   { -0.94143237, -0.30880330, 0.13544599 },  { 0.16385107, 0.87841284, -0.44893620 } },
        { { 0.61529187, 0.31682907, 0.82239022 },    { -0.20945260, 0.81063913, 0.54680326 },   { -0.75071695, -0.57753039, -0.32075336 }, { 0.16385107, 0.87841284, -0.44893620 },   { -0.77468673, -0.08918327, 0.62602462 }, { -0.17066869, 0.02047689, -0.98511568 } },
        { { 1.29278443, 0.05006534, 0.36768353 },    { 0.62064117, -0.69034438, 0.37179184 },   { -0.17066869, 0.02047689, -0.98511568 },  { -0.64255232, 0.45772821, 0.61450094 } },
        { { 1.03619331, 0.74751505, -0.42013565 },   { 0.21215658, 0.41997254, -0.88239031 },   { -0.64255232, 0.45772821, 0.61450094 },   { 0.19429598, -0.97154694, 0.13544599 } },
        { { 0.82311984, 0.85221781, 0.63654366 },    { -0.12704937, 0.58665589, 0.79980831 },   { 0.19429598, -0.97154694, 0.13544599 },   { -0.33948535, 0.30880330, -0.88847635 } },
        { { 0.20223728, 0.96629771, 0.91343205 },    { 0.83271627, 0.41031018, 0.37179184 },    { -0.33948535, 0.30880330, -0.88847635 },  { -0.31258856, -0.87841284, 0.36149589 } },
        { { 1.01781721, -0.31682907, 0.13768763 },   { 0.37592617, -0.81063913, -0.44893620 },  { -0.64535569, 0.57753039, -0.49997468 },  { -0.31258856, -0.87841284, 0.36149589 },  { 0.17026477, 0.08918327, -0.98135429 },  { -0.94377546, -0.02047689, 0.32995237 } },
        { { 0.94997965, -0.05006534, 0.95080041 },   { 0.62669399, 0.69034438, 0.36149589 },    { -0.94377546, -0.02047689, 0.32995237 },  { 0.22445494, -0.45772821, -0.86029348 } },
        { { -0.64530518, 0.67965061, 0.52625726 },   { 0.21283989, 0.97154694, 0.10390247 },    { 0.22445494, -0.45772821, -0.86029348 },  { 0.73531069, 0.21511788, 0.64268381 },    { -0.10288632, 0.55570518, -0.82498858 }, { 0.74248919, -0.66822274, 0.04677794 } },
        { { -0.29564685, 0.45607409, -1.23027584 },  { 0.16385107, 0.87841284, -0.44893620 },   { 0.74248919, -0.66822274, 0.04677794 },   { -0.77468673, -0.08918327, 0.62602462 } },
        { { -0.07924248, 1.01108194, -0.88341566 },  { -0.17066869, 0.02047689, -0.98511568 },  { -0.77468673, -0.08918327, 0.62602462 },  { 0.91916034, -0.21511788, 0.32995237 } },
        { { 0.14601045, -0.67965061, -0.81978437 },  { 0.19429598, -0.97154694, 0.13544599 },   { -0.64255232, 0.45772821, 0.61450094 },   { 0.91916034, -0.21511788, 0.32995237 },   { -0.77089552, -0.55570518, 0.31130667 }, { 0.40195964, 0.66822274, 0.62602462 } },
        { { -1.21877111, -0.45607409, 0.33997455 },  { -0.31258856, -0.87841284, 0.36149589 },  { 0.40195964, 0.66822274, 0.62602462 },    { 0.17026477, 0.08918327, -0.98135429 } },
        { { -0.81044962, -1.01108194, 0.36038038 },  { -0.94377546, -0.02047689, 0.32995237 },  { 0.17026477, 0.08918327, -0.98135429 },   { 0.73531069, 0.21511788, 0.64268381 } },
        { { 0.76078007, 0.53568779, 0.97120625 },    { 0.91916034, -0.21511788, 0.32995237 },   { -0.10288632, 0.55570518, -0.82498858 },  { -0.77089552, -0.55570518, 0.31130667 } },
        { { -1.24721600, 0.50258563, -0.02914159 },  { -0.82723552, -0.28138251, -0.48631809 }, { 0.25501110, -0.47602350, 0.84164777 },   { 0.69255557, 0.53278654, -0.48631809 } },
        { { 1.34262365, -0.07417403, -0.02914159 },  { 0.69255557, 0.53278654, -0.48631809 },   { -0.39471972, 0.36854494, 0.84164777 },   { -0.48409080, -0.72742753, -0.48631809 } },
        { { -0.63200709, -0.50258563, -1.07562261 }, { -0.82723552, 0.28138251, -0.48631809 },  { 0.85943305, 0.47602350, -0.18648447 },   { -0.08813362, -0.53278654, 0.84164777 } },
        { { 0.62747878, 0.07417403, 1.18733226 },    { -0.08813362, -0.53278654, 0.84164777 },  { 0.54345720, -0.36854494, -0.75420746 },  { -0.66035803, 0.72742753, -0.18648447 } },
        { { -0.48202173, 1.24551182, 0.15920002 },   { 0.39092851, 0.90133148, -0.18648447 },   { -0.39582534, -0.52392118, -0.75420746 }, { 0.25501110, -0.47602350, 0.84164777 } },
        { { -0.28588426, -0.56347280, 1.18733226 },  { -0.39471972, 0.36854494, 0.84164777 },   { -0.60790044, -0.24825020, -0.75420746 }, { 0.97143705, 0.14674331, -0.18648447 } },
        { { 0.66449781, 0.34485800, -1.11736516 },   { 0.97143705, 0.14674331, -0.18648447 },   { -0.35544308, -0.93446379, 0.02091973 },  { -0.52805095, 0.73095744, 0.43227701 } },
        { { -1.22798214, 0.49287725, -0.24108333 },  { -0.52805095, 0.73095744, 0.43227701 },   { 0.70142361, 0.23858784, -0.67162546 },   { 0.02716887, -0.90133148, 0.43227701 } },
        { { -0.09530980, -1.24551182, -0.49860369 }, { 0.02716887, -0.90133148, 0.43227701 },   { -0.85150981, 0.52392118, 0.02091973 },   { 0.85943305, 0.47602350, -0.18648447 } },
        { { 0.89843868, 0.56347280, -0.82722163 },   { 0.54345720, -0.36854494, -0.75420746 },  { -0.95464577, 0.24825020, -0.16438764 },  { 0.30948067, -0.14674331, 0.93951483 } },
        { { -0.65317609, -0.34485800, 1.12402102 },  { 0.30948067, -0.14674331, 0.93951483 },   { -0.15457912, 0.93446379, -0.32075336 },  { 0.12091507, -0.73095744, -0.67162546 } },
        { { 1.09608968, -0.60851583, -0.48711927 },  { 0.12091507, -0.73095744, -0.67162546 },  { -0.15457912, 0.93446379, -0.32075336 },  { -0.24573914, -0.23858784, 0.93951483 } },
        { { -1.12772929, -0.72562879, -0.10333831 }, { -0.39582534, -0.52392118, -0.75420746 }, { 0.72982994, -0.41031018, 0.54680326 },   { -0.12430236, 0.99202383, 0.02091973 } },
        { { -0.30567045, 0.85249644, 0.99438659 },   { -0.12430236, 0.99202383, 0.02091973 },   { -0.75071695, -0.57753039, -0.32075336 }, { 0.92698418, -0.37451661, 0.02091973 } },
        { { 0.54434896, -1.03022968, 0.67178889 },   { 0.92698418, -0.37451661, 0.02091973 },   { -0.20945260, 0.81063913, 0.54680326 },   { -0.60790044, -0.24825020, -0.75420746 } },
        { { -1.11955787, -0.55326329, -0.49947893 }, { -0.35544308, -0.93446379, 0.02091973 },  { -0.12704937, 0.58665589, 0.79980831 },   { 0.70142361, 0.23858784, -0.67162546 } },
        { { -0.63873029, 0.72562879, -0.93513409 },  { -0.85150981, 0.52392118, 0.02091973 },   { 0.83271627, 0.41031018, 0.37179184 },    { -0.04217121, -0.99202383, -0.11878679 } },
        { { 0.72022388, -0.85249644, -0.75067748 },  { -0.04217121, -0.99202383, -0.11878679 }, { -0.64535569, 0.57753039, -0.49997468 },  { 0.46908846, 0.37451661, 0.79980831 } },
        { { 0.85172368, 1.03022968, 0.14893915 },    { 0.46908846, 0.37451661, 0.79980831 },    { 0.37592617, -0.81063913, -0.44893620 },  { -0.95464577, 0.24825020, -0.16438764 } },
        { { -0.02093632, -0.16810312, 1.33427595 },  { -0.66784105, -0.41997254, 0.61450094 },  { 0.63707157, -0.58665589, -0.49997468 },  { -0.15457912, 0.93446379, -0.32075336 } },
        { { 0.23085593, -0.02838489, 1.32472228 },   { 0.72982994, -0.41031018, 0.54680326 },   { 0.16385107, 0.87841284, -0.44893620 },   { -0.75071695, -0.57753039, -0.32075336 } },
        { { -1.04891646, 0.31931714, 0.77897376 },   { -0.20945260, 0.81063913, 0.54680326 },   { -0.17066869, 0.02047689, -0.98511568 },  { 0.62064117, -0.69034438, 0.37179184 } },
        { { -0.04335451, -1.34425665, 0.00915085 },  { 0.62064117, -0.69034438, 0.37179184 },   { -0.64255232, 0.45772821, 0.61450094 },   { 0.21215658, 0.41997254, -0.88239031 } },
        { { -0.76301803, 0.29753093, -1.06689649 },  { 0.21215658, 0.41997254, -0.88239031 },   { 0.19429598, -0.97154694, 0.13544599 },   { -0.12704937, 0.58665589, 0.79980831 } },
        { { 1.26978770, 0.02838489, -0.44251869 },   { 0.83271627, 0.41031018, 0.37179184 },    { -0.31258856, -0.87841284, 0.36149589 },  { -0.64535569, 0.57753039, -0.49997468 } },
        { { 0.17054608, -0.31931714, -1.29535319 },  { 0.37592617, -0.81063913, -0.44893620 },  { -0.94377546, -0.02047689, 0.32995237 },  { 0.62669399, 0.69034438, 0.36149589 } },
        { { -0.01308824, 1.34425665, -0.04233261 },  { 0.62669399, 0.69034438, 0.36149589 },    { 0.22445494, -0.45772821, -0.86029348 },  { -0.66784105, -0.41997254, 0.61450094 } },
        { { 0.13681265, -0.74751505, 1.10972647 },   { -0.66784105, -0.41997254, 0.61450094 },  { 0.22445494, -0.45772821, -0.86029348 },  { 0.21283989, 0.97154694, 0.10390247 } },
        { { 0.16433751, 0.99067010, -0.89473752 },   { 0.21283989, 0.97154694, 0.10390247 },    { 0.74248919, -0.66822274, 0.04677794 },   { -0.94143237, -0.30880330, 0.13544599 } },
        { { -0.81895370, 0.03537704, 1.06632668 },   { -0.94143237, -0.30880330, 0.13544599 },  { 0.74248919, -0.66822274, 0.04677794 },   { 0.16385107, 0.87841284, -0.44893620 } },
        { { -0.54041874, -0.89775162, -0.84319565 }, { -0.17066869, 0.02047689, -0.98511568 },  { 0.91916034, -0.21511788, 0.32995237 },   { -0.64255232, 0.45772821, 0.61450094 } },
        { { -0.70188510, -0.99067010, 0.57872217 },  { 0.19429598, -0.97154694, 0.13544599 },   { 0.40195964, 0.66822274, 0.62602462 },    { -0.33948535, 0.30880330, -0.88847635 } },
        { { 0.53346490, -0.03537704, -1.23416083 },  { -0.33948535, 0.30880330, -0.88847635 },  { 0.40195964, 0.66822274, 0.62602462 },    { -0.31258856, -0.87841284, 0.36149589 } },
        { { -0.99958446, 0.89775162, -0.06214678 },  { -0.94377546, -0.02047689, 0.32995237 },  { 0.73531069, 0.21511788, 0.64268381 },    { 0.22445494, -0.45772821, -0.86029348 } },
        { { 0.36858414, 1.25968254, -0.29382806 },   { -0.10288632, 0.55570518, -0.82498858 },  { -0.77468673, -0.08918327, 0.62602462 },  { 0.74248919, -0.66822274, 0.04677794 } },
        { { -0.91983491, -0.96663506, 0.16884811 },  { -0.77468673, -0.08918327, 0.62602462 },  { -0.10288632, 0.55570518, -0.82498858 },  { 0.91916034, -0.21511788, 0.32995237 } },
        { { -0.07749249, -1.25968254, 0.46495603 },  { -0.77089552, -0.55570518, 0.31130667 },  { 0.17026477, 0.08918327, -0.98135429 },   { 0.40195964, 0.66822274, 0.62602462 } },
        { { -0.29979594, 0.96663506, -0.88584894 },  { 0.17026477, 0.08918327, -0.98135429 },   { -0.77089552, -0.55570518, 0.31130667 },  { 0.73531069, 0.21511788, 0.64268381 } },
        { { 1.21860350, -0.53568779, 0.19244064 },   { 0.73531069, 0.21511788, 0.64268381 },    { -0.77089552, -0.55570518, 0.31130667 },  { -0.10288632, 0.55570518, -0.82498858 } }
    },
    ["大斜方立方体"] = {
        { { 0.73718559, 0.92387953, -0.20207606 },   { 0.99687394, 0.00000000, 0.07900857 },   { 0.14598881, -0.51937669, -0.84198285 }, { -0.85088513, -0.51937669, 0.07900857 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.24866426, 0.69528975, 1.42017870 },    { 0.04275913, 0.88663147, 0.46049571 },   { -0.88112040, -0.10756643, 0.46049571 }, { 0.07299440, -0.99419790, 0.07900857 },   { 0.99687394, 0.00000000, 0.07900857 } },
        { { 0.77293193, -0.13669326, -0.16338451 },  { 0.14598881, -0.51937669, -0.84198285 }, { -0.80812600, 0.36725478, -0.46049571 }, { -0.45567784, -0.88663147, -0.07900857 }, { 0.00000000, 0.00000000, -1.00000000 },  { -0.99687394, 0.00000000, -0.07900857 },  { -0.04275913, -0.88663147, -0.46049571 }, { -0.39520729, 0.36725478, -0.84198285 }, { -0.85088513, -0.51937669, 0.07900857 } },
        { { -0.54537110, 0.54571505, -0.21810263 },  { -0.88112040, -0.10756643, 0.46049571 }, { 0.39520729, -0.36725478, 0.84198285 },  { -0.45567784, -0.88663147, -0.07900857 }, { -0.52867224, 0.10756643, 0.84198285 },  { 0.42544256, -0.77906503, 0.46049571 },   { -0.85088513, -0.51937669, 0.07900857 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.07299440, -0.99419790, 0.07900857 } },
        { { 0.86442154, 0.54571505, -1.52058120 },   { 0.52867224, -0.10756643, -0.84198285 }, { -0.42544256, 0.77906503, -0.46049571 }, { 0.85088513, 0.51937669, -0.07900857 },   { 0.00000000, 0.00000000, -1.00000000 },  { -0.07299440, 0.99419790, -0.07900857 },  { 0.88112040, 0.10756643, -0.46049571 },   { -0.39520729, 0.36725478, -0.84198285 }, { 0.45567784, 0.88663147, 0.07900857 } },
        { { 1.69987801, -0.65328148, -0.20207606 },  { 0.99687394, 0.00000000, 0.07900857 },   { 0.07299440, -0.99419790, 0.07900857 },  { 0.52867224, -0.10756643, -0.84198285 },  { 0.80812600, -0.36725478, 0.46049571 },  { -0.04275913, -0.88663147, -0.46049571 }, { 0.88112040, 0.10756643, -0.46049571 },   { 0.42544256, -0.77906503, 0.46049571 },  { 0.14598881, -0.51937669, -0.84198285 } },
        { { 0.36993082, -0.38268343, -0.59958977 },  { 0.99687394, 0.00000000, 0.07900857 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.45567784, 0.88663147, 0.07900857 },    { 0.80812600, -0.36725478, 0.46049571 },  { -0.14598881, 0.51937669, 0.84198285 },   { 0.85088513, 0.51937669, -0.07900857 },   { 0.39520729, -0.36725478, 0.84198285 },  { 0.04275913, 0.88663147, 0.46049571 } },
        { { -0.86742028, -0.80285618, -0.20207606 }, { 0.07299440, -0.99419790, 0.07900857 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.45567784, 0.88663147, 0.07900857 },    { 0.52867224, -0.10756643, -0.84198285 } },
        { { -0.27883172, 0.88663147, 0.75760692 },   { 0.45567784, 0.88663147, 0.07900857 },   { -0.39520729, 0.36725478, -0.84198285 }, { -0.04275913, -0.88663147, -0.46049571 }, { 0.80812600, -0.36725478, 0.46049571 } },
        { { 0.15205410, 0.84010425, 0.84198285 },    { -0.52867224, 0.10756643, 0.84198285 },  { 0.42544256, -0.77906503, 0.46049571 },  { 0.14598881, -0.51937669, -0.84198285 },  { -0.80812600, 0.36725478, -0.46049571 } },
        { { 0.79710191, 1.25191450, 0.59958977 },    { 0.85088513, 0.51937669, -0.07900857 },  { -0.42544256, 0.77906503, -0.46049571 }, { -0.88112040, -0.10756643, 0.46049571 },  { 0.39520729, -0.36725478, 0.84198285 } },
        { { -0.10512192, -0.28602670, -0.74158035 }, { -0.80812600, 0.36725478, -0.46049571 }, { 0.04275913, 0.88663147, 0.46049571 },   { -0.88112040, -0.10756643, 0.46049571 },  { -0.42544256, 0.77906503, -0.46049571 }, { -0.14598881, 0.51937669, 0.84198285 },   { -0.99687394, 0.00000000, -0.07900857 },  { -0.07299440, 0.99419790, -0.07900857 }, { -0.52867224, 0.10756643, 0.84198285 } },
        { { -1.20277906, 0.19134172, -1.03869156 },  { -0.99687394, 0.00000000, -0.07900857 }, { -0.07299440, 0.99419790, -0.07900857 }, { 0.88112040, 0.10756643, -0.46049571 },   { -0.04275913, -0.88663147, -0.46049571 } },
        { { -1.10616890, 0.04652721, -0.46049571 },  { -0.42544256, 0.77906503, -0.46049571 }, { 0.52867224, -0.10756643, -0.84198285 }, { 0.80812600, -0.36725478, 0.46049571 },   { -0.14598881, 0.51937669, 0.84198285 } },
        { { -0.07361644, 0.36725478, -1.13909406 },  { -0.80812600, 0.36725478, -0.46049571 }, { 0.04275913, 0.88663147, 0.46049571 },   { 0.39520729, -0.36725478, 0.84198285 },   { -0.45567784, -0.88663147, -0.07900857 } },
        { { -0.34142408, -0.36528304, -1.52058120 }, { -0.39520729, 0.36725478, -0.84198285 }, { 0.88112040, 0.10756643, -0.46049571 },  { 0.42544256, -0.77906503, 0.46049571 },   { -0.85088513, -0.51937669, 0.07900857 } },
        { { -1.01340909, 1.18553962, -0.36009321 },  { -0.07299440, 0.99419790, -0.07900857 }, { 0.00000000, 0.00000000, -1.00000000 },  { -0.45567784, -0.88663147, -0.07900857 }, { -0.52867224, 0.10756643, 0.84198285 } },
        { { 0.11369954, -0.40450285, 1.12306749 },   { -0.14598881, 0.51937669, 0.84198285 },  { -0.99687394, 0.00000000, -0.07900857 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.85088513, 0.51937669, -0.07900857 } }
    },
    ["截半立方体"] = {
        { { 1.33742992, 0.33333333, 1.31649658 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.28867513, 0.81649658, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.52015931, -1.14982991, 0.00000000 },   { 0.57735027, -0.81649658, 0.00000000 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.86602540, 0.00000000, 0.50000000 } },
        { { 1.68252198, 0.57735027, 0.50000000 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.86602540, 0.00000000, -0.50000000 },   { 0.28867513, 0.81649658, -0.50000000 },   { 0.28867513, 0.81649658, 0.50000000 } },
        { { -1.52015931, 1.14982991, 0.00000000 },   { -0.57735027, 0.81649658, 0.00000000 },   { -0.86602540, 0.00000000, -0.50000000 },  { -0.86602540, 0.00000000, 0.50000000 } },
        { { -1.68252198, -0.57735027, 0.50000000 },  { -0.86602540, 0.00000000, 0.50000000 },   { -0.86602540, 0.00000000, -0.50000000 },  { -0.28867513, -0.81649658, -0.50000000 }, { -0.28867513, -0.81649658, 0.50000000 } },
        { { 1.27427369, -0.57735027, 1.20710678 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.28867513, -0.81649658, 0.50000000 },  { 0.57735027, -0.81649658, 0.00000000 } },
        { { 0.28867513, 1.81649658, 0.50000000 },    { 0.28867513, 0.81649658, 0.50000000 },    { 0.28867513, 0.81649658, -0.50000000 },   { -0.57735027, 0.81649658, 0.00000000 } },
        { { -0.76007966, -1.14982991, -1.31649658 }, { -0.28867513, -0.81649658, -0.50000000 }, { -0.86602540, 0.00000000, -0.50000000 },  { 0.00000000, -0.00000000, -1.00000000 } },
        { { -0.11957316, 1.39384685, 1.20710678 },   { 0.28867513, 0.81649658, 0.50000000 },    { -0.57735027, 0.81649658, 0.00000000 },   { -0.86602540, 0.00000000, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.28867513, -1.81649658, -0.50000000 }, { -0.28867513, -0.81649658, -0.50000000 }, { 0.57735027, -0.81649658, 0.00000000 },   { -0.28867513, -0.81649658, 0.50000000 } },
        { { 0.98559856, -1.39384685, -0.70710678 },  { 0.57735027, -0.81649658, 0.00000000 },   { -0.28867513, -0.81649658, -0.50000000 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.86602540, 0.00000000, -0.50000000 } },
        { { -0.11957316, 1.39384685, -1.20710678 },  { 0.28867513, 0.81649658, -0.50000000 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.86602540, 0.00000000, -0.50000000 },  { -0.57735027, 0.81649658, 0.00000000 } },
        { { 1.33742992, 0.33333333, -1.31649658 },   { 0.86602540, 0.00000000, -0.50000000 },   { 0.00000000, -0.00000000, -1.00000000 },  { 0.28867513, 0.81649658, -0.50000000 } },
        { { -1.33742992, -0.33333333, 1.31649658 },  { -0.86602540, 0.00000000, 0.50000000 },   { -0.28867513, -0.81649658, 0.50000000 },  { 0.00000000, 0.00000000, 1.00000000 } }
    },
    ["小星形截角十二面体"] = {
        { { 1.44853519, 0.52573111, 1.00182639 },    { 0.94986029, 0.00000000, 0.31267464 },    { 0.31267464, 0.94853602, 0.05013971 },   { -0.24338326, 0.36230852, 0.89972058 },   { 0.73746507, -0.22391898, 0.63718565 },   { 0.68732536, 0.72461704, -0.05013971 },   { -0.26253493, 0.72461704, 0.63718565 },   { 0.37465073, -0.22391898, 0.89972058 },   { 0.93070863, 0.36230852, 0.05013971 },   { -0.05013971, 0.94853602, 0.31267464 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.41932144, 0.37008859, -1.10763920 },   { 0.59233933, -0.10013961, -0.79944116 },  { 0.17611378, 0.91028609, -0.37465073 },  { 0.79087628, 0.38594828, 0.47493015 },    { 0.82715771, -0.30041884, -0.47493015 },  { 0.18997206, 0.64811718, -0.73746507 },   { 0.54749301, 0.74825680, 0.37465073 },    { 0.96371857, -0.26216891, -0.05013971 },  { 0.34895607, 0.26216891, -0.89972058 },  { 0.31267464, 0.94853602, 0.05013971 },    { 0.94986029, 0.00000000, 0.31267464 } },
        { { 0.91059945, 0.74273113, -0.87445440 },   { 0.93070863, 0.36230852, 0.05013971 },    { 0.62332738, -0.68636711, -0.37465073 }, { -0.54749301, -0.74825680, -0.37465073 }, { -0.96371857, 0.26216891, 0.05013971 },   { -0.05013971, 0.94853602, 0.31267464 } },
        { { -1.28287976, 1.29070870, -0.25805833 },  { -0.41093216, 0.91028609, 0.05013971 },   { -0.37465073, 0.22391898, -0.89972058 }, { -0.93070863, -0.36230852, -0.05013971 }, { -0.62332738, 0.68636711, 0.37465073 },   { -0.25724154, 0.62447743, -0.73746507 },  { -0.79087628, -0.38594828, -0.47493015 }, { -0.82715771, 0.30041884, 0.47493015 },   { -0.27109981, 0.88664634, -0.37465073 }, { -0.57848106, -0.16202930, -0.79944116 }, { -0.94456690, -0.10013961, 0.31267464 } },
        { { 1.00250680, -0.99595931, 0.38543032 },   { 0.94986029, 0.00000000, 0.31267464 },    { 0.00000000, 0.00000000, 1.00000000 },   { -0.94456690, -0.10013961, 0.31267464 },  { -0.57848106, -0.16202930, -0.79944116 }, { 0.59233933, -0.10013961, -0.79944116 } },
        { { -1.49588831, 0.37008859, 1.00182639 },   { -0.94456690, -0.10013961, 0.31267464 },  { 0.00000000, 0.00000000, 1.00000000 },   { -0.05013971, 0.94853602, 0.31267464 },   { -0.96371857, 0.26216891, 0.05013971 },   { -0.34895607, -0.26216891, 0.89972058 },  { 0.18467867, 0.74825680, 0.63718565 },    { -0.75988823, 0.64811718, -0.05013971 },  { -0.70974852, -0.30041884, 0.63718565 }, { 0.20383033, 0.38594828, 0.89972058 },    { -0.41093216, 0.91028609, 0.05013971 } },
        { { 1.51503997, -0.73239711, -0.73929147 },  { 0.96371857, -0.26216891, -0.05013971 },  { 0.05013971, -0.94853602, -0.31267464 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.94456690, 0.10013961, -0.31267464 },   { 0.41093216, -0.91028609, -0.05013971 },  { -0.20383033, -0.38594828, -0.89972058 }, { 0.70974852, 0.30041884, -0.63718565 },   { 0.75988823, -0.64811718, 0.05013971 },  { -0.18467867, -0.74825680, -0.63718565 }, { 0.34895607, 0.26216891, -0.89972058 } },
        { { -0.53065533, -1.06678972, 1.39952425 },  { -0.55076451, -0.68636711, 0.47493015 },  { 0.62005588, -0.62447743, 0.47493015 },  { 0.20383033, 0.38594828, 0.89972058 },    { -0.70974852, -0.30041884, 0.63718565 },  { 0.27109981, -0.88664634, 0.37465073 },   { 0.57848106, 0.16202930, 0.79944116 },    { -0.59233933, 0.10013961, 0.79944116 },   { -0.17611378, -0.91028609, 0.37465073 }, { 0.73746507, -0.22391898, 0.63718565 },   { -0.24338326, 0.36230852, 0.89972058 } },
        { { -1.28878648, 0.69414718, 0.05196610 },   { -0.73746507, 0.22391898, -0.63718565 },  { -0.68732536, -0.72461704, 0.05013971 }, { 0.25724154, -0.62447743, 0.73746507 },   { 0.79087628, 0.38594828, 0.47493015 },    { 0.17611378, 0.91028609, -0.37465073 } },
        { { 0.67597389, -1.68232643, -0.30189504 },  { 0.62332738, -0.68636711, -0.37465073 },  { 0.25724154, -0.62447743, 0.73746507 },  { -0.68732536, -0.72461704, 0.05013971 },  { 0.26253493, -0.72461704, -0.63718565 },  { 0.62005588, -0.62447743, 0.47493015 },   { -0.55076451, -0.68636711, 0.47493015 },  { -0.18467867, -0.74825680, -0.63718565 }, { 0.75988823, -0.64811718, 0.05013971 },  { -0.18997206, -0.64811718, 0.73746507 },  { -0.54749301, -0.74825680, -0.37465073 } },
        { { 0.55927296, -1.32895863, 0.25805833 },   { -0.31267464, -0.94853602, -0.05013971 }, { 0.24338326, -0.36230852, -0.89972058 }, { 0.55076451, 0.68636711, -0.47493015 },   { 0.18467867, 0.74825680, 0.63718565 },    { -0.34895607, -0.26216891, 0.89972058 } },
        { { -1.08951704, 0.25438884, 0.94538369 },   { -0.26253493, 0.72461704, 0.63718565 },   { -0.62005588, 0.62447743, -0.47493015 }, { -0.20383033, -0.38594828, -0.89972058 }, { 0.41093216, -0.91028609, -0.05013971 },  { 0.37465073, -0.22391898, 0.89972058 } },
        { { -0.32848282, 0.82614995, 1.16408190 },   { -0.82715771, 0.30041884, 0.47493015 },   { -0.18997206, -0.64811718, 0.73746507 }, { 0.75988823, -0.64811718, 0.05013971 },   { 0.70974852, 0.30041884, -0.63718565 },   { -0.27109981, 0.88664634, -0.37465073 } },
        { { -0.23613997, -1.25034815, -1.32633741 }, { 0.26253493, -0.72461704, -0.63718565 },  { -0.68732536, -0.72461704, 0.05013971 }, { -0.73746507, 0.22391898, -0.63718565 },  { 0.24338326, -0.36230852, -0.89972058 },  { -0.31267464, -0.94853602, -0.05013971 }, { -0.94986029, -0.00000000, -0.31267464 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.05013971, -0.94853602, -0.31267464 }, { -0.93070863, -0.36230852, -0.05013971 }, { -0.37465073, 0.22391898, -0.89972058 } },
        { { -1.11533086, 0.74273113, 0.59152255 },   { -0.24338326, 0.36230852, 0.89972058 },   { 0.31267464, 0.94853602, 0.05013971 },   { 0.34895607, 0.26216891, -0.89972058 },   { -0.18467867, -0.74825680, -0.63718565 }, { -0.55076451, -0.68636711, 0.47493015 } },
        { { 0.15600461, 1.29070870, -1.29924483 },   { 0.17611378, 0.91028609, -0.37465073 },   { 0.59233933, -0.10013961, -0.79944116 }, { -0.57848106, -0.16202930, -0.79944116 }, { -0.27109981, 0.88664634, -0.37465073 },  { 0.70974852, 0.30041884, -0.63718565 },   { -0.20383033, -0.38594828, -0.89972058 }, { -0.62005588, 0.62447743, -0.47493015 },  { 0.55076451, 0.68636711, -0.47493015 },  { 0.24338326, -0.36230852, -0.89972058 },  { -0.73746507, 0.22391898, -0.63718565 } },
        { { -1.17593818, -0.73239711, 1.20791862 },  { -0.34895607, -0.26216891, 0.89972058 },  { -0.96371857, 0.26216891, 0.05013971 },  { -0.54749301, -0.74825680, -0.37465073 }, { -0.18997206, -0.64811718, 0.73746507 },  { -0.82715771, 0.30041884, 0.47493015 },   { -0.79087628, -0.38594828, -0.47493015 }, { -0.17611378, -0.91028609, 0.37465073 },  { -0.59233933, 0.10013961, 0.79944116 },  { -0.94986029, -0.00000000, -0.31267464 }, { -0.31267464, -0.94853602, -0.05013971 } },
        { { 1.49527498, -1.06678972, -0.06645269 },  { 0.62332738, -0.68636711, -0.37465073 },  { 0.93070863, 0.36230852, 0.05013971 },   { 0.37465073, -0.22391898, 0.89972058 },   { 0.41093216, -0.91028609, -0.05013971 },  { 0.94456690, 0.10013961, -0.31267464 },   { 0.57848106, 0.16202930, 0.79944116 },    { 0.27109981, -0.88664634, 0.37465073 },   { 0.82715771, -0.30041884, -0.47493015 }, { 0.79087628, 0.38594828, 0.47493015 },    { 0.25724154, -0.62447743, 0.73746507 } },
        { { 0.45233138, 0.69414718, -1.20791862 },   { -0.37465073, 0.22391898, -0.89972058 },  { -0.41093216, 0.91028609, 0.05013971 },  { 0.20383033, 0.38594828, 0.89972058 },    { 0.62005588, -0.62447743, 0.47493015 },   { 0.26253493, -0.72461704, -0.63718565 } },
        { { 0.13732555, 1.64407650, -0.81022076 },   { 0.18997206, 0.64811718, -0.73746507 },   { -0.75988823, 0.64811718, -0.05013971 }, { 0.18467867, 0.74825680, 0.63718565 },    { 0.55076451, 0.68636711, -0.47493015 },   { -0.62005588, 0.62447743, -0.47493015 },  { -0.26253493, 0.72461704, 0.63718565 },   { 0.68732536, 0.72461704, -0.05013971 },   { -0.25724154, 0.62447743, -0.73746507 }, { -0.62332738, 0.68636711, 0.37465073 },   { 0.54749301, 0.74825680, 0.37465073 } },
        { { -0.22757508, -1.41237745, -0.31450103 }, { 0.27109981, -0.88664634, 0.37465073 },   { -0.70974852, -0.30041884, 0.63718565 }, { -0.75988823, 0.64811718, -0.05013971 },  { 0.18997206, 0.64811718, -0.73746507 },   { 0.82715771, -0.30041884, -0.47493015 } },
        { { -0.64498584, 1.09609893, 0.72668548 },   { -0.59233933, 0.10013961, 0.79944116 },   { 0.57848106, 0.16202930, 0.79944116 },   { 0.94456690, 0.10013961, -0.31267464 },   { 0.00000000, -0.00000000, -1.00000000 },  { -0.94986029, -0.00000000, -0.31267464 } },
        { { 0.29407987, 0.15424923, -1.42661683 },   { -0.25724154, 0.62447743, -0.73746507 },  { 0.68732536, 0.72461704, -0.05013971 },  { 0.73746507, -0.22391898, 0.63718565 },   { -0.17611378, -0.91028609, 0.37465073 },  { -0.79087628, -0.38594828, -0.47493015 } },
        { { 0.56760219, 0.36783419, 1.29924483 },    { 0.54749301, 0.74825680, 0.37465073 },    { -0.62332738, 0.68636711, 0.37465073 },  { -0.93070863, -0.36230852, -0.05013971 }, { 0.05013971, -0.94853602, -0.31267464 },  { 0.96371857, -0.26216891, -0.05013971 } }
    },
    ["截角十二面体"] = {
        { { 0.47518826, 0.52573111, 1.78180055 },    { 0.33195449, 0.00000000, 0.94329540 },    { 0.58298862, 0.16838141, 0.79484085 },    { 0.65721590, 0.44082824, 0.61134092 },    { 0.52628403, 0.71327508, 0.46288636 },    { 0.24020452, 0.88165649, 0.40618176 },   { -0.09174996, 0.88165649, 0.46288636 },   { -0.34278410, 0.71327508, 0.61134092 },   { -0.41701138, 0.44082824, 0.79484085 },   { -0.28607950, 0.16838141, 0.94329540 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.80747096, -0.67064594, 1.60475386 },   { 0.16113409, -0.29022334, 0.94329540 },   { 0.13577503, -0.59143315, 0.79484085 },   { 0.26556359, -0.78857754, 0.55463632 },   { 0.50092496, -0.80635403, 0.31443180 },   { 0.75195910, -0.63797263, 0.16597724 },  { 0.92277949, -0.34774929, 0.16597724 },   { 0.94813855, -0.04653948, 0.31443180 },   { 0.81834999, 0.15060491, 0.55463632 },    { 0.58298862, 0.16838141, 0.79484085 },    { 0.33195449, 0.00000000, 0.94329540 } },
        { { -0.85569052, 0.69902713, 1.65559281 },   { -0.41701138, 0.44082824, 0.79484085 },   { -0.58783177, 0.15060491, 0.79484085 },   { -0.28607950, 0.16838141, 0.94329540 } },
        { { -0.22897840, -0.67064594, 1.78180055 },  { 0.16113409, -0.29022334, 0.94329540 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.28607950, 0.16838141, 0.94329540 },   { -0.58783177, 0.15060491, 0.79484085 },   { -0.78999769, -0.04653948, 0.61134092 }, { -0.81535676, -0.34774929, 0.46288636 },  { -0.65422267, -0.63797263, 0.40618176 },  { -0.36814317, -0.80635403, 0.46288636 },  { -0.06639090, -0.78857754, 0.61134092 },  { 0.13577503, -0.59143315, 0.79484085 } },
        { { 1.82623255, 0.42368873, 0.40295515 },    { 0.94813855, -0.04653948, 0.31443180 },   { 0.99700677, -0.07530245, -0.01752268 },  { 0.94628864, 0.07530245, -0.31443180 },   { 0.81535676, 0.34774929, -0.46288636 },   { 0.65422267, 0.63797263, -0.40618176 },  { 0.52443411, 0.83511701, -0.16597724 },   { 0.47556589, 0.86387999, 0.16597724 },    { 0.52628403, 0.71327508, 0.46288636 },    { 0.65721590, 0.44082824, 0.61134092 },    { 0.81834999, 0.15060491, 0.55463632 } },
        { { -1.81338365, -0.23487814, 0.78632357 },  { -0.94628864, -0.07530245, 0.31443180 },  { -0.81535676, -0.34774929, 0.46288636 },  { -0.78999769, -0.04653948, 0.61134092 } },
        { { -0.37313185, 1.71720565, 0.93477813 },   { -0.09174996, 0.88165649, 0.46288636 },   { -0.39350223, 0.86387999, 0.31443180 },   { -0.34278410, 0.71327508, 0.61134092 } },
        { { -0.35302157, -1.80231335, 0.55140970 },  { -0.36814317, -0.80635403, 0.46288636 },  { -0.52443411, -0.83511701, 0.16597724 },  { -0.47556589, -0.86387999, -0.16597724 }, { -0.24020452, -0.88165649, -0.40618176 }, { 0.09174996, -0.88165649, -0.46288636 }, { 0.39350223, -0.86387999, -0.31443180 },  { 0.54979317, -0.83511701, -0.01752268 },  { 0.50092496, -0.80635403, 0.31443180 },   { 0.26556359, -0.78857754, 0.55463632 },   { -0.06639090, -0.78857754, 0.61134092 } },
        { { -1.58891400, 0.42368873, 0.98633182 },   { -0.78999769, -0.04653948, 0.61134092 },  { -0.58783177, 0.15060491, 0.79484085 },   { -0.41701138, 0.44082824, 0.79484085 },   { -0.34278410, 0.71327508, 0.61134092 },   { -0.39350223, 0.86387999, 0.31443180 },  { -0.54979317, 0.83511701, 0.01752268 },   { -0.75195910, 0.63797263, -0.16597724 },  { -0.92277949, 0.34774929, -0.16597724 },  { -0.99700677, 0.07530245, 0.01752268 },   { -0.94628864, -0.07530245, 0.31443180 } },
        { { 1.55087540, -1.10820083, -0.20901366 },  { 0.75195910, -0.63797263, 0.16597724 },   { 0.54979317, -0.83511701, -0.01752268 },  { 0.39350223, -0.86387999, -0.31443180 },  { 0.34278410, -0.71327508, -0.61134092 },  { 0.41701138, -0.44082824, -0.79484085 }, { 0.58783177, -0.15060491, -0.79484085 },  { 0.78999769, 0.04653948, -0.61134092 },   { 0.94628864, 0.07530245, -0.31443180 },   { 0.99700677, -0.07530245, -0.01752268 },  { 0.92277949, -0.34774929, 0.16597724 } },
        { { 0.50931251, 1.83107633, -0.25450059 },   { 0.52443411, 0.83511701, -0.16597724 },   { 0.36814317, 0.80635403, -0.46288636 },   { 0.06639090, 0.78857754, -0.61134092 },   { -0.26556359, 0.78857754, -0.55463632 },  { -0.50092496, 0.80635403, -0.31443180 }, { -0.54979317, 0.83511701, 0.01752268 },   { -0.39350223, 0.86387999, 0.31443180 },   { -0.09174996, 0.88165649, 0.46288636 },   { 0.24020452, 0.88165649, 0.40618176 },    { 0.47556589, 0.86387999, 0.16597724 } },
        { { -1.05006503, -1.60971368, 0.51770460 },  { -0.52443411, -0.83511701, 0.16597724 },  { -0.36814317, -0.80635403, 0.46288636 },  { -0.65422267, -0.63797263, 0.40618176 } },
        { { -1.89735282, 0.50732498, -0.32327450 },  { -0.92277949, 0.34774929, -0.16597724 },  { -0.94813855, 0.04653948, -0.31443180 },  { -0.99700677, 0.07530245, 0.01752268 } },
        { { -1.11350767, 1.58095070, -0.47172906 },  { -0.50092496, 0.80635403, -0.31443180 },  { -0.75195910, 0.63797263, -0.16597724 },  { -0.54979317, 0.83511701, 0.01752268 } },
        { { -1.53231666, -1.10820083, 0.31765842 },  { -0.65422267, -0.63797263, 0.40618176 },  { -0.81535676, -0.34774929, 0.46288636 },  { -0.94628864, -0.07530245, 0.31443180 },  { -0.99700677, 0.07530245, 0.01752268 },   { -0.94813855, 0.04653948, -0.31443180 }, { -0.81834999, -0.15060491, -0.55463632 }, { -0.65721590, -0.44082824, -0.61134092 }, { -0.52628403, -0.71327508, -0.46288636 }, { -0.47556589, -0.86387999, -0.16597724 }, { -0.52443411, -0.83511701, 0.16597724 } },
        { { 0.97794427, 0.22981770, -1.63334599 },   { 0.58783177, -0.15060491, -0.79484085 },  { 0.28607950, -0.16838141, -0.94329540 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.16113409, 0.29022334, -0.94329540 },  { -0.13577503, 0.59143315, -0.79484085 }, { 0.06639090, 0.78857754, -0.61134092 },   { 0.36814317, 0.80635403, -0.46288636 },   { 0.65422267, 0.63797263, -0.40618176 },   { 0.81535676, 0.34774929, -0.46288636 },   { 0.78999769, 0.04653948, -0.61134092 } },
        { { -1.28252311, -0.42658030, -1.46116271 }, { -0.58298862, -0.16838141, -0.79484085 }, { -0.65721590, -0.44082824, -0.61134092 }, { -0.81834999, -0.15060491, -0.55463632 } },
        { { -0.04743047, 1.52550349, -1.27766278 },  { 0.06639090, 0.78857754, -0.61134092 },   { -0.13577503, 0.59143315, -0.79484085 },  { -0.26556359, 0.78857754, -0.55463632 } },
        { { -0.80044968, -0.96655936, -1.44984607 }, { -0.65721590, -0.44082824, -0.61134092 }, { -0.58298862, -0.16838141, -0.79484085 }, { -0.33195449, -0.00000000, -0.94329540 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.28607950, -0.16838141, -0.94329540 }, { 0.41701138, -0.44082824, -0.79484085 },  { 0.34278410, -0.71327508, -0.61134092 },  { 0.09174996, -0.88165649, -0.46288636 },  { -0.24020452, -0.88165649, -0.40618176 }, { -0.52628403, -0.71327508, -0.46288636 } },
        { { -1.46468686, 0.22981770, -1.21609478 },  { -0.81834999, -0.15060491, -0.55463632 }, { -0.94813855, 0.04653948, -0.31443180 },  { -0.92277949, 0.34774929, -0.16597724 },  { -0.75195910, 0.63797263, -0.16597724 },  { -0.50092496, 0.80635403, -0.31443180 }, { -0.26556359, 0.78857754, -0.55463632 },  { -0.13577503, 0.59143315, -0.79484085 },  { -0.16113409, 0.29022334, -0.94329540 },  { -0.33195449, -0.00000000, -0.94329540 }, { -0.58298862, -0.16838141, -0.79484085 } },
        { { -0.32869461, 0.38884654, -1.92421178 },  { -0.16113409, 0.29022334, -0.94329540 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.33195449, -0.00000000, -0.94329540 } },
        { { 0.49951501, -0.09862320, 1.92421178 },   { 0.33195449, 0.00000000, 0.94329540 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.16113409, -0.29022334, 0.94329540 } },
        { { 1.51788448, 0.40880380, 1.22095819 },    { 0.81834999, 0.15060491, 0.55463632 },    { 0.65721590, 0.44082824, 0.61134092 },    { 0.58298862, 0.16838141, 0.79484085 } },
        { { 0.04743047, -1.52550349, 1.27766278 },   { -0.06639090, -0.78857754, 0.61134092 },  { 0.26556359, -0.78857754, 0.55463632 },   { 0.13577503, -0.59143315, 0.79484085 } },
        { { 1.89735282, -0.50732498, 0.32327450 },   { 0.92277949, -0.34774929, 0.16597724 },   { 0.99700677, -0.07530245, -0.01752268 },  { 0.94813855, -0.04653948, 0.31443180 } },
        { { 0.89763872, 1.69942915, 0.51770460 },    { 0.47556589, 0.86387999, 0.16597724 },    { 0.24020452, 0.88165649, 0.40618176 },    { 0.52628403, 0.71327508, 0.46288636 } },
        { { 1.16237588, -1.60971368, 0.13977457 },   { 0.54979317, -0.83511701, -0.01752268 },  { 0.75195910, -0.63797263, 0.16597724 },   { 0.50092496, -0.80635403, 0.31443180 } },
        { { 1.65709271, 0.20611517, -1.08323268 },   { 0.78999769, 0.04653948, -0.61134092 },   { 0.81535676, 0.34774929, -0.46288636 },   { 0.94628864, 0.07530245, -0.31443180 } },
        { { 1.17985359, 1.41256930, -0.75790912 },   { 0.65422267, 0.63797263, -0.40618176 },   { 0.36814317, 0.80635403, -0.46288636 },   { 0.52443411, 0.83511701, -0.16597724 } },
        { { -0.94835685, -1.54882424, -0.81461372 }, { -0.52628403, -0.71327508, -0.46288636 }, { -0.24020452, -0.88165649, -0.40618176 }, { -0.47556589, -0.86387999, -0.16597724 } },
        { { 0.37313185, -1.71720565, -0.93477813 },  { 0.09174996, -0.88165649, -0.46288636 },  { 0.34278410, -0.71327508, -0.61134092 },  { 0.39350223, -0.86387999, -0.31443180 } },
        { { 0.85569052, -0.69902713, -1.65559281 },  { 0.41701138, -0.44082824, -0.79484085 },  { 0.28607950, -0.16838141, -0.94329540 },  { 0.58783177, -0.15060491, -0.79484085 } }
    },
    ["立方截角立方八面体"] = {
        { { 1.07237545, 0.16910198, 1.62677267 },    { 0.69985421, 0.00000000, 0.71428571 },    { 0.17081879, 0.52682459, 0.83263245 },    { 0.21913365, -0.21821789, 0.95097918 },   { 0.67984155, 0.30860670, 0.66526489 },    { -0.02001267, 0.30860670, 0.95097918 },   { 0.50902275, -0.21821789, 0.83263245 },   { 0.46070790, 0.52682459, 0.71428571 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.70830154, 0.57627786, 0.24272830 },    { 0.99560489, -0.09038881, 0.02451041 },   { 0.76232016, 0.34604697, -0.54691816 },   { 0.23328474, 0.87287156, -0.42857143 },   { -0.06246594, 0.96326037, 0.26120387 },   { 0.17081879, 0.52682459, 0.83263245 },    { 0.69985421, 0.00000000, 0.71428571 } },
        { { 1.43484285, -0.21821789, 0.45466797 },   { 0.50902275, -0.21821789, 0.83263245 },   { 0.34406553, -0.83543129, 0.42857143 },   { 0.06246594, -0.96326037, -0.26120387 },  { -0.17081879, -0.52682459, -0.83263245 }, { -0.21913365, 0.21821789, -0.95097918 },  { -0.05417643, 0.83543129, -0.54691816 },  { 0.22742316, 0.96326037, 0.14285714 },    { 0.46070790, 0.52682459, 0.71428571 } },
        { { -1.85309748, 0.34604697, 0.52082162 },   { -0.92727738, 0.34604697, 0.14285714 },   { -0.87896252, -0.39899551, 0.26120387 },  { -0.71400530, 0.21821789, 0.66526489 },   { -0.99560489, 0.09038881, -0.02451041 },  { -0.76232016, -0.34604697, 0.54691816 },  { -0.81063501, 0.39899551, 0.42857143 },   { -0.97559223, -0.21821789, 0.02451041 },  { -0.69399264, -0.09038881, 0.71428571 } },
        { { 0.76376875, -0.98559856, 0.87084373 },   { 0.69985421, 0.00000000, 0.71428571 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.69399264, -0.09038881, 0.71428571 },  { -0.97559223, -0.21821789, 0.02451041 },  { -0.67984155, -0.30860670, -0.66526489 }, { 0.02001267, -0.30860670, -0.95097918 },  { 0.71400530, -0.21821789, -0.66526489 },  { 0.99560489, -0.09038881, 0.02451041 } },
        { { -1.05034096, 0.57627786, 1.36893938 },   { -0.69399264, -0.09038881, 0.71428571 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.46070790, 0.52682459, 0.71428571 },    { 0.22742316, 0.96326037, 0.14285714 },    { -0.46656947, 0.87287156, -0.14285714 },  { -0.92727738, 0.34604697, 0.14285714 } },
        { { 0.16937020, 1.85847012, -0.58512944 },   { 0.23328474, 0.87287156, -0.42857143 },   { -0.46656947, 0.87287156, -0.14285714 },  { 0.22742316, 0.96326037, 0.14285714 },    { -0.05417643, 0.83543129, -0.54691816 },  { -0.34992711, 0.92582010, 0.14285714 },   { 0.34992711, 0.92582010, -0.14285714 },   { -0.34406553, 0.83543129, -0.42857143 },  { -0.06246594, 0.96326037, 0.26120387 } },
        { { 0.84067522, -1.30683581, 0.94591367 },   { 0.05417643, -0.83543129, 0.54691816 },   { 0.34992711, -0.92582010, -0.14285714 },  { 0.81063501, -0.39899551, -0.42857143 },  { 0.97559223, 0.21821789, -0.02451041 },   { 0.67984155, 0.30860670, 0.66526489 },    { 0.21913365, -0.21821789, 0.95097918 } },
        { { 0.30255884, 0.16279782, -1.78641047 },   { 0.02001267, -0.30860670, -0.95097918 },  { -0.50902275, 0.21821789, -0.83263245 },  { -0.34406553, 0.83543129, -0.42857143 },  { 0.34992711, 0.92582010, -0.14285714 },   { 0.87896252, 0.39899551, -0.26120387 },   { 0.71400530, -0.21821789, -0.66526489 } },
        { { 0.43811377, -0.56809749, -1.34105839 },  { 0.81063501, -0.39899551, -0.42857143 },  { 0.34992711, -0.92582010, -0.14285714 },  { -0.34992711, -0.92582010, 0.14285714 },  { -0.87896252, -0.39899551, 0.26120387 },  { -0.92727738, 0.34604697, 0.14285714 },   { -0.46656947, 0.87287156, -0.14285714 },  { 0.23328474, 0.87287156, -0.42857143 },   { 0.76232016, 0.34604697, -0.54691816 } },
        { { -1.00563244, 0.68962241, -1.34997469 },  { -0.21913365, 0.21821789, -0.95097918 },  { -0.67984155, -0.30860670, -0.66526489 }, { -0.97559223, -0.21821789, 0.02451041 },  { -0.81063501, 0.39899551, 0.42857143 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.05417643, 0.83543129, -0.54691816 } },
        { { 0.61592701, 1.29420526, 0.50870688 },    { 0.67984155, 0.30860670, 0.66526489 },    { 0.97559223, 0.21821789, -0.02451041 },   { 0.69399264, 0.09038881, -0.71428571 },   { -0.00000000, -0.00000000, -1.00000000 }, { -0.69985421, -0.00000000, -0.71428571 }, { -0.99560489, 0.09038881, -0.02451041 },  { -0.71400530, 0.21821789, 0.66526489 },   { -0.02001267, 0.30860670, 0.95097918 } },
        { { -0.28601257, -1.91141866, 0.29941515 },  { -0.34992711, -0.92582010, 0.14285714 },  { 0.34992711, -0.92582010, -0.14285714 },  { 0.05417643, -0.83543129, 0.54691816 },   { -0.22742316, -0.96326037, -0.14285714 }, { 0.46656947, -0.87287156, 0.14285714 },   { -0.23328474, -0.87287156, 0.42857143 },  { 0.06246594, -0.96326037, -0.26120387 },  { 0.34406553, -0.83543129, 0.42857143 } },
        { { -0.38979892, -0.17694499, 1.45940512 },  { -0.76232016, -0.34604697, 0.54691816 },  { -0.23328474, -0.87287156, 0.42857143 },  { 0.46656947, -0.87287156, 0.14285714 },   { 0.92727738, -0.34604697, -0.14285714 },  { 0.87896252, 0.39899551, -0.26120387 },   { 0.34992711, 0.92582010, -0.14285714 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.81063501, 0.39899551, 0.42857143 } },
        { { -0.59165489, 0.04911591, -1.86346614 },  { -0.21913365, 0.21821789, -0.95097918 },  { -0.17081879, -0.52682459, -0.83263245 }, { -0.69985421, -0.00000000, -0.71428571 }, { -0.00000000, -0.00000000, -1.00000000 }, { -0.46070790, -0.52682459, -0.71428571 }, { -0.50902275, 0.21821789, -0.83263245 },  { 0.02001267, -0.30860670, -0.95097918 },  { -0.67984155, -0.30860670, -0.66526489 } },
        { { -0.63247327, -1.39722462, 0.97828843 },  { -0.34992711, -0.92582010, 0.14285714 },  { 0.34406553, -0.83543129, 0.42857143 },   { 0.50902275, -0.21821789, 0.83263245 },   { -0.02001267, 0.30860670, 0.95097918 },   { -0.71400530, 0.21821789, 0.66526489 },   { -0.87896252, -0.39899551, 0.26120387 } },
        { { -0.70668645, -0.21821789, 1.32894365 },  { 0.21913365, -0.21821789, 0.95097918 },   { 0.17081879, 0.52682459, 0.83263245 },    { -0.06246594, 0.96326037, 0.26120387 },   { -0.34406553, 0.83543129, -0.42857143 },  { -0.50902275, 0.21821789, -0.83263245 },  { -0.46070790, -0.52682459, -0.71428571 }, { -0.22742316, -0.96326037, -0.14285714 }, { 0.05417643, -0.83543129, 0.54691816 } },
        { { 1.68814026, 0.34604697, -0.92488263 },   { 0.76232016, 0.34604697, -0.54691816 },   { 0.99560489, -0.09038881, 0.02451041 },   { 0.71400530, -0.21821789, -0.66526489 },  { 0.87896252, 0.39899551, -0.26120387 },   { 0.92727738, -0.34604697, -0.14285714 },  { 0.69399264, 0.09038881, -0.71428571 },   { 0.97559223, 0.21821789, -0.02451041 },   { 0.81063501, -0.39899551, -0.42857143 } },
        { { -0.10435958, -1.19349126, -1.36893938 }, { -0.46070790, -0.52682459, -0.71428571 }, { -0.00000000, -0.00000000, -1.00000000 }, { 0.69399264, 0.09038881, -0.71428571 },   { 0.92727738, -0.34604697, -0.14285714 },  { 0.46656947, -0.87287156, 0.14285714 },   { -0.22742316, -0.96326037, -0.14285714 } },
        { { -0.65023070, -1.62992704, -0.47942177 }, { 0.06246594, -0.96326037, -0.26120387 },  { -0.23328474, -0.87287156, 0.42857143 },  { -0.76232016, -0.34604697, 0.54691816 },  { -0.99560489, 0.09038881, -0.02451041 },  { -0.69985421, -0.00000000, -0.71428571 }, { -0.17081879, -0.52682459, -0.83263245 } }
    },
    ["八面体"] = {
        { { 1.57735027, 0.57735027, 0.57735027 },    { 1.00000000, 0.00000000, 0.00000000 },   { 0.00000000, 1.00000000, 0.00000000 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.57735027, -1.57735027, -0.57735027 },  { -0.00000000, -1.00000000, 0.00000000 }, { 0.00000000, 0.00000000, -1.00000000 },  { 1.00000000, 0.00000000, 0.00000000 } },
        { { 1.57735027, 0.57735027, -0.57735027 },   { 1.00000000, 0.00000000, 0.00000000 },   { 0.00000000, 0.00000000, -1.00000000 },  { 0.00000000, 1.00000000, 0.00000000 } },
        { { -0.57735027, 1.57735027, -0.57735027 },  { 0.00000000, 1.00000000, 0.00000000 },   { 0.00000000, 0.00000000, -1.00000000 },  { -1.00000000, 0.00000000, 0.00000000 } },
        { { -1.57735027, -0.57735027, -0.57735027 }, { -1.00000000, 0.00000000, 0.00000000 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.00000000, -1.00000000, 0.00000000 } },
        { { -0.57735027, 1.57735027, 0.57735027 },   { 0.00000000, 1.00000000, 0.00000000 },   { -1.00000000, 0.00000000, 0.00000000 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { -1.57735027, -0.57735027, 0.57735027 },  { -1.00000000, 0.00000000, 0.00000000 },  { -0.00000000, -1.00000000, 0.00000000 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.57735027, -0.57735027, 0.57735027 },   { 1.00000000, 0.00000000, 0.00000000 },   { 0.00000000, 0.00000000, 1.00000000 },   { -0.00000000, -1.00000000, 0.00000000 } }
    },
    ["扭棱小星形十二面体 "] = {
        { { 1.10199582, 0.24625490, 1.58365452 },    { 0.72174834, 0.00000000, 0.69215557 },    { 0.29522234, 0.65860795, 0.69215557 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.31760678, -0.58706267, 1.74463639 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.39491121, -0.60412399, 0.69215557 },  { 0.08276857, -0.97749315, 0.19405282 },   { 0.77290213, -0.60412399, 0.19405282 },   { 0.72174834, 0.00000000, 0.69215557 } },
        { { -0.06917630, 0.44771002, 1.89149895 },   { 0.00000000, 0.00000000, 1.00000000 },    { 0.29522234, 0.65860795, 0.69215557 },    { -0.48023415, 0.53879108, 0.69215557 } },
        { { -0.36198360, 0.19783853, 1.91094884 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.48023415, 0.53879108, 0.69215557 },   { -0.41600626, -0.21973737, 0.88241389 },  { -0.03969502, 0.46879636, 0.88241389 },   { -0.71280729, 0.11325383, 0.69215557 } },
        { { -0.41417828, -0.18353739, 1.89149895 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.71280729, 0.11325383, 0.69215557 },   { -0.39491121, -0.60412399, 0.69215557 } },
        { { 1.65186203, -0.18353739, 1.01027906 },   { 0.72174834, 0.00000000, 0.69215557 },    { 0.77290213, -0.60412399, 0.19405282 },   { 0.99293567, 0.11325383, -0.03538814 } },
        { { 1.59837042, 0.30287118, 1.06605768 },    { 0.72174834, 0.00000000, 0.69215557 },    { 0.99293567, 0.11325383, -0.03538814 },   { 0.62983898, 0.69677418, 0.34323257 } },
        { { 0.93022654, 1.06984774, 1.34610627 },    { 0.29522234, 0.65860795, 0.69215557 },    { 0.72174834, 0.00000000, 0.69215557 },    { 0.62983898, 0.69677418, 0.34323257 },    { 0.35202545, 0.22797782, 0.90780185 },    { 0.89344654, 0.28973209, 0.34323257 } },
        { { 0.93016913, 1.33465513, 1.06605768 },    { 0.29522234, 0.65860795, 0.69215557 },    { 0.89344654, 0.28973209, 0.34323257 },    { 0.50949431, 0.85974603, -0.03538814 } },
        { { -0.62910493, 1.50228485, 0.91468028 },   { -0.48023415, 0.53879108, 0.69215557 },   { 0.29522234, 0.65860795, 0.69215557 },    { 0.50949431, 0.85974603, -0.03538814 },   { -0.13353483, 0.86423932, -0.48503488 },  { -0.74522066, 0.66587826, -0.03538814 } },
        { { -1.28961342, 0.99167341, 1.06605768 },   { -0.48023415, 0.53879108, 0.69215557 },   { -0.74522066, 0.66587826, -0.03538814 },  { -0.93922752, 0.00656304, 0.34323257 } },
        { { -1.16651947, 0.66053987, 1.40922579 },   { -0.48023415, 0.53879108, 0.69215557 },   { -0.93922752, 0.00656304, 0.34323257 },   { -0.41600626, -0.21973737, 0.88241389 } },
        { { -1.18586966, 0.62513497, 1.40922579 },   { -0.71280729, 0.11325383, 0.69215557 },   { -0.03969502, 0.46879636, 0.88241389 },   { -0.51270152, 0.78697430, 0.34323257 } },
        { { -1.66353685, 0.41975687, 0.73873005 },   { -0.71280729, 0.11325383, 0.69215557 },   { -0.51270152, 0.78697430, 0.34323257 },   { -0.58241952, 0.68853373, -0.43209814 },  { -0.82561338, -0.04602636, -0.56235587 }, { -0.90619745, -0.40156889, 0.13247114 } },
        { { -1.05734179, -1.25591753, 1.06141282 },  { -0.39491121, -0.60412399, 0.69215557 },  { -0.90619745, -0.40156889, 0.13247114 },  { -0.32209826, -0.89433361, 0.31051586 },  { -0.75590436, -0.29957865, 0.58211788 },  { -0.63809054, -0.76914767, -0.03538814 } },
        { { -0.75020540, -1.48307990, 1.01027906 },  { -0.39491121, -0.60412399, 0.69215557 },  { -0.63809054, -0.76914767, -0.03538814 }, { 0.08276857, -0.97749315, 0.19405282 } },
        { { 1.24842607, -1.48307990, 0.15781078 },   { 0.77290213, -0.60412399, 0.19405282 },   { 0.08276857, -0.97749315, 0.19405282 },   { 0.41611659, -0.76914767, -0.48503488 } },
        { { 1.55022864, -1.17216299, -0.07630838 },  { 0.77290213, -0.60412399, 0.19405282 },   { 0.41611659, -0.76914767, -0.48503488 },  { 0.88993860, -0.14594686, -0.43209814 } },
        { { 1.94366523, -0.19324922, -0.08196262 },  { 0.99293567, 0.11325383, -0.03538814 },   { 0.77290213, -0.60412399, 0.19405282 },   { 0.88993860, -0.14594686, -0.43209814 },  { 0.92060316, -0.16991521, 0.35159444 },   { 0.75395039, -0.58931073, -0.29029583 } },
        { { 1.89493611, -0.04830938, -0.43575365 },  { 0.99293567, 0.11325383, -0.03538814 },   { 0.75395039, -0.58931073, -0.29029583 },  { 0.66551127, 0.04395661, -0.74509232 } },
        { { 1.29226956, 1.34856772, -0.02602468 },   { 0.62983898, 0.69677418, 0.34323257 },    { 0.99293567, 0.11325383, -0.03538814 },   { 0.66551127, 0.04395661, -0.74509232 },   { 0.10005518, 0.58464893, -0.80509291 },   { 0.07800848, 0.98811238, -0.13247114 } },
        { { 0.85555387, 1.62204649, 0.64806686 },    { 0.62983898, 0.69677418, 0.34323257 },    { 0.07800848, 0.98811238, -0.13247114 },   { -0.10417369, 0.78975131, 0.60451692 } },
        { { 0.95800939, 1.33783058, 1.03702712 },    { 0.62983898, 0.69677418, 0.34323257 },    { -0.10417369, 0.78975131, 0.60451692 },   { 0.35202545, 0.22797782, 0.90780185 } },
        { { 1.61265579, 0.32697702, 1.03702712 },    { 0.89344654, 0.28973209, 0.34323257 },    { 0.35202545, 0.22797782, 0.90780185 },    { 0.67805087, -0.41809844, 0.60451692 } },
        { { 1.84417610, -0.01677096, 0.29665809 },   { 0.89344654, 0.28973209, 0.34323257 },    { 0.67805087, -0.41809844, 0.60451692 },   { 0.50397179, -0.86354183, -0.01754860 },  { 0.61178066, -0.43101046, -0.66329059 },  { 0.85248930, 0.28175202, -0.44031556 } },
        { { 1.17192488, 1.51153956, -0.40464539 },   { 0.50949431, 0.85974603, -0.03538814 },   { 0.85248930, 0.28175202, -0.44031556 },   { 0.29441679, 0.83257935, -0.46918055 },   { 0.85440208, 0.51931602, -0.01754860 },   { 0.50639935, 0.47535940, -0.71943946 } },
        { { 0.83941013, 1.68208566, -0.49897533 },   { 0.50949431, 0.85974603, -0.03538814 },   { 0.50639935, 0.47535940, -0.71943946 },   { -0.13353483, 0.86423932, -0.48503488 } },
        { { -1.30794743, 1.35029443, -0.49897533 },  { -0.74522066, 0.66587826, -0.03538814 },  { -0.13353483, 0.86423932, -0.48503488 },  { -0.62625551, 0.30035131, -0.71943946 } },
        { { -1.62759690, 0.99956310, -0.36715100 },  { -0.74522066, 0.66587826, -0.03538814 },  { -0.62625551, 0.30035131, -0.71943946 },  { -0.98843632, -0.07379051, -0.13247114 } },
        { { -1.88995708, 0.31306609, 0.38980705 },   { -0.93922752, 0.00656304, 0.34323257 },   { -0.74522066, 0.66587826, -0.03538814 },  { -0.98843632, -0.07379051, -0.13247114 }, { -0.78891197, 0.46370348, 0.40323316 },   { -0.86853349, 0.33368870, -0.36647161 } },
        { { -1.93153062, -0.03332887, 0.22600123 },  { -0.93922752, 0.00656304, 0.34323257 },   { -0.86853349, 0.33368870, -0.36647161 },  { -0.84615053, -0.44694253, -0.29029583 } },
        { { -1.07843684, -0.87153090, 1.25167114 },  { -0.41600626, -0.21973737, 0.88241389 },  { -0.93922752, 0.00656304, 0.34323257 },   { -0.84615053, -0.44694253, -0.29029583 }, { -0.26540453, -0.95352480, -0.14265658 }, { 0.00043925, -0.81310429, 0.58211788 } },
        { { -0.43378391, -0.68112499, 1.76943442 },  { -0.41600626, -0.21973737, 0.88241389 },  { 0.00043925, -0.81310429, 0.58211788 },   { 0.36802076, -0.20113808, 0.90780185 } },
        { { 0.59530918, 0.88003615, 1.53636459 },    { -0.03969502, 0.46879636, 0.88241389 },   { 0.36802076, -0.20113808, 0.90780185 },   { 0.92060316, -0.16991521, 0.35159444 },   { 0.85440208, 0.51931602, -0.01754860 },   { 0.26090517, 0.91406148, 0.31051586 } },
        { { -0.89300205, 1.70812716, 0.26047431 },   { -0.51270152, 0.78697430, 0.34323257 },   { 0.07800848, 0.98811238, -0.13247114 },   { -0.58241952, 0.68853373, -0.43209814 } },
        { { -1.73945856, -0.84857053, -0.19289858 }, { -0.90619745, -0.40156889, 0.13247114 },  { -0.82561338, -0.04602636, -0.56235587 }, { -0.49674339, -0.74790922, -0.44031556 } },
        { { -1.55119320, -1.16575439, 0.13346999 },  { -0.90619745, -0.40156889, 0.13247114 },  { -0.49674339, -0.74790922, -0.44031556 }, { -0.32209826, -0.89433361, 0.31051586 } },
        { { -1.27309473, -1.18038746, -0.68933884 }, { -0.63809054, -0.76914767, -0.03538814 }, { -0.98843632, -0.07379051, -0.13247114 }, { -0.62625551, 0.30035131, -0.71943946 },  { -0.05206967, -0.16377348, -0.98512283 }, { -0.05938412, -0.82476021, -0.56235587 } },
        { { 0.56498737, -1.73264145, -0.70755959 },  { 0.41611659, -0.76914767, -0.48503488 },  { 0.08276857, -0.97749315, 0.19405282 },   { -0.05938412, -0.82476021, -0.56235587 }, { 0.50397179, -0.86354183, -0.01754860 },  { -0.26540453, -0.95352480, -0.14265658 } },
        { { 0.37515610, -1.61254862, -1.02075598 },  { 0.41611659, -0.76914767, -0.48503488 },  { -0.26540453, -0.95352480, -0.14265658 }, { -0.26026076, -0.53300070, -0.80509291 } },
        { { 1.73149503, 0.17139454, -0.86922193 },   { 0.88993860, -0.14594686, -0.43209814 },  { 0.50639935, 0.47535940, -0.71943946 },   { 0.85440208, 0.51931602, -0.01754860 } },
        { { 1.88636671, -0.06987500, -0.46876010 },  { 0.88993860, -0.14594686, -0.43209814 },  { 0.85440208, 0.51931602, -0.01754860 },   { 0.92060316, -0.16991521, 0.35159444 } },
        { { 1.54865185, -1.17093052, -0.11660642 },  { 0.75395039, -0.58931073, -0.29029583 },  { 0.92060316, -0.16991521, 0.35159444 },   { 0.45087301, -0.79631435, 0.40323316 } },
        { { 0.90282117, -1.55280450, -0.51282053 },  { 0.75395039, -0.58931073, -0.29029583 },  { 0.45087301, -0.79631435, 0.40323316 },   { -0.32209826, -0.89433361, 0.31051586 },  { -0.49674339, -0.74790922, -0.44031556 }, { 0.16829125, -0.55939472, -0.81163761 } },
        { { 1.02749488, -0.15388192, -1.65604115 },  { 0.66551127, 0.04395661, -0.74509232 },   { 0.16829125, -0.55939472, -0.81163761 },  { 0.25522921, 0.20911814, -0.94399558 },   { 0.61178066, -0.43101046, -0.66329059 },  { -0.05206967, -0.16377348, -0.98512283 } },
        { { 0.93228922, 0.21775830, -1.69304933 },   { 0.66551127, 0.04395661, -0.74509232 },   { -0.05206967, -0.16377348, -0.98512283 }, { 0.10005518, 0.58464893, -0.80509291 } },
        { { -0.25304446, 1.75324508, 0.82704163 },   { -0.10417369, 0.78975131, 0.60451692 },   { 0.07800848, 0.98811238, -0.13247114 },   { -0.51270152, 0.78697430, 0.34323257 },   { 0.26090517, 0.91406148, 0.31051586 },    { -0.40010675, 0.90956818, -0.11225110 } },
        { { -0.58770105, 1.59851015, 0.93934587 },   { -0.10417369, 0.78975131, 0.60451692 },   { -0.40010675, 0.90956818, -0.11225110 },  { -0.78891197, 0.46370348, 0.40323316 } },
        { { -0.00995815, 0.42581635, 1.81875069 },   { 0.35202545, 0.22797782, 0.90780185 },    { -0.10417369, 0.78975131, 0.60451692 },   { -0.78891197, 0.46370348, 0.40323316 },   { -0.75590436, -0.29957865, 0.58211788 },  { -0.05076626, -0.44526512, 0.89395848 } },
        { { 1.12017587, -1.20132783, 1.04164071 },   { 0.67805087, -0.41809844, 0.60451692 },   { 0.00043925, -0.81310429, 0.58211788 },   { 0.50397179, -0.86354183, -0.01754860 } },
        { { 1.49541365, 0.30413369, -1.20591816 },   { 0.85248930, 0.28175202, -0.44031556 },   { 0.61178066, -0.43101046, -0.66329059 },  { 0.25522921, 0.20911814, -0.94399558 } },
        { { 1.37675063, 0.77659258, -1.13334001 },   { 0.85248930, 0.28175202, -0.44031556 },   { 0.25522921, 0.20911814, -0.94399558 },   { 0.29441679, 0.83257935, -0.46918055 } },
        { { 0.86838296, 0.27752087, -1.63038829 },   { 0.50639935, 0.47535940, -0.71943946 },   { 0.88993860, -0.14594686, -0.43209814 },  { 0.41611659, -0.76914767, -0.48503488 },  { -0.26026076, -0.53300070, -0.80509291 }, { -0.20446295, 0.23614697, -0.94996290 } },
        { { -1.18614026, 0.92075137, -1.11110800 },  { -0.86853349, 0.33368870, -0.36647161 },  { -0.40010675, 0.90956818, -0.11225110 },  { 0.29441679, 0.83257935, -0.46918055 },   { 0.25522921, 0.20911814, -0.94399558 },   { -0.46351359, -0.09921323, -0.88051796 } },
        { { -1.46581470, -0.22043101, 1.25928366 },  { -0.71280729, 0.11325383, 0.69215557 },   { -0.90619745, -0.40156889, 0.13247114 },  { -0.39491121, -0.60412399, 0.69215557 } },
        { { 1.73675662, 0.82487204, 0.29370133 },    { 0.89344654, 0.28973209, 0.34323257 },    { 0.85248930, 0.28175202, -0.44031556 },   { 0.50949431, 0.85974603, -0.03538814 } },
        { { -0.44879020, -0.20181964, 1.88171573 },  { -0.41600626, -0.21973737, 0.88241389 },  { 0.36802076, -0.20113808, 0.90780185 },   { -0.03969502, 0.46879636, 0.88241389 } },
        { { -0.14868425, 1.28010116, 1.45678822 },   { -0.03969502, 0.46879636, 0.88241389 },   { 0.26090517, 0.91406148, 0.31051586 },    { -0.51270152, 0.78697430, 0.34323257 } },
        { { -1.64670041, -0.72676809, 0.73701004 },  { -0.75590436, -0.29957865, 0.58211788 },  { -0.98843632, -0.07379051, -0.13247114 }, { -0.63809054, -0.76914767, -0.03538814 } },
        { { -0.86793044, -1.73059993, -0.18632913 }, { -0.63809054, -0.76914767, -0.03538814 }, { -0.05938412, -0.82476021, -0.56235587 }, { 0.08276857, -0.97749315, 0.19405282 } },
        { { 1.34761455, -1.00237865, -0.98090264 },  { 0.75395039, -0.58931073, -0.29029583 },  { 0.16829125, -0.55939472, -0.81163761 },  { 0.66551127, 0.04395661, -0.74509232 } },
        { { -0.05113433, 1.43015190, -1.31721248 },  { 0.10005518, 0.58464893, -0.80509291 },   { -0.58241952, 0.68853373, -0.43209814 },  { 0.07800848, 0.98811238, -0.13247114 } },
        { { 0.71819155, -0.00959424, 1.80751397 },   { 0.35202545, 0.22797782, 0.90780185 },    { -0.05076626, -0.44526512, 0.89395848 },  { 0.67805087, -0.41809844, 0.60451692 } },
        { { 0.56936506, 1.06453404, -1.52498807 },   { 0.50639935, 0.47535940, -0.71943946 },   { -0.20446295, 0.23614697, -0.94996290 },  { -0.13353483, 0.86423932, -0.48503488 } },
        { { -0.45114161, 1.45130199, -1.22967128 },  { -0.13353483, 0.86423932, -0.48503488 },  { -0.20446295, 0.23614697, -0.94996290 },  { -0.58241952, 0.68853373, -0.43209814 },  { 0.10005518, 0.58464893, -0.80509291 },   { -0.62625551, 0.30035131, -0.71943946 } },
        { { -1.55823507, 1.10193955, 0.37500746 },   { -0.78891197, 0.46370348, 0.40323316 },   { -0.40010675, 0.90956818, -0.11225110 },  { -0.86853349, 0.33368870, -0.36647161 } },
        { { -1.68296615, 0.25424682, -0.94126585 },  { -0.86853349, 0.33368870, -0.36647161 },  { -0.46351359, -0.09921323, -0.88051796 }, { -0.84615053, -0.44694253, -0.29029583 } },
        { { -0.17603949, -1.93695123, 0.01509746 },  { -0.26540453, -0.95352480, -0.14265658 }, { 0.50397179, -0.86354183, -0.01754860 },  { 0.00043925, -0.81310429, 0.58211788 } },
        { { 0.31804603, -1.40016695, 1.32675427 },   { 0.00043925, -0.81310429, 0.58211788 },   { 0.67805087, -0.41809844, 0.60451692 },   { -0.05076626, -0.44526512, 0.89395848 },  { 0.45087301, -0.79631435, 0.40323316 },   { 0.36802076, -0.20113808, 0.90780185 } },
        { { 1.38150087, 1.36656205, -0.08343512 },   { 0.85440208, 0.51931602, -0.01754860 },   { 0.29441679, 0.83257935, -0.46918055 },   { 0.26090517, 0.91406148, 0.31051586 } },
        { { -1.18533511, 1.01706444, -1.15911971 },  { -0.58241952, 0.68853373, -0.43209814 },  { -0.20446295, 0.23614697, -0.94996290 },  { -0.82561338, -0.04602636, -0.56235587 } },
        { { -1.46061757, -0.45726615, -1.21630657 }, { -0.82561338, -0.04602636, -0.56235587 }, { -0.26026076, -0.53300070, -0.80509291 }, { -0.84615053, -0.44694253, -0.29029583 }, { -0.46351359, -0.09921323, -0.88051796 }, { -0.49674339, -0.74790922, -0.44031556 } },
        { { -0.74414732, -1.50722548, 0.97852645 },  { -0.32209826, -0.89433361, 0.31051586 },  { -0.05076626, -0.44526512, 0.89395848 },  { -0.75590436, -0.29957865, 0.58211788 } },
        { { 0.13500360, -0.69454403, -1.81173412 },  { -0.05206967, -0.16377348, -0.98512283 }, { 0.61178066, -0.43101046, -0.66329059 },  { -0.05938412, -0.82476021, -0.56235587 } },
        { { -0.77832935, -1.67645256, -0.60556433 }, { -0.26540453, -0.95352480, -0.14265658 }, { -0.84615053, -0.44694253, -0.29029583 }, { -0.26026076, -0.53300070, -0.80509291 } },
        { { 1.57100471, -0.60639643, 0.97325508 },   { 0.92060316, -0.16991521, 0.35159444 },   { 0.36802076, -0.20113808, 0.90780185 },   { 0.45087301, -0.79631435, 0.40323316 } },
        { { -0.79286105, -1.27380895, -1.23765101 }, { -0.49674339, -0.74790922, -0.44031556 }, { -0.46351359, -0.09921323, -0.88051796 }, { 0.16829125, -0.55939472, -0.81163761 } },
        { { -0.26828604, 0.10589472, -1.92348819 },  { -0.05206967, -0.16377348, -0.98512283 }, { -0.62625551, 0.30035131, -0.71943946 },  { 0.10005518, 0.58464893, -0.80509291 } },
        { { 0.31894047, 1.90722362, 0.20921988 },    { 0.26090517, 0.91406148, 0.31051586 },    { 0.29441679, 0.83257935, -0.46918055 },   { -0.40010675, 0.90956818, -0.11225110 } },
        { { 0.89895013, -1.65595722, -0.48238185 },  { 0.50397179, -0.86354183, -0.01754860 },  { -0.05938412, -0.82476021, -0.56235587 }, { 0.61178066, -0.43101046, -0.66329059 } },
        { { -0.74272052, -0.66120428, -1.67157801 }, { -0.26026076, -0.53300070, -0.80509291 }, { -0.82561338, -0.04602636, -0.56235587 }, { -0.20446295, 0.23614697, -0.94996290 } },
        { { 0.24027569, 0.04105296, -1.92965804 },   { 0.25522921, 0.20911814, -0.94399558 },   { 0.16829125, -0.55939472, -0.81163761 },  { -0.46351359, -0.09921323, -0.88051796 } },
        { { 0.48004054, -1.59493675, 1.00435838 },   { 0.45087301, -0.79631435, 0.40323316 },   { -0.05076626, -0.44526512, 0.89395848 },  { -0.32209826, -0.89433361, 0.31051586 } },
        { { -1.70309286, -0.26580245, 0.90101147 },  { -0.75590436, -0.29957865, 0.58211788 },  { -0.78891197, 0.46370348, 0.40323316 },   { -0.98843632, -0.07379051, -0.13247114 } }
    },
    ["大斜方截半二十面体"] = {
        { { 1.15987517, 0.97324899, 0.19175585 },    { 0.99963249, 0.00000000, 0.02710869 },    { 0.05276701, 0.32048536, -0.94578263 },   { -0.94686549, 0.32048536, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.21722981, -1.18515828, -0.93675258 },  { 0.02638350, -0.99928426, 0.02710869 },   { -0.93678789, -0.06120726, -0.34450273 }, { 0.03646110, 0.93807700, -0.34450273 },   { 0.99963249, 0.00000000, 0.02710869 } },
        { { -0.63852629, 0.18783745, -1.65607701 },  { 0.05276701, 0.32048536, -0.94578263 },   { -0.33528693, -0.87686974, -0.34450273 }, { -0.94686549, 0.32048536, 0.02710869 } },
        { { -0.32558723, 0.04147237, 1.49049231 },   { -0.73341847, -0.25927811, 0.62838859 },  { 0.47966104, -0.83904158, 0.25677717 },   { 0.86771498, 0.35831353, -0.34450273 },   { -0.34536453, 0.93807700, 0.02710869 } },
        { { 0.17419524, 0.64589952, -0.43905077 },   { -0.31898103, -0.06120726, -0.94578263 }, { -0.72334087, -0.64097073, 0.25677717 },  { 0.27629163, -0.64097073, -0.71611414 },  { -0.93678789, -0.06120726, -0.34450273 }, { 0.02638350, -0.99928426, 0.02710869 } },
        { { 0.30578854, -0.51166727, 0.53384054 },   { 0.99963249, 0.00000000, 0.02710869 },    { 0.03646110, 0.93807700, -0.34450273 },   { 0.64803966, -0.25927811, -0.71611414 },  { 0.62165616, 0.74000615, 0.25677717 },    { 0.05276701, 0.32048536, -0.94578263 } },
        { { -1.23674722, -0.09514157, 0.88921241 },  { -0.94686549, 0.32048536, 0.02710869 },   { -0.33528693, -0.87686974, -0.34450273 }, { 0.85140908, -0.45734895, 0.25677717 },   { 0.23983052, 0.74000615, 0.62838859 } },
        { { -0.23100827, 1.63263048, -0.68318570 },  { -0.34536453, 0.93807700, 0.02710869 },   { 0.86771498, 0.35831353, -0.34450273 },   { -0.31898103, -0.06120726, -0.94578263 } },
        { { 0.17999029, 0.42640973, -0.65274344 },   { -0.34536453, 0.93807700, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.94686549, 0.32048536, 0.02710869 },   { 0.23983052, 0.74000615, 0.62838859 },    { -0.73341847, -0.25927811, 0.62838859 } },
        { { 0.40045110, 0.41322041, -1.41357070 },   { 0.64803966, -0.25927811, -0.71611414 },  { -0.70318566, -0.51855621, -0.48644566 }, { -0.72956917, 0.48072805, 0.48644566 },   { 0.62165616, 0.74000615, 0.25677717 } },
        { { -1.21498007, -0.91957979, 0.08654913 },  { -0.93678789, -0.06120726, -0.34450273 }, { 0.27629163, -0.64097073, -0.71611414 },  { 0.84518078, -0.22144994, 0.48644566 },   { -0.36789873, 0.35831353, 0.85805707 } },
        { { 0.34969390, -1.74822388, 0.08376892 },   { 0.24367982, -0.83904158, 0.48644566 },   { -0.70318566, -0.51855621, -0.48644566 }, { 0.64803966, -0.25927811, -0.71611414 } },
        { { -0.55584206, 0.07181356, -0.57112010 },  { -0.33528693, -0.87686974, -0.34450273 }, { 0.23360222, -0.45734895, 0.85805707 },   { 0.49981625, -0.71662706, -0.48644566 },  { -0.49981625, -0.71662706, 0.48644566 },  { 0.85140908, -0.45734895, 0.25677717 } },
        { { 0.87032316, -1.17372637, -0.44067939 },  { 0.85140908, -0.45734895, 0.25677717 },   { -0.49981625, -0.71662706, 0.48644566 },  { -0.84518078, 0.22144994, -0.48644566 },  { 0.50604455, 0.48072805, -0.71611414 } },
        { { 0.69233221, 1.16926381, 1.15718972 },    { 0.62165616, 0.74000615, 0.25677717 },    { -0.72956917, 0.48072805, 0.48644566 },   { 0.23360222, -0.45734895, 0.85805707 } },
        { { 0.03611239, -0.30343086, 1.75846962 },   { 0.46335514, -0.22144994, 0.85805707 },   { -0.49981625, 0.71662706, 0.48644566 },   { -0.72334087, -0.64097073, 0.25677717 } },
        { { -1.13882112, -1.16846041, 0.72344767 },  { -0.73341847, -0.25927811, 0.62838859 },  { -0.46720444, -0.51855621, -0.71611414 }, { 0.47966104, -0.83904158, 0.25677717 } },
        { { 1.42728214, 0.23564937, -0.48644566 },   { 0.72956917, -0.48072805, -0.48644566 },  { -0.23360222, 0.45734895, -0.85805707 },  { -0.49981625, 0.71662706, 0.48644566 },   { 0.46335514, -0.22144994, 0.85805707 } },
        { { 0.70671223, 0.28528854, 0.24385246 },    { 0.50604455, 0.48072805, -0.71611414 },   { -0.84518078, 0.22144994, -0.48644566 },  { 0.36789873, -0.35831353, -0.85805707 },  { -0.24367982, 0.83904158, -0.48644566 },  { -0.46720444, -0.51855621, -0.71611414 } },
        { { -1.40213976, -0.41121781, -0.44067939 }, { -0.72334087, -0.64097073, 0.25677717 },  { -0.49981625, 0.71662706, 0.48644566 },   { 0.49981625, 0.71662706, -0.48644566 },   { 0.27629163, -0.64097073, -0.71611414 } },
        { { -0.56856642, 0.55375304, -0.10190953 },  { -0.36789873, 0.35831353, 0.85805707 },   { 0.84518078, -0.22144994, 0.48644566 },   { -0.50604455, -0.48072805, 0.71611414 },  { 0.46720444, 0.51855621, 0.71611414 },    { 0.24367982, -0.83904158, 0.48644566 } },
        { { -0.46411076, -1.17372637, 0.85805707 },  { 0.23360222, -0.45734895, 0.85805707 },   { -0.72956917, 0.48072805, 0.48644566 },   { -0.46335514, 0.22144994, -0.85805707 },  { 0.49981625, -0.71662706, -0.48644566 } },
        { { 1.19628810, -0.83904158, -0.44067939 },  { 0.47966104, -0.83904158, 0.25677717 },   { -0.46720444, -0.51855621, -0.71611414 }, { -0.24367982, 0.83904158, -0.48644566 },  { 0.70318566, 0.51855621, 0.48644566 } },
        { { -0.49081883, -0.02601043, 0.63143970 },  { 0.46335514, -0.22144994, 0.85805707 },   { 0.86771498, 0.35831353, -0.34450273 },   { 0.47966104, -0.83904158, 0.25677717 },   { 0.70318566, 0.51855621, 0.48644566 },    { 0.72956917, -0.48072805, -0.48644566 } },
        { { -1.30614985, 0.50005900, 0.61090743 },   { -0.86771498, -0.35831353, 0.34450273 },  { 0.31898103, 0.06120726, 0.94578263 },    { 0.72334087, 0.64097073, -0.25677717 },   { -0.46335514, 0.22144994, -0.85805707 } },
        { { 0.18444389, -1.15322656, 0.98251884 },   { -0.50604455, -0.48072805, 0.71611414 },  { -0.23983052, -0.74000615, -0.62838859 }, { 0.73341847, 0.25927811, -0.62838859 },   { 0.46720444, 0.51855621, 0.71611414 } },
        { { -1.74957478, 0.02809130, -0.35183625 },  { -0.85140908, 0.45734895, -0.25677717 },  { -0.23983052, -0.74000615, -0.62838859 }, { -0.50604455, -0.48072805, 0.71611414 } },
        { { 0.87260709, 1.42773852, 0.62105506 },    { 0.46720444, 0.51855621, 0.71611414 },    { 0.73341847, 0.25927811, -0.62838859 },   { -0.47966104, 0.83904158, -0.25677717 } },
        { { 0.23016460, -0.06613605, -0.76350903 },  { 0.72334087, 0.64097073, -0.25677717 },   { 0.31898103, 0.06120726, 0.94578263 },    { -0.02638350, 0.99928426, -0.02710869 },  { 0.93678789, 0.06120726, 0.34450273 },    { -0.27629163, 0.64097073, 0.71611414 } },
        { { 1.64992128, -0.63334622, 0.24944364 },   { 0.93678789, 0.06120726, 0.34450273 },    { -0.03646110, -0.93807700, 0.34450273 },  { 0.36789873, -0.35831353, -0.85805707 } },
        { { 0.65889311, -0.90998570, -1.38685821 },  { 0.72956917, -0.48072805, -0.48644566 },  { -0.62165616, -0.74000615, -0.25677717 }, { -0.23360222, 0.45734895, -0.85805707 } },
        { { -1.09441095, 0.53829110, -0.91749752 },  { -0.24367982, 0.83904158, -0.48644566 },  { 0.36789873, -0.35831353, -0.85805707 },  { -0.03646110, -0.93807700, 0.34450273 },  { -0.64803966, 0.25927811, 0.71611414 } },
        { { 0.04580429, 0.77094538, 0.20938229 },    { -0.64803966, 0.25927811, 0.71611414 },   { -0.03646110, -0.93807700, 0.34450273 },  { -0.99963249, -0.00000000, -0.02710869 }, { -0.05276701, -0.32048536, 0.94578263 },  { -0.62165616, -0.74000615, -0.25677717 } },
        { { 0.62516867, 1.29249668, -0.51760100 },   { 0.33528693, 0.87686974, 0.34450273 },    { 0.94686549, -0.32048536, -0.02710869 },  { -0.23983052, -0.74000615, -0.62838859 }, { -0.85140908, 0.45734895, -0.25677717 } },
        { { 0.49081883, 0.02601043, -0.63143970 },   { -0.46335514, 0.22144994, -0.85805707 },  { -0.72956917, 0.48072805, 0.48644566 },   { -0.70318566, -0.51855621, -0.48644566 }, { -0.47966104, 0.83904158, -0.25677717 },  { -0.86771498, -0.35831353, 0.34450273 } },
        { { -1.10324743, 0.87297589, -0.59165237 },  { -0.23360222, 0.45734895, -0.85805707 },  { -0.62165616, -0.74000615, -0.25677717 }, { -0.05276701, -0.32048536, 0.94578263 },  { 0.33528693, 0.87686974, 0.34450273 } },
        { { 0.20806364, 0.77094538, 0.05146354 },    { 0.73341847, 0.25927811, -0.62838859 },   { -0.23983052, -0.74000615, -0.62838859 }, { 0.94686549, -0.32048536, -0.02710869 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.34536453, -0.93807700, -0.02710869 } },
        { { 1.02658022, 1.00951765, 1.05479711 },    { 0.33528693, 0.87686974, 0.34450273 },    { -0.05276701, -0.32048536, 0.94578263 },  { 0.94686549, -0.32048536, -0.02710869 } },
        { { 1.28766166, 0.24708128, 0.78113547 },    { 0.31898103, 0.06120726, 0.94578263 },    { 0.34536453, -0.93807700, -0.02710869 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.02638350, 0.99928426, -0.02710869 } },
        { { -0.60332054, 1.56118982, -0.61990359 },  { -0.02638350, 0.99928426, -0.02710869 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.99963249, -0.00000000, -0.02710869 } },
        { { 1.49130136, 0.32437921, -0.00962753 },   { 0.62165616, 0.74000615, 0.25677717 },    { 0.23360222, -0.45734895, 0.85805707 },   { -0.33528693, -0.87686974, -0.34450273 }, { 0.05276701, 0.32048536, -0.94578263 } },
        { { -1.64992128, 0.63334622, -0.24944364 },  { -0.93678789, -0.06120726, -0.34450273 }, { -0.36789873, 0.35831353, 0.85805707 },   { 0.03646110, 0.93807700, -0.34450273 } },
        { { 1.74957478, -0.02809130, 0.35183625 },   { 0.85140908, -0.45734895, 0.25677717 },   { 0.50604455, 0.48072805, -0.71611414 },   { 0.23983052, 0.74000615, 0.62838859 } },
        { { 1.30614985, -0.50005900, -0.61090743 },  { 0.86771498, 0.35831353, -0.34450273 },   { 0.46335514, -0.22144994, 0.85805707 },   { -0.72334087, -0.64097073, 0.25677717 },  { -0.31898103, -0.06120726, -0.94578263 } },
        { { -0.45065792, 1.41250466, 0.36198388 },   { 0.23983052, 0.74000615, 0.62838859 },    { 0.50604455, 0.48072805, -0.71611414 },   { -0.46720444, -0.51855621, -0.71611414 }, { -0.73341847, -0.25927811, 0.62838859 } },
        { { 1.41147988, 0.63464614, -0.88912239 },   { 0.49981625, 0.71662706, -0.48644566 },   { 0.84518078, -0.22144994, 0.48644566 },   { 0.27629163, -0.64097073, -0.71611414 } },
        { { -0.24942262, 0.51855621, 1.41357070 },   { 0.46720444, 0.51855621, 0.71611414 },    { -0.47966104, 0.83904158, -0.25677717 },  { -0.70318566, -0.51855621, -0.48644566 }, { 0.24367982, -0.83904158, 0.48644566 } },
        { { 1.17861514, -0.94637998, 0.21101091 },   { 0.49981625, -0.71662706, -0.48644566 },  { 0.72334087, 0.64097073, -0.25677717 },   { -0.27629163, 0.64097073, 0.71611414 },   { -0.49981625, -0.71662706, 0.48644566 } },
        { { -1.41147988, -0.63464614, 0.88912239 },  { -0.49981625, -0.71662706, 0.48644566 },  { -0.27629163, 0.64097073, 0.71611414 },   { -0.84518078, 0.22144994, -0.48644566 } },
        { { -0.03611239, 0.30343086, -1.75846962 },  { -0.46335514, 0.22144994, -0.85805707 },  { 0.72334087, 0.64097073, -0.25677717 },   { 0.49981625, -0.71662706, -0.48644566 } },
        { { -0.34969390, 1.74822388, -0.08376892 },  { -0.24367982, 0.83904158, -0.48644566 },  { -0.64803966, 0.25927811, 0.71611414 },   { 0.70318566, 0.51855621, 0.48644566 } },
        { { 0.95077422, -0.15394230, 1.18390222 },   { 0.70318566, 0.51855621, 0.48644566 },    { -0.64803966, 0.25927811, 0.71611414 },   { -0.62165616, -0.74000615, -0.25677717 }, { 0.72956917, -0.48072805, -0.48644566 } },
        { { -0.27926112, -0.23205624, 0.71306303 },  { -0.49981625, 0.71662706, 0.48644566 },   { -0.23360222, 0.45734895, -0.85805707 },  { 0.33528693, 0.87686974, 0.34450273 },    { -0.85140908, 0.45734895, -0.25677717 },  { 0.49981625, 0.71662706, -0.48644566 } },
        { { 0.32558723, -0.04147237, -1.49049231 },  { 0.73341847, 0.25927811, -0.62838859 },   { 0.34536453, -0.93807700, -0.02710869 },  { -0.86771498, -0.35831353, 0.34450273 },  { -0.47966104, 0.83904158, -0.25677717 } },
        { { 1.21498007, 0.91957979, -0.08654913 },   { 0.93678789, 0.06120726, 0.34450273 },    { 0.36789873, -0.35831353, -0.85805707 },  { -0.84518078, 0.22144994, -0.48644566 },  { -0.27629163, 0.64097073, 0.71611414 } },
        { { -0.21722981, 1.18515828, 0.93675258 },   { -0.02638350, 0.99928426, -0.02710869 },  { -0.99963249, -0.00000000, -0.02710869 }, { -0.03646110, -0.93807700, 0.34450273 },  { 0.93678789, 0.06120726, 0.34450273 } },
        { { -0.98207124, -1.05286701, 1.05479711 },  { -0.86771498, -0.35831353, 0.34450273 },  { 0.34536453, -0.93807700, -0.02710869 },  { 0.31898103, 0.06120726, 0.94578263 } },
        { { -1.15987517, -0.97324899, -0.19175585 }, { -0.99963249, -0.00000000, -0.02710869 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.94686549, -0.32048536, -0.02710869 },  { -0.05276701, -0.32048536, 0.94578263 } },
        { { -1.31404516, 0.75220298, 0.19175585 },   { -0.34536453, 0.93807700, 0.02710869 },   { -0.31898103, -0.06120726, -0.94578263 }, { 0.02638350, -0.99928426, 0.02710869 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.57656953, -0.56190557, 0.61990359 },   { 0.99963249, 0.00000000, 0.02710869 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.02638350, -0.99928426, 0.02710869 } },
        { { 0.48283239, 0.65906401, 1.28910893 },    { -0.36789873, 0.35831353, 0.85805707 },   { 0.24367982, -0.83904158, 0.48644566 },   { 0.64803966, -0.25927811, -0.71611414 },  { 0.03646110, 0.93807700, -0.34450273 } },
        { { 0.48090216, 1.43300448, 0.21101091 },    { 0.49981625, 0.71662706, -0.48644566 },   { -0.85140908, 0.45734895, -0.25677717 },  { -0.50604455, -0.48072805, 0.71611414 },  { 0.84518078, -0.22144994, 0.48644566 } }
    },
    ["截角二十面体"] = {
        { { 0.58373986, 0.35682209, 1.83353280 },    { 0.39524807, 0.00000000, 0.91857442 },    { 0.56771021, 0.32647736, 0.75572326 },    { 0.34492429, 0.65295472, 0.67429768 },    { -0.05032378, 0.65295472, 0.75572326 },   { -0.22278592, 0.32647736, 0.91857442 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.22539623, -0.41347642, 1.46879478 },   { 0.49542821, -0.36804511, 0.78682506 },   { 0.76807050, -0.40961287, 0.49222455 },   { 0.94053265, -0.08313550, 0.32937339 },   { 0.84035250, 0.28490961, 0.46112275 },    { 0.56771021, 0.32647736, 0.75572326 },   { 0.39524807, 0.00000000, 0.91857442 } },
        { { -0.43730931, 1.22005526, 1.48279903 },   { -0.05032378, 0.65295472, 0.75572326 },   { -0.31061883, 0.81316108, 0.49222455 },   { -0.64395216, 0.58569669, 0.49222455 },   { -0.58966844, 0.28490961, 0.75572326 },   { -0.22278592, 0.32647736, 0.91857442 } },
        { { -0.73480092, -1.10590383, 1.43769297 },  { -0.51097911, -0.40961287, 0.75572326 },  { -0.57167016, -0.67864501, 0.46112275 },  { -0.26547868, -0.90610940, 0.32937339 },  { 0.10140383, -0.86454164, 0.49222455 },   { 0.16209488, -0.59550950, 0.78682506 },  { -0.14409660, -0.36804511, 0.91857442 } },
        { { 0.58874083, -0.28355027, 1.85780804 },   { 0.39524807, 0.00000000, 0.91857442 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.14409660, -0.36804511, 0.91857442 },  { 0.16209488, -0.59550950, 0.78682506 },   { 0.49542821, -0.36804511, 0.78682506 } },
        { { -0.54507933, -0.41347642, 1.83353280 },  { -0.14409660, -0.36804511, 0.91857442 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.22278592, 0.32647736, 0.91857442 },   { -0.58966844, 0.28490961, 0.75572326 },   { -0.73376503, -0.08313550, 0.67429768 }, { -0.51097911, -0.40961287, 0.75572326 } },
        { { 1.90915476, 0.15474589, 0.40137085 },    { 0.94053265, -0.08313550, 0.32937339 },   { 0.98642907, -0.15039354, -0.06587468 },  { 0.93214535, 0.15039354, -0.32937339 },   { 0.83196521, 0.51843865, -0.19762403 },   { 0.78606878, 0.58569669, 0.19762403 },   { 0.84035250, 0.28490961, 0.46112275 } },
        { { 0.57237249, 1.70190213, 0.77835443 },    { 0.47987731, 0.81316108, 0.32937339 },    { 0.21958226, 0.97336743, 0.06587468 },    { -0.17566581, 0.97336743, 0.14730026 },   { -0.31061883, 0.81316108, 0.49222455 },   { -0.05032378, 0.65295472, 0.75572326 },  { 0.34492429, 0.65295472, 0.67429768 } },
        { { 1.61125344, -1.07050184, 0.36926334 },   { 0.70737946, -0.67864501, 0.19762403 },   { 0.84233247, -0.51843865, -0.14730026 },  { 0.98642907, -0.15039354, -0.06587468 },  { 0.94053265, -0.08313550, 0.32937339 },   { 0.76807050, -0.40961287, 0.49222455 } },
        { { -0.86692734, 1.62839274, 0.65321576 },   { -0.31061883, 0.81316108, 0.49222455 },   { -0.17566581, 0.97336743, 0.14730026 },   { -0.37404612, 0.90610940, -0.19762403 },  { -0.70737946, 0.67864501, -0.19762403 },  { -0.84233247, 0.51843865, 0.14730026 },  { -0.64395216, 0.58569669, 0.49222455 } },
        { { -1.69458076, -0.54225037, 0.84429131 },  { -0.93214535, -0.15039354, 0.32937339 },  { -0.83196521, -0.51843865, 0.19762403 },  { -0.57167016, -0.67864501, 0.46112275 },  { -0.51097911, -0.40961287, 0.75572326 },  { -0.73376503, -0.08313550, 0.67429768 } },
        { { -0.23011904, -1.89063448, 0.50101270 },  { -0.26547868, -0.90610940, 0.32937339 },  { -0.21958226, -0.97336743, -0.06587468 }, { 0.17566581, -0.97336743, -0.14730026 },  { 0.37404612, -0.90610940, 0.19762403 },   { 0.10140383, -0.86454164, 0.49222455 } },
        { { -1.40660745, -1.33367032, 0.26962149 },  { -0.83196521, -0.51843865, 0.19762403 },  { -0.78606878, -0.58569669, -0.19762403 }, { -0.47987731, -0.81316108, -0.32937339 }, { -0.21958226, -0.97336743, -0.06587468 }, { -0.26547868, -0.90610940, 0.32937339 }, { -0.57167016, -0.67864501, 0.46112275 } },
        { { 0.98777460, 1.22005526, 1.18921560 },    { 0.34492429, 0.65295472, 0.67429768 },    { 0.56771021, 0.32647736, 0.75572326 },    { 0.84035250, 0.28490961, 0.46112275 },    { 0.78606878, 0.58569669, 0.19762403 },    { 0.47987731, 0.81316108, 0.32937339 } },
        { { 1.24321470, -1.10590383, 1.03019935 },   { 0.76807050, -0.40961287, 0.49222455 },   { 0.49542821, -0.36804511, 0.78682506 },   { 0.16209488, -0.59550950, 0.78682506 },   { 0.10140383, -0.86454164, 0.49222455 },   { 0.37404612, -0.90610940, 0.19762403 },  { 0.70737946, -0.67864501, 0.19762403 } },
        { { -1.59505968, 0.15474589, 1.12327872 },   { -0.73376503, -0.08313550, 0.67429768 },  { -0.58966844, 0.28490961, 0.75572326 },   { -0.64395216, 0.58569669, 0.49222455 },   { -0.84233247, 0.51843865, 0.14730026 },   { -0.98642907, 0.15039354, 0.06587468 },  { -0.93214535, -0.15039354, 0.32937339 } },
        { { 1.69458076, 0.54225037, -0.84429131 },   { 0.93214535, 0.15039354, -0.32937339 },   { 0.73376503, 0.08313550, -0.67429768 },   { 0.51097911, 0.40961287, -0.75572326 },   { 0.57167016, 0.67864501, -0.46112275 },   { 0.83196521, 0.51843865, -0.19762403 } },
        { { 1.70362712, -0.75632005, -0.59628130 },  { 0.84233247, -0.51843865, -0.14730026 },  { 0.64395216, -0.58569669, -0.49222455 },  { 0.58966844, -0.28490961, -0.75572326 },  { 0.73376503, 0.08313550, -0.67429768 },   { 0.93214535, 0.15039354, -0.32937339 },  { 0.98642907, -0.15039354, -0.06587468 } },
        { { 0.23011904, 1.89063448, -0.50101270 },   { 0.26547868, 0.90610940, -0.32937339 },   { -0.10140383, 0.86454164, -0.49222455 },  { -0.37404612, 0.90610940, -0.19762403 },  { -0.17566581, 0.97336743, 0.14730026 },   { 0.21958226, 0.97336743, 0.06587468 } },
        { { -0.84919032, 1.60240036, -0.73559883 },  { -0.37404612, 0.90610940, -0.19762403 },  { -0.10140383, 0.86454164, -0.49222455 },  { -0.16209488, 0.59550950, -0.78682506 },  { -0.49542821, 0.36804511, -0.78682506 },  { -0.76807050, 0.40961287, -0.49222455 }, { -0.70737946, 0.67864501, -0.19762403 } },
        { { -1.90915476, -0.15474589, -0.40137085 }, { -0.94053265, 0.08313550, -0.32937339 },  { -0.84035250, -0.28490961, -0.46112275 }, { -0.78606878, -0.58569669, -0.19762403 }, { -0.83196521, -0.51843865, 0.19762403 },  { -0.93214535, -0.15039354, 0.32937339 }, { -0.98642907, 0.15039354, 0.06587468 } },
        { { -0.31207744, -1.86210849, -0.51485572 }, { -0.21958226, -0.97336743, -0.06587468 }, { -0.47987731, -0.81316108, -0.32937339 }, { -0.34492429, -0.65295472, -0.67429768 }, { 0.05032378, -0.65295472, -0.75572326 },  { 0.31061883, -0.81316108, -0.49222455 }, { 0.17566581, -0.97336743, -0.14730026 } },
        { { -1.48320281, -0.85201015, -0.97604066 }, { -0.84035250, -0.28490961, -0.46112275 }, { -0.56771021, -0.32647736, -0.75572326 }, { -0.34492429, -0.65295472, -0.67429768 }, { -0.47987731, -0.81316108, -0.32937339 }, { -0.78606878, -0.58569669, -0.19762403 } },
        { { 0.79422450, 1.78859909, -0.00612278 },   { 0.21958226, 0.97336743, 0.06587468 },    { 0.47987731, 0.81316108, 0.32937339 },    { 0.78606878, 0.58569669, 0.19762403 },    { 0.83196521, 0.51843865, -0.19762403 },   { 0.57167016, 0.67864501, -0.46112275 },  { 0.26547868, 0.90610940, -0.32937339 } },
        { { 1.39864099, -1.33367032, -0.30829147 },  { 0.84233247, -0.51843865, -0.14730026 },  { 0.70737946, -0.67864501, 0.19762403 },   { 0.37404612, -0.90610940, 0.19762403 },   { 0.17566581, -0.97336743, -0.14730026 },  { 0.31061883, -0.81316108, -0.49222455 }, { 0.64395216, -0.58569669, -0.49222455 } },
        { { -1.89030305, 0.54225037, -0.10576463 },  { -0.98642907, 0.15039354, 0.06587468 },   { -0.84233247, 0.51843865, 0.14730026 },   { -0.70737946, 0.67864501, -0.19762403 },  { -0.76807050, 0.40961287, -0.49222455 },  { -0.94053265, 0.08313550, -0.32937339 } },
        { { 1.13474777, 0.12856681, -1.58925606 },   { 0.73376503, 0.08313550, -0.67429768 },   { 0.58966844, -0.28490961, -0.75572326 },  { 0.22278592, -0.32647736, -0.91857442 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.14409660, 0.36804511, -0.91857442 },  { 0.51097911, 0.40961287, -0.75572326 } },
        { { -0.35558764, 0.87905977, -1.72605868 },  { -0.16209488, 0.59550950, -0.78682506 },  { 0.14409660, 0.36804511, -0.91857442 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.39524807, 0.00000000, -0.91857442 },  { -0.49542821, 0.36804511, -0.78682506 } },
        { { -0.53341608, -1.00977681, -1.58925606 }, { -0.34492429, -0.65295472, -0.67429768 }, { -0.56771021, -0.32647736, -0.75572326 }, { -0.39524807, 0.00000000, -0.91857442 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.22278592, -0.32647736, -0.91857442 }, { 0.05032378, -0.65295472, -0.75572326 } },
        { { 0.97665397, -0.85201015, -1.48279903 },  { 0.58966844, -0.28490961, -0.75572326 },  { 0.64395216, -0.58569669, -0.49222455 },  { 0.31061883, -0.81316108, -0.49222455 },  { 0.05032378, -0.65295472, -0.75572326 },  { 0.22278592, -0.32647736, -0.91857442 } },
        { { 0.73480092, 1.10590383, -1.43769297 },   { 0.51097911, 0.40961287, -0.75572326 },   { 0.14409660, 0.36804511, -0.91857442 },   { -0.16209488, 0.59550950, -0.78682506 },  { -0.10140383, 0.86454164, -0.49222455 },  { 0.26547868, 0.90610940, -0.32937339 },  { 0.57167016, 0.67864501, -0.46112275 } },
        { { -1.22539623, 0.41347642, -1.46879478 },  { -0.49542821, 0.36804511, -0.78682506 },  { -0.39524807, 0.00000000, -0.91857442 },  { -0.56771021, -0.32647736, -0.75572326 }, { -0.84035250, -0.28490961, -0.46112275 }, { -0.94053265, 0.08313550, -0.32937339 }, { -0.76807050, 0.40961287, -0.49222455 } }
    },
    ["大星形十二面体"] = {
        { { 1.15779014, 0.85065081, -0.55776352 },   { 0.66666667, 0.00000000, -0.74535599 },   { -0.74535599, 0.57735027, 0.33333333 },   { 0.87267800, -0.35682209, 0.33333333 },   { -0.33333333, 0.57735027, -0.74535599 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { -1.35241799, -0.57735027, -0.46132114 }, { -0.74535599, -0.57735027, 0.33333333 },  { 0.12732200, 0.93417236, -0.33333333 },   { 0.12732200, -0.93417236, -0.33333333 },  { -0.74535599, 0.57735027, 0.33333333 },  { 0.66666667, 0.00000000, -0.74535599 } },
        { { 1.17620900, -0.88255320, -0.46132114 },  { 0.87267800, -0.35682209, 0.33333333 },   { -0.87267800, -0.35682209, -0.33333333 }, { 0.74535599, 0.57735027, -0.33333333 },   { -0.12732200, -0.93417236, 0.33333333 }, { -0.33333333, 0.57735027, -0.74535599 } },
        { { 0.17620900, 1.45990347, -0.46132114 },   { -0.12732200, 0.93417236, 0.33333333 },   { 0.74535599, -0.57735027, -0.33333333 },  { -0.87267800, 0.35682209, -0.33333333 },  { 0.87267800, 0.35682209, 0.33333333 },   { -0.33333333, -0.57735027, -0.74535599 } },
        { { 1.15779014, -0.85065081, -0.55776352 },  { 0.66666667, 0.00000000, -0.74535599 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.33333333, -0.57735027, -0.74535599 }, { 0.87267800, 0.35682209, 0.33333333 },   { -0.74535599, -0.57735027, 0.33333333 } },
        { { -1.31558028, -0.57735027, -0.55776352 }, { -0.33333333, -0.57735027, -0.74535599 }, { 0.00000000, 0.00000000, 1.00000000 },    { -0.33333333, 0.57735027, -0.74535599 },  { -0.12732200, -0.93417236, 0.33333333 }, { -0.12732200, 0.93417236, 0.33333333 } },
        { { 1.10956895, 0.93417236, -0.52092581 },   { 0.12732200, 0.93417236, -0.33333333 },   { 0.33333333, -0.57735027, 0.74535599 },   { -0.00000000, -0.00000000, -1.00000000 }, { 0.33333333, 0.57735027, 0.74535599 },   { 0.12732200, -0.93417236, -0.33333333 } },
        { { -1.36380147, 0.49382872, -0.52092581 },  { -0.87267800, -0.35682209, -0.33333333 }, { 0.33333333, 0.57735027, 0.74535599 },    { -0.00000000, -0.00000000, -1.00000000 }, { -0.66666667, 0.00000000, 0.74535599 },  { 0.74535599, 0.57735027, -0.33333333 } },
        { { 0.25423252, -1.42800108, -0.52092581 },  { 0.74535599, -0.57735027, -0.33333333 },  { -0.66666667, 0.00000000, 0.74535599 },   { -0.00000000, -0.00000000, -1.00000000 }, { 0.33333333, -0.57735027, 0.74535599 },  { -0.87267800, 0.35682209, -0.33333333 } },
        { { -0.17620900, 1.45990347, 0.46132114 },   { 0.12732200, 0.93417236, -0.33333333 },   { -0.74535599, -0.57735027, 0.33333333 },  { 0.87267800, 0.35682209, 0.33333333 },    { -0.87267800, 0.35682209, -0.33333333 }, { 0.33333333, -0.57735027, 0.74535599 } },
        { { -0.17620900, -1.45990347, 0.46132114 },  { 0.12732200, -0.93417236, -0.33333333 },  { 0.33333333, 0.57735027, 0.74535599 },    { -0.87267800, -0.35682209, -0.33333333 }, { 0.87267800, -0.35682209, 0.33333333 },  { -0.74535599, 0.57735027, 0.33333333 } },
        { { 1.35241799, 0.57735027, 0.46132114 },    { 0.74535599, 0.57735027, -0.33333333 },   { -0.66666667, 0.00000000, 0.74535599 },   { 0.74535599, -0.57735027, -0.33333333 },  { -0.12732200, 0.93417236, 0.33333333 },  { -0.12732200, -0.93417236, 0.33333333 } }
    },
    ["立方半八面体"] = {
        { { 0.86602540, 1.00000000, 0.50000000 },    { 0.86602540, 0.00000000, 0.50000000 },    { 0.86602540, 0.00000000, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },  { -0.86602540, 0.00000000, -0.50000000 }, { -0.86602540, 0.00000000, 0.50000000 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.04875479, -0.48316325, -0.81649658 },  { 0.57735027, -0.81649658, 0.00000000 },   { -0.28867513, -0.81649658, -0.50000000 }, { -0.86602540, 0.00000000, -0.50000000 }, { -0.57735027, 0.81649658, 0.00000000 },  { 0.28867513, 0.81649658, 0.50000000 },  { 0.86602540, 0.00000000, 0.50000000 } },
        { { -1.68252198, -0.57735027, -0.50000000 }, { -0.86602540, 0.00000000, -0.50000000 },  { -0.28867513, -0.81649658, -0.50000000 }, { -0.28867513, -0.81649658, 0.50000000 }, { -0.86602540, 0.00000000, 0.50000000 } },
        { { -0.98559856, 1.39384685, 0.70710678 },   { -0.57735027, 0.81649658, 0.00000000 },   { -0.86602540, 0.00000000, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.28867513, 0.81649658, 0.50000000 } },
        { { 0.65413391, -1.14982991, -0.50000000 },  { -0.28867513, -0.81649658, -0.50000000 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.28867513, 0.81649658, -0.50000000 },  { 0.28867513, 0.81649658, 0.50000000 },   { 0.00000000, 0.00000000, 1.00000000 },  { -0.28867513, -0.81649658, 0.50000000 } },
        { { 0.04952882, -0.57735027, 0.50000000 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.28867513, 0.81649658, 0.50000000 },    { 0.28867513, 0.81649658, -0.50000000 },  { 0.86602540, 0.00000000, -0.50000000 } },
        { { 1.27427369, -0.57735027, 1.20710678 },   { 0.86602540, 0.00000000, 0.50000000 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.28867513, -0.81649658, 0.50000000 }, { 0.57735027, -0.81649658, 0.00000000 } },
        { { -0.69692343, -0.23914631, 0.20710678 },  { -0.28867513, -0.81649658, -0.50000000 }, { 0.57735027, -0.81649658, 0.00000000 },   { 0.86602540, 0.00000000, -0.50000000 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { 0.18272939, -0.48316325, 1.31649658 },   { -0.28867513, -0.81649658, 0.50000000 },  { 0.57735027, -0.81649658, 0.00000000 },   { 0.86602540, 0.00000000, -0.50000000 },  { 0.28867513, 0.81649658, -0.50000000 },  { -0.57735027, 0.81649658, 0.00000000 }, { -0.86602540, 0.00000000, 0.50000000 } },
        { { -0.11957316, 1.39384685, -1.20710678 },  { 0.28867513, 0.81649658, -0.50000000 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.86602540, 0.00000000, -0.50000000 }, { -0.57735027, 0.81649658, 0.00000000 } }
    },
    ["大星形截角十二面体"] = {
        { { 1.38745706, 0.85065081, 0.18502981 },    { 0.98769219, 0.00000000, -0.15641016 },   { -0.25307695, 0.76039797, -0.59811953 },  { -0.47393164, 0.29044618, 0.83128203 },  { 0.90333321, -0.17950561, 0.38957266 },   { 0.27299141, 0.58089236, -0.76683750 },   { -0.71470078, 0.58089236, 0.38957266 },  { 0.52606836, -0.17950561, 0.83128203 },   { 0.74692305, 0.29044618, -0.59811953 },   { -0.63034180, 0.76039797, -0.15641016 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.01177269, -1.20568091, -1.10863650 },  { -0.18312820, -0.97056681, -0.15641016 }, { -0.70029055, 0.38967444, -0.59811953 },  { 0.79015375, 0.51956592, -0.32512813 },  { 0.38617086, -0.92095267, -0.05213672 },  { -0.85459828, -0.16055470, -0.49384610 }, { 0.31622211, 0.81001211, -0.49384610 },  { 0.83338446, -0.55022914, -0.05213672 },  { -0.65705984, -0.68012062, -0.32512813 }, { -0.25307695, 0.76039797, -0.59811953 },  { 0.98769219, 0.00000000, -0.15641016 } },
        { { 0.53288572, 0.54864507, -1.54020305 },   { 0.74692305, 0.29044618, -0.59811953 },   { -0.42389735, -0.68012062, -0.59811953 }, { -0.63034180, 0.76039797, -0.15641016 } },
        { { -1.09315024, -1.20568091, 0.18502981 },  { -0.18312820, -0.97056681, -0.15641016 }, { 0.00000000, 0.00000000, 1.00000000 },    { -0.63034180, 0.76039797, -0.15641016 }, { -0.42389735, -0.68012062, -0.59811953 }, { 0.07885476, -0.55022914, 0.83128203 },   { -0.43830758, 0.81001211, 0.38957266 },  { -0.62143578, -0.16055470, -0.76683750 }, { 0.00890601, -0.92095267, 0.38957266 },   { -0.19753844, 0.51956592, 0.83128203 },   { -0.70029055, 0.38967444, -0.59811953 } },
        { { 0.78121707, -1.31107436, 0.59469643 },   { 0.83338446, -0.55022914, -0.05213672 },  { 0.09536742, 0.34006031, 0.93555547 },    { -0.93895727, -0.34006031, 0.05213672 }, { 0.43830758, -0.81001211, -0.38957266 },  { 0.62143578, 0.16055470, 0.76683750 },    { -0.86900852, 0.03066322, 0.49384610 },  { -0.13099148, -0.85962624, -0.49384610 }, { 0.90333321, -0.17950561, 0.38957266 },   { -0.47393164, 0.29044618, 0.83128203 },   { -0.65705984, -0.68012062, -0.32512813 } },
        { { 1.34256640, 0.75783489, 0.76184366 },    { 0.93895727, 0.34006031, -0.05213672 },   { -0.43830758, 0.81001211, 0.38957266 },   { 0.07885476, -0.55022914, 0.83128203 } },
        { { -1.20006491, 0.26174098, 1.20355304 },   { -0.71470078, 0.58089236, 0.38957266 },   { -0.50825633, -0.85962624, -0.05213672 }, { 0.52606836, -0.17950561, 0.83128203 } },
        { { 0.76623146, -1.01075827, 1.03640581 },   { 0.00890601, -0.92095267, 0.38957266 },   { 0.86900852, -0.03066322, -0.49384610 },  { 0.13099148, 0.85962624, 0.49384610 },   { -0.27299141, -0.58089236, 0.76683750 },  { 0.71470078, -0.58089236, -0.38957266 },  { 0.50825633, 0.85962624, 0.05213672 },   { -0.35184617, -0.03066322, 0.93555547 },  { 0.38617086, -0.92095267, -0.05213672 },  { 0.79015375, 0.51956592, -0.32512813 },   { -0.19753844, 0.51956592, 0.83128203 } },
        { { 0.70956731, -1.31107436, 0.67858544 },   { 0.07885476, -0.55022914, 0.83128203 },   { -0.42389735, -0.68012062, -0.59811953 }, { 0.74692305, 0.29044618, -0.59811953 },  { 0.52606836, -0.17950561, 0.83128203 },   { -0.50825633, -0.85962624, -0.05213672 }, { 0.35184617, 0.03066322, -0.93555547 },  { 0.85459828, 0.16055470, 0.49384610 },    { -0.31622211, -0.81001211, 0.49384610 },  { -0.09536742, -0.34006031, -0.93555547 }, { 0.93895727, 0.34006031, -0.05213672 } },
        { { -1.48531082, 0.60029051, -0.34114950 },  { -0.85459828, -0.16055470, -0.49384610 }, { -0.35184617, -0.03066322, 0.93555547 },  { 0.50825633, 0.85962624, 0.05213672 },   { -0.52606836, 0.17950561, -0.83128203 },  { -0.74692305, -0.29044618, 0.59811953 },  { 0.42389735, 0.68012062, 0.59811953 },   { -0.07885476, 0.55022914, -0.83128203 },  { -0.93895727, -0.34006031, 0.05213672 },  { 0.09536742, 0.34006031, 0.93555547 },    { 0.31622211, 0.81001211, -0.49384610 } },
        { { -1.62633396, 0.12046881, -0.15298706 },  { -0.86900852, 0.03066322, 0.49384610 },   { -0.00890601, 0.92095267, -0.38957266 },  { 0.19753844, -0.51956592, -0.83128203 }, { -0.79015375, -0.51956592, 0.32512813 },  { -0.38617086, 0.92095267, 0.05213672 },   { 0.35184617, 0.03066322, -0.93555547 },  { -0.50825633, -0.85962624, -0.05213672 }, { -0.71470078, 0.58089236, 0.38957266 },   { 0.27299141, 0.58089236, -0.76683750 },   { -0.13099148, -0.85962624, -0.49384610 } },
        { { 1.04763901, -0.80525989, -1.10055125 },  { 0.86900852, -0.03066322, -0.49384610 },  { 0.00890601, -0.92095267, 0.38957266 },   { -0.62143578, -0.16055470, -0.76683750 } },
        { { -1.18331275, -1.22778668, 0.22251930 },  { -0.31622211, -0.81001211, 0.49384610 },  { -0.83338446, 0.55022914, 0.05213672 },   { -0.09536742, -0.34006031, -0.93555547 } },
        { { 0.18512746, 1.69554934, -0.21919007 },   { -0.38617086, 0.92095267, 0.05213672 },   { 0.85459828, 0.16055470, 0.49384610 },    { 0.35184617, 0.03066322, -0.93555547 } },
        { { -0.56926840, 0.60029051, -1.41367065 },  { -0.62143578, -0.16055470, -0.76683750 }, { -0.43830758, 0.81001211, 0.38957266 },   { 0.93895727, 0.34006031, -0.05213672 },  { -0.09536742, -0.34006031, -0.93555547 }, { -0.83338446, 0.55022914, 0.05213672 },   { 0.65705984, 0.68012062, 0.32512813 },   { 0.47393164, -0.29044618, -0.83128203 },  { -0.90333321, 0.17950561, -0.38957266 },  { 0.13099148, 0.85962624, 0.49384610 },    { 0.86900852, -0.03066322, -0.49384610 } },
        { { 1.33391938, 0.91523473, 0.25667957 },    { 0.42389735, 0.68012062, 0.59811953 },    { 0.63034180, -0.76039797, 0.15641016 },   { 0.00000000, 0.00000000, -1.00000000 },  { 0.18312820, 0.97056681, 0.15641016 },    { 0.70029055, -0.38967444, 0.59811953 },   { 0.19753844, -0.51956592, -0.83128203 }, { -0.00890601, 0.92095267, -0.38957266 },  { 0.62143578, 0.16055470, 0.76683750 },    { 0.43830758, -0.81001211, -0.38957266 },  { -0.07885476, 0.55022914, -0.83128203 } },
        { { 1.21704310, -1.01859686, 0.66217110 },   { 0.25307695, -0.76039797, 0.59811953 },   { 0.47393164, -0.29044618, -0.83128203 },  { 0.65705984, 0.68012062, 0.32512813 } },
        { { 0.27253132, -1.51469077, -0.76723046 },  { 0.19753844, -0.51956592, -0.83128203 },  { 0.70029055, -0.38967444, 0.59811953 },   { -0.79015375, -0.51956592, 0.32512813 } },
        { { 0.07416677, -1.14109699, -1.17272200 },  { 0.47393164, -0.29044618, -0.83128203 },  { 0.25307695, -0.76039797, 0.59811953 },   { -0.98769219, 0.00000000, 0.15641016 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.63034180, -0.76039797, 0.15641016 },   { -0.74692305, -0.29044618, 0.59811953 }, { -0.52606836, 0.17950561, -0.83128203 },  { 0.71470078, -0.58089236, -0.38957266 },  { -0.27299141, -0.58089236, 0.76683750 },  { -0.90333321, 0.17950561, -0.38957266 } },
        { { 0.46215895, 0.91523473, 1.27735447 },    { 0.65705984, 0.68012062, 0.32512813 },    { -0.83338446, 0.55022914, 0.05213672 },   { -0.31622211, -0.81001211, 0.49384610 }, { 0.85459828, 0.16055470, 0.49384610 },    { -0.38617086, 0.92095267, 0.05213672 },   { -0.79015375, -0.51956592, 0.32512813 }, { 0.70029055, -0.38967444, 0.59811953 },   { 0.18312820, 0.97056681, 0.15641016 },    { -0.98769219, 0.00000000, 0.15641016 },   { 0.25307695, -0.76039797, 0.59811953 } },
        { { -0.37722880, 1.64654027, -0.32219186 },  { 0.18312820, 0.97056681, 0.15641016 },    { 0.00000000, 0.00000000, -1.00000000 },   { -0.98769219, 0.00000000, 0.15641016 } },
        { { 1.54804920, -0.67597347, 0.32219186 },   { 0.98769219, 0.00000000, -0.15641016 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.18312820, -0.97056681, -0.15641016 } },
        { { -1.62102599, -0.42192173, -0.38917969 }, { -0.65705984, -0.68012062, -0.32512813 }, { -0.47393164, 0.29044618, 0.83128203 },   { -0.25307695, 0.76039797, -0.59811953 } },
        { { -0.27253132, 1.51469077, 0.76723046 },   { -0.19753844, 0.51956592, 0.83128203 },   { 0.79015375, 0.51956592, -0.32512813 },   { -0.70029055, 0.38967444, -0.59811953 } },
        { { 1.18331275, 1.22778668, -0.22251930 },   { 0.31622211, 0.81001211, -0.49384610 },   { 0.09536742, 0.34006031, 0.93555547 },    { 0.83338446, -0.55022914, -0.05213672 } },
        { { 0.59705470, -1.17877762, -1.10055125 },  { -0.13099148, -0.85962624, -0.49384610 }, { 0.27299141, 0.58089236, -0.76683750 },   { 0.90333321, -0.17950561, 0.38957266 } },
        { { -0.92314449, -0.80525989, 1.20688226 },  { -0.35184617, -0.03066322, 0.93555547 },  { -0.85459828, -0.16055470, -0.49384610 }, { 0.38617086, -0.92095267, -0.05213672 } },
        { { -0.48246390, 0.13245456, -1.64526241 },  { -0.07885476, 0.55022914, -0.83128203 },  { 0.43830758, -0.81001211, -0.38957266 },  { -0.93895727, -0.34006031, 0.05213672 } },
        { { 0.44280529, 0.93515137, 1.37354266 },    { 0.62143578, 0.16055470, 0.76683750 },    { -0.00890601, 0.92095267, -0.38957266 },  { -0.86900852, 0.03066322, 0.49384610 } },
        { { -1.63137939, 0.49865699, 0.21713250 },   { -0.90333321, 0.17950561, -0.38957266 },  { -0.27299141, -0.58089236, 0.76683750 },  { 0.13099148, 0.85962624, 0.49384610 } },
        { { 1.20006491, -0.26174098, -1.20355304 },  { 0.71470078, -0.58089236, -0.38957266 },  { -0.52606836, 0.17950561, -0.83128203 },  { 0.50825633, 0.85962624, 0.05213672 } },
        { { -0.53288572, -0.54864507, 1.54020305 },  { -0.74692305, -0.29044618, 0.59811953 },  { 0.63034180, -0.76039797, 0.15641016 },   { 0.42389735, 0.68012062, 0.59811953 } }
    },
    ["扭棱二十面化截半大十二面体"] = {
        { { 1.22044357, 0.28584514, 1.46505301 },    { 0.79526050, 0.00000000, 0.60626787 },    { 0.30016220, 0.73643868, 0.60626787 },    { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.32472770, -0.68144436, 1.65588529 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.50092369, -0.61766878, 0.60626787 },  { -0.01525106, -0.99940908, -0.03080410 }, { 0.78583483, -0.61766878, -0.03080410 },  { 0.79526050, 0.00000000, 0.60626787 } },
        { { -0.31425555, -0.34480896, 0.11549436 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.30016220, 0.73643868, 0.60626787 },    { 0.51999900, -0.08813501, 0.84960771 },   { -0.13586662, 0.50961456, 0.84960771 },   { 0.70550944, 0.36700913, 0.60626787 } },
        { { 0.24528176, 0.44980545, 1.85878514 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.70550944, 0.36700913, 0.60626787 },    { -0.07357646, 0.79184959, 0.60626787 } },
        { { -0.32395652, 0.39691342, 1.85878514 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.07357646, 0.79184959, 0.60626787 },   { -0.76105067, 0.23074045, 0.60626787 } },
        { { -0.48982930, -0.15018438, 1.85878514 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.76105067, 0.23074045, 0.60626787 },   { -0.50092369, -0.61766878, 0.60626787 } },
        { { 1.77518617, -0.15018438, 0.73737982 },   { 0.79526050, 0.00000000, 0.60626787 },    { 0.78583483, -0.61766878, -0.03080410 },  { 0.94354146, 0.23074045, -0.23767280 } },
        { { -0.19052360, 0.02688787, 0.44041630 },   { 0.79526050, 0.00000000, 0.60626787 },    { 0.94354146, 0.23074045, -0.23767280 },   { 0.83273552, -0.45939168, 0.30904828 },   { 0.86374234, 0.42652511, 0.26837566 },    { 0.92437819, -0.31678625, -0.21253574 } },
        { { 1.78369122, 0.09281905, 0.72622348 },    { 0.79526050, 0.00000000, 0.60626787 },    { 0.92437819, -0.31678625, -0.21253574 },  { 0.82691013, 0.55592111, -0.08468385 } },
        { { 0.75918798, 1.61672612, 0.72622348 },    { 0.30016220, 0.73643868, 0.60626787 },    { 0.82691013, 0.55592111, -0.08468385 },   { 0.05554122, 0.97557354, -0.21253574 } },
        { { -0.19552309, 1.51902103, 0.98291220 },   { 0.30016220, 0.73643868, 0.60626787 },    { 0.05554122, 0.97557354, -0.21253574 },   { -0.71513052, 0.57584032, -0.39622755 },  { -0.94681087, 0.08965674, 0.30904828 },   { -0.31932547, 0.18891198, 0.92862452 } },
        { { 0.49455918, 1.06139992, 1.53180015 },    { 0.30016220, 0.73643868, 0.60626787 },    { -0.31932547, 0.18891198, 0.92862452 },   { 0.51999900, -0.08813501, 0.84960771 } },
        { { 1.01109155, 0.59063732, 1.53180015 },    { 0.70550944, 0.36700913, 0.60626787 },    { -0.13586662, 0.50961456, 0.84960771 },   { 0.21764530, -0.30047798, 0.92862452 } },
        { { 1.38704983, 0.21452219, 1.32198460 },    { 0.70550944, 0.36700913, 0.60626787 },    { 0.21764530, -0.30047798, 0.92862452 },   { 0.83273552, -0.45939168, 0.30904828 } },
        { { 0.40516454, 1.66977999, 0.59953904 },    { -0.07357646, 0.79184959, 0.60626787 },   { 0.70550944, 0.36700913, 0.60626787 },    { 0.94354146, 0.23074045, -0.23767280 },   { 0.31156744, 0.57136223, -0.75925683 },   { -0.31704601, 0.91814676, -0.23767280 } },
        { { -0.55014494, 1.63071838, 0.86929189 },   { -0.07357646, 0.79184959, 0.60626787 },   { -0.31704601, 0.91814676, -0.23767280 },  { -0.83718733, 0.45122780, 0.30904828 } },
        { { 0.42210883, 0.00926724, 0.22962354 },    { -0.07357646, 0.79184959, 0.60626787 },   { -0.83718733, 0.45122780, 0.30904828 },   { -0.15810390, 0.98244622, 0.09900796 },   { -0.49327310, 0.46353855, 0.73607993 },   { -0.63004138, 0.77193038, -0.08468385 } },
        { { -1.74683477, 0.25762832, 0.44041630 },   { -0.76105067, 0.23074045, 0.60626787 },   { -0.63004138, 0.77193038, -0.08468385 },  { -0.52186204, 0.27071023, -0.80893509 },  { -0.58601283, -0.58025079, -0.56559525 }, { -0.73383953, -0.60495347, 0.30904828 } },
        { { -1.40282871, -0.04470555, 1.32198460 },  { -0.76105067, 0.23074045, 0.60626787 },   { -0.73383953, -0.60495347, 0.30904828 },  { -0.15855816, -0.33543375, 0.92862452 } },
        { { -1.18679957, -0.74928884, 1.32198460 },  { -0.50092369, -0.61766878, 0.60626787 },  { -0.31932547, 0.18891198, 0.92862452 },   { -0.94681087, 0.08965674, 0.30904828 } },
        { { -1.36309961, -1.05064806, 0.86929189 },  { -0.50092369, -0.61766878, 0.60626787 },  { -0.94681087, 0.08965674, 0.30904828 },   { -0.77353702, -0.58749648, -0.23767280 } },
        { { -1.00151913, -1.47336374, 0.73737982 },  { -0.50092369, -0.61766878, 0.60626787 },  { -0.77353702, -0.58749648, -0.23767280 }, { -0.01525106, -0.99940908, -0.03080410 } },
        { { 1.19359792, -1.47336374, -0.34941892 },  { 0.78583483, -0.61766878, -0.03080410 },  { -0.01525106, -0.99940908, -0.03080410 }, { 0.27995885, -0.58749648, -0.75925683 } },
        { { 0.29014955, 0.16491357, 0.34584024 },    { 0.78583483, -0.61766878, -0.03080410 },  { 0.27995885, -0.58749648, -0.75925683 },  { 0.34746015, -0.93613968, 0.05398100 },   { 0.74411673, -0.40219544, -0.53341271 },  { 0.03481160, -0.91749217, -0.39622755 } },
        { { 1.30239923, -1.32690498, -0.51053866 },  { 0.78583483, -0.61766878, -0.03080410 },  { 0.03481160, -0.91749217, -0.39622755 },  { 0.51020704, -0.29208356, -0.80893509 } },
        { { 1.62874037, 0.42870192, -0.93861054 },   { 0.94354146, 0.23074045, -0.23767280 },   { 0.51020704, -0.29208356, -0.80893509 },  { 0.31156744, 0.57136223, -0.75925683 } },
        { { 1.88241527, -0.41326767, 0.05738327 },   { 0.92437819, -0.31678625, -0.21253574 },  { 0.86374234, 0.42652511, 0.26837566 },    { 0.68012351, -0.35830932, 0.63956739 } },
        { { 1.68202282, -0.94217948, -0.02583299 },  { 0.92437819, -0.31678625, -0.21253574 },  { 0.68012351, -0.35830932, 0.63956739 },   { 0.34746015, -0.93613968, 0.05398100 } },
        { { 1.41778087, 0.73708536, -0.87084623 },   { 0.82691013, 0.55592111, -0.08468385 },   { 0.92437819, -0.31678625, -0.21253574 },  { 0.27995885, -0.58749648, -0.75925683 },  { -0.21578226, 0.11790275, -0.96929715 },  { 0.12225222, 0.82457368, -0.55238812 } },
        { { 1.24909789, 1.45445778, -0.20463946 },   { 0.82691013, 0.55592111, -0.08468385 },   { 0.12225222, 0.82457368, -0.55238812 },   { 0.13854335, 0.93445503, 0.32802369 } },
        { { -0.42319977, 0.09764314, -0.20580691 },  { 0.05554122, 0.97557354, -0.21253574 },   { 0.82691013, 0.55592111, -0.08468385 },   { 0.13854335, 0.93445503, 0.32802369 },    { 0.48097529, 0.74162671, -0.46760303 },   { 0.61527556, 0.67509556, 0.40704050 } },
        { { 0.60849471, 1.80296895, -0.31081735 },   { 0.05554122, 0.97557354, -0.21253574 },   { 0.61527556, 0.67509556, 0.40704050 },    { 0.75378793, 0.48099554, -0.44771312 } },
        { { 0.36799738, 1.70567661, -0.82025333 },   { 0.05554122, 0.97557354, -0.21253574 },   { 0.75378793, 0.48099554, -0.44771312 },   { -0.00433105, 0.42443591, -0.90544763 } },
        { { -0.20215627, 1.74249015, -0.80026945 },  { 0.05554122, 0.97557354, -0.21253574 },   { -0.00433105, 0.42443591, -0.90544763 },  { -0.71513052, 0.57584032, -0.39622755 } },
        { { 0.27154527, 0.37007623, 0.14246215 },    { -0.31932547, 0.18891198, 0.92862452 },   { -0.50092369, -0.61766878, 0.60626787 },  { -0.76105067, 0.23074045, 0.60626787 },   { -0.15855816, -0.33543375, 0.92862452 },  { -0.87328454, -0.26775388, 0.40704050 } },
        { { -0.83994007, -0.09800739, 1.73276239 },  { -0.31932547, 0.18891198, 0.92862452 },   { -0.87328454, -0.26775388, 0.40704050 },  { -0.14867823, -0.66036439, 0.73607993 } },
        { { 0.89686781, -0.67129867, 1.56925349 },   { 0.51999900, -0.08813501, 0.84960771 },   { -0.14867823, -0.66036439, 0.73607993 },  { 0.59962723, -0.75393746, 0.26837566 } },
        { { -0.01115361, 1.35078591, 1.37579915 },   { -0.13586662, 0.50961456, 0.84960771 },   { 0.61527556, 0.67509556, 0.40704050 },    { -0.15810390, 0.98244622, 0.09900796 } },
        { { -0.37322544, -0.48164222, 1.71478690 },  { 0.21764530, -0.30047798, 0.92862452 },   { -0.13586662, 0.50961456, 0.84960771 },   { -0.83718733, 0.45122780, 0.30904828 },   { -0.91711545, -0.39494974, 0.05398100 },  { -0.26519303, -0.85952946, 0.43690017 } },
        { { -0.10708239, 0.38096638, 0.27273924 },   { 0.21764530, -0.30047798, 0.92862452 },   { 0.59962723, -0.75393746, 0.26837566 },   { -0.14867823, -0.66036439, 0.73607993 },  { 0.68012351, -0.35830932, 0.63956739 },   { 0.08739958, -0.94061776, 0.32802369 } },
        { { 1.32842080, -1.24197404, -0.06759605 },  { 0.83273552, -0.45939168, 0.30904828 },   { 0.08739958, -0.94061776, 0.32802369 },   { -0.32942492, -0.83128345, -0.44771312 }, { 0.15829930, -0.28248506, -0.94612025 },  { 0.87655395, -0.05264330, -0.47841598 } },
        { { -0.52173074, 1.60136741, -0.93861054 },  { -0.31704601, 0.91814676, -0.23767280 },  { 0.31156744, 0.57136223, -0.75925683 },   { -0.52186204, 0.27071023, -0.80893509 } },
        { { -0.75142147, 1.53314084, -0.89577632 },  { -0.31704601, 0.91814676, -0.23767280 },  { -0.00433105, 0.42443591, -0.90544763 },  { -0.79772851, 0.24186068, -0.55238812 } },
        { { -1.82774604, 0.56694892, 0.23554955 },   { -0.83718733, 0.45122780, 0.30904828 },   { -0.79772851, 0.24186068, -0.55238812 },  { -0.91711545, -0.39494974, 0.05398100 } },
        { { -0.25509853, 0.27297692, 0.30231945 },   { -0.73383953, -0.60495347, 0.30904828 },  { -0.01525106, -0.99940908, -0.03080410 }, { -0.77353702, -0.58749648, -0.23767280 }, { -0.26519303, -0.85952946, 0.43690017 },  { -0.32942492, -0.83128345, -0.44771312 } },
        { { -1.91209651, 0.23118012, 0.08951520 },   { -0.94681087, 0.08965674, 0.30904828 },   { -0.71513052, 0.57584032, -0.39622755 },  { -0.82497749, -0.30088253, -0.47841598 } },
        { { 0.07741061, -0.99498860, -1.64971985 },  { 0.27995885, -0.58749648, -0.75925683 },  { -0.58601283, -0.58025079, -0.56559525 }, { -0.21578226, 0.11790275, -0.96929715 } },
        { { 0.83417417, 0.66305528, -1.60688563 },   { 0.31156744, 0.57136223, -0.75925683 },   { 0.87655395, -0.05264330, -0.47841598 },  { 0.15829930, -0.28248506, -0.94612025 } },
        { { 1.72591826, 0.85950440, 0.00535164 },    { 0.86374234, 0.42652511, 0.26837566 },    { 0.87655395, -0.05264330, -0.47841598 },  { 0.48097529, 0.74162671, -0.46760303 } },
        { { -0.13128084, -1.81407007, 0.06070982 },  { 0.34746015, -0.93613968, 0.05398100 },   { -0.14867823, -0.66036439, 0.73607993 },  { -0.87328454, -0.26775388, 0.40704050 },  { -0.82497749, -0.30088253, -0.47841598 }, { -0.07051577, -0.71396767, -0.69661875 } },
        { { 1.39769398, 0.54790137, -1.20988674 },   { 0.75378793, 0.48099554, -0.44771312 },   { 0.74411673, -0.40219544, -0.53341271 },  { 0.16102617, 0.09357307, -0.98250428 } },
        { { -1.74256807, -0.00419867, 0.82523280 },  { -0.87328454, -0.26775388, 0.40704050 },  { -0.49327310, 0.46353855, 0.73607993 },   { -0.87302569, 0.48322723, -0.06570844 } },
        { { -1.87425575, -0.38635198, -0.23551602 }, { -0.91711545, -0.39494974, 0.05398100 },  { -0.87302569, 0.48322723, -0.06570844 },  { -0.67579246, -0.06612659, -0.73411976 } },
        { { 1.54140477, 0.50162325, 1.04403817 },    { 0.79526050, 0.00000000, 0.60626787 },    { 0.82691013, 0.55592111, -0.08468385 },   { 0.30016220, 0.73643868, 0.60626787 } },
        { { -0.64208051, 1.48838408, 1.04403817 },   { -0.07357646, 0.79184959, 0.60626787 },   { -0.63004138, 0.77193038, -0.08468385 },  { -0.76105067, 0.23074045, 0.60626787 } },
        { { 1.65511836, -0.88122399, -0.44899639 },  { 0.78583483, -0.61766878, -0.03080410 },  { 0.51020704, -0.29208356, -0.80893509 },  { 0.94354146, 0.23074045, -0.23767280 } },
        { { -0.29914374, -0.02828919, 1.90454273 },  { -0.31932547, 0.18891198, 0.92862452 },   { -0.14867823, -0.66036439, 0.73607993 },  { 0.51999900, -0.08813501, 0.84960771 } },
        { { 0.90791440, 0.33749537, 1.66714084 },    { 0.51999900, -0.08813501, 0.84960771 },   { 0.61527556, 0.67509556, 0.40704050 },    { -0.13586662, 0.50961456, 0.84960771 } },
        { { 0.65926931, -0.96051402, 1.53634211 },   { 0.21764530, -0.30047798, 0.92862452 },   { 0.08739958, -0.94061776, 0.32802369 },   { 0.83273552, -0.45939168, 0.30904828 } },
        { { -1.07469064, 1.54353999, -0.42437556 },  { -0.31704601, 0.91814676, -0.23767280 },  { -0.79772851, 0.24186068, -0.55238812 },  { -0.83718733, 0.45122780, 0.30904828 } },
        { { -0.87550729, 1.30578413, 1.11623701 },   { -0.49327310, 0.46353855, 0.73607993 },   { 0.13854335, 0.93445503, 0.32802369 },    { -0.63004138, 0.77193038, -0.08468385 } },
        { { -1.10422682, -1.42819798, -0.67712919 }, { -0.58601283, -0.58025079, -0.56559525 }, { -0.01525106, -0.99940908, -0.03080410 }, { -0.73383953, -0.60495347, 0.30904828 } },
        { { -1.04629568, -1.33505654, 0.91676587 },  { -0.73383953, -0.60495347, 0.30904828 },  { 0.08739958, -0.94061776, 0.32802369 },   { -0.15855816, -0.33543375, 0.92862452 } },
        { { -1.92419015, -0.00970030, 0.12234553 },  { -0.94681087, 0.08965674, 0.30904828 },   { -0.79772851, 0.24186068, -0.55238812 },  { -0.77353702, -0.58749648, -0.23767280 } },
        { { -0.13996407, -1.84058043, -0.55699554 }, { -0.01525106, -0.99940908, -0.03080410 }, { -0.58601283, -0.58025079, -0.56559525 }, { 0.27995885, -0.58749648, -0.75925683 } },
        { { 1.27919646, -1.20706306, -0.79007940 },  { 0.74411673, -0.40219544, -0.53341271 },  { 0.59962723, -0.75393746, 0.26837566 },   { 0.03481160, -0.91749217, -0.39622755 } },
        { { -0.27944394, -1.26230113, -1.28073319 }, { 0.03481160, -0.91749217, -0.39622755 },  { -0.77353702, -0.58749648, -0.23767280 }, { -0.79772851, 0.24186068, -0.55238812 },  { -0.00433105, 0.42443591, -0.90544763 },  { 0.51020704, -0.29208356, -0.80893509 } },
        { { -0.08066371, -0.47324780, -0.02277271 }, { 0.51020704, -0.29208356, -0.80893509 },  { 0.75378793, 0.48099554, -0.44771312 },   { 0.16102617, 0.09357307, -0.98250428 },   { 0.87655395, -0.05264330, -0.47841598 },  { 0.31156744, 0.57136223, -0.75925683 } },
        { { 1.83144548, -0.49258193, 0.34747775 },   { 0.83273552, -0.45939168, 0.30904828 },   { 0.87655395, -0.05264330, -0.47841598 },  { 0.86374234, 0.42652511, 0.26837566 } },
        { { 1.17799789, 0.77133407, 1.15288130 },    { 0.86374234, 0.42652511, 0.26837566 },    { 0.13854335, 0.93445503, 0.32802369 },    { -0.49327310, 0.46353855, 0.73607993 },   { -0.15855816, -0.33543375, 0.92862452 },  { 0.68012351, -0.35830932, 0.63956739 } },
        { { 1.02126644, -1.11706076, 1.19447076 },   { 0.68012351, -0.35830932, 0.63956739 },   { -0.14867823, -0.66036439, 0.73607993 },  { 0.34746015, -0.93613968, 0.05398100 } },
        { { -0.52965998, 0.70723012, -1.71372581 },  { -0.21578226, 0.11790275, -0.96929715 },  { -0.71513052, 0.57584032, -0.39622755 },  { 0.12225222, 0.82457368, -0.55238812 } },
        { { -0.02106876, 1.80695332, -0.67234373 },  { 0.12225222, 0.82457368, -0.55238812 },   { -0.63004138, 0.77193038, -0.08468385 },  { 0.13854335, 0.93445503, 0.32802369 } },
        { { 0.84511253, 1.67285246, -0.45268061 },   { 0.48097529, 0.74162671, -0.46760303 },   { -0.15810390, 0.98244622, 0.09900796 },   { 0.61527556, 0.67509556, 0.40704050 } },
        { { 1.60105966, 0.64820769, 0.57289208 },    { 0.61527556, 0.67509556, 0.40704050 },    { 0.51999900, -0.08813501, 0.84960771 },   { 0.59962723, -0.75393746, 0.26837566 },   { 0.74411673, -0.40219544, -0.53341271 },  { 0.75378793, 0.48099554, -0.44771312 } },
        { { 1.24272044, 0.71906359, -1.28692026 },   { 0.75378793, 0.48099554, -0.44771312 },   { 0.51020704, -0.29208356, -0.80893509 },  { -0.00433105, 0.42443591, -0.90544763 } },
        { { 0.32039664, -0.25700845, -0.24956234 },  { -0.00433105, 0.42443591, -0.90544763 },  { -0.31704601, 0.91814676, -0.23767280 },  { -0.52186204, 0.27071023, -0.80893509 },  { 0.12225222, 0.82457368, -0.55238812 },   { -0.71513052, 0.57584032, -0.39622755 } },
        { { -0.75052454, -0.38963788, 1.73276239 },  { -0.15855816, -0.33543375, 0.92862452 },  { -0.49327310, 0.46353855, 0.73607993 },   { -0.87328454, -0.26775388, 0.40704050 } },
        { { -1.50388752, -1.20452852, 0.07073646 },  { -0.91711545, -0.39494974, 0.05398100 },  { -0.32942492, -0.83128345, -0.44771312 }, { -0.26519303, -0.85952946, 0.43690017 } },
        { { 0.91649033, -0.99267864, 1.37557438 },   { 0.68012351, -0.35830932, 0.63956739 },   { -0.15855816, -0.33543375, 0.92862452 },  { 0.08739958, -0.94061776, 0.32802369 } },
        { { 0.29138571, 0.78856340, -1.73517503 },   { 0.31156744, 0.57136223, -0.75925683 },   { 0.15829930, -0.28248506, -0.94612025 },  { -0.52186204, 0.27071023, -0.80893509 } },
        { { 0.18805559, 0.21497281, -0.38653654 },   { -0.79772851, 0.24186068, -0.55238812 },  { -0.94681087, 0.08965674, 0.30904828 },   { -0.82497749, -0.30088253, -0.47841598 }, { -0.87302569, 0.48322723, -0.06570844 },  { -0.91711545, -0.39494974, 0.05398100 } },
        { { -0.74979349, 1.73126061, 0.39763890 },   { -0.15810390, 0.98244622, 0.09900796 },   { -0.87302569, 0.48322723, -0.06570844 },  { -0.49327310, 0.46353855, 0.73607993 } },
        { { -0.89043525, 0.04091833, -1.70968448 },  { -0.52186204, 0.27071023, -0.80893509 },  { 0.15829930, -0.28248506, -0.94612025 },  { -0.58601283, -0.58025079, -0.56559525 } },
        { { -1.39667090, 0.72832725, -1.11194428 },  { -0.71513052, 0.57584032, -0.39622755 },  { -0.21578226, 0.11790275, -0.96929715 },  { -0.82497749, -0.30088253, -0.47841598 } },
        { { -0.27175729, -0.23544183, 0.31891039 },  { -0.58601283, -0.58025079, -0.56559525 }, { 0.15829930, -0.28248506, -0.94612025 },  { -0.67579246, -0.06612659, -0.73411976 }, { -0.07051577, -0.71396767, -0.69661875 }, { -0.21578226, 0.11790275, -0.96929715 } },
        { { 0.74378013, -1.73273116, -0.40249736 },  { 0.34746015, -0.93613968, 0.05398100 },   { -0.07051577, -0.71396767, -0.69661875 }, { 0.74411673, -0.40219544, -0.53341271 } },
        { { 1.46597395, 0.25110224, -1.22696304 },   { 0.87655395, -0.05264330, -0.47841598 },  { 0.16102617, 0.09357307, -0.98250428 },   { 0.48097529, 0.74162671, -0.46760303 } },
        { { -1.25631375, -0.64902839, -1.31072811 }, { -0.82497749, -0.30088253, -0.47841598 }, { -0.21578226, 0.11790275, -0.96929715 },  { -0.07051577, -0.71396767, -0.69661875 } },
        { { 1.06807325, -0.79910886, -1.39219785 },  { 0.74411673, -0.40219544, -0.53341271 },  { -0.07051577, -0.71396767, -0.69661875 }, { 0.16102617, 0.09357307, -0.98250428 } },
        { { -1.19775338, 1.16467159, -0.72159373 },  { -0.87302569, 0.48322723, -0.06570844 },  { -0.15810390, 0.98244622, 0.09900796 },   { 0.48097529, 0.74162671, -0.46760303 },   { 0.16102617, 0.09357307, -0.98250428 },   { -0.67579246, -0.06612659, -0.73411976 } },
        { { -0.05090602, -1.60241800, 1.07109076 },  { -0.26519303, -0.85952946, 0.43690017 },  { 0.59962723, -0.75393746, 0.26837566 },   { 0.21764530, -0.30047798, 0.92862452 } },
        { { 0.74294821, -1.73631710, 0.38833127 },   { 0.59962723, -0.75393746, 0.26837566 },   { -0.26519303, -0.85952946, 0.43690017 },  { 0.03481160, -0.91749217, -0.39622755 } },
        { { -1.66325972, -0.89657300, -0.38378931 }, { -0.91711545, -0.39494974, 0.05398100 },  { -0.67579246, -0.06612659, -0.73411976 }, { -0.32942492, -0.83128345, -0.44771312 } },
        { { -0.65815211, -1.28925408, -1.27366793 }, { -0.32942492, -0.83128345, -0.44771312 }, { -0.67579246, -0.06612659, -0.73411976 }, { 0.15829930, -0.28248506, -0.94612025 } },
        { { -0.29769020, -0.98043758, -1.63330737 }, { -0.07051577, -0.71396767, -0.69661875 }, { -0.67579246, -0.06612659, -0.73411976 }, { 0.16102617, 0.09357307, -0.98250428 } },
        { { 1.79602901, -0.40568873, 0.57207230 },   { 0.83273552, -0.45939168, 0.30904828 },   { 0.94354146, 0.23074045, -0.23767280 },   { 0.70550944, 0.36700913, 0.60626787 } },
        { { 0.94978279, -1.65049081, -0.30226317 },  { 0.34746015, -0.93613968, 0.05398100 },   { 0.27995885, -0.58749648, -0.75925683 },  { 0.92437819, -0.31678625, -0.21253574 } },
        { { -0.59715740, 1.73672437, 0.58716419 },   { -0.15810390, 0.98244622, 0.09900796 },   { -0.83718733, 0.45122780, 0.30904828 },   { -0.13586662, 0.50961456, 0.84960771 } },
        { { -0.27740195, 1.54932396, -1.11364882 },  { 0.12225222, 0.82457368, -0.55238812 },   { -0.52186204, 0.27071023, -0.80893509 },  { -0.63004138, 0.77193038, -0.08468385 } },
        { { -0.70820219, -1.75384820, -0.37421440 }, { -0.32942492, -0.83128345, -0.44771312 }, { 0.08739958, -0.94061776, 0.32802369 },   { -0.73383953, -0.60495347, 0.30904828 } },
        { { -0.35485453, -1.83526854, -0.47269223 }, { 0.03481160, -0.91749217, -0.39622755 },  { -0.26519303, -0.85952946, 0.43690017 },  { -0.77353702, -0.58749648, -0.23767280 } },
        { { 1.05669593, 1.55774348, -0.41761135 },   { 0.48097529, 0.74162671, -0.46760303 },   { 0.13854335, 0.93445503, 0.32802369 },    { 0.86374234, 0.42652511, 0.26837566 } },
        { { -1.87105868, 0.45007606, -0.11891691 },  { -0.87302569, 0.48322723, -0.06570844 },  { -0.82497749, -0.30088253, -0.47841598 }, { -0.87328454, -0.26775388, 0.40704050 } }
    },
    ["大十二面半十二面体"] = {
        { { 0.95105652, 1.00000000, -0.30901699 },   { 0.95105652, 0.00000000, -0.30901699 },   { -0.58778525, 0.00000000, -0.80901699 }, { -0.58778525, -0.00000000, 0.80901699 },  { 0.95105652, 0.00000000, 0.30901699 },    { -0.00000000, 0.00000000, -1.00000000 },  { -0.95105652, 0.00000000, 0.30901699 }, { 0.58778525, 0.00000000, 0.80901699 },   { 0.58778525, -0.00000000, -0.80901699 },  { -0.95105652, 0.00000000, -0.30901699 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.43885305, -1.29786440, -0.35065081 }, { -0.16245985, -0.85065081, 0.50000000 },  { -0.85065081, 0.52573111, -0.00000000 }, { 0.68819096, 0.52573111, -0.50000000 },   { 0.42532540, -0.85065081, 0.30901699 },   { -0.95105652, 0.00000000, 0.30901699 },   { 0.16245985, 0.85065081, -0.50000000 }, { 0.85065081, -0.52573111, -0.00000000 }, { -0.68819096, -0.52573111, 0.50000000 },  { -0.42532540, 0.85065081, -0.30901699 }, { 0.95105652, 0.00000000, -0.30901699 } },
        { { 0.31139205, -0.44721360, -1.65966780 },  { 0.58778525, -0.00000000, -0.80901699 },  { -0.52573111, -0.85065081, 0.00000000 }, { -0.26286556, 0.52573111, -0.80901699 },  { 0.42532540, -0.85065081, -0.30901699 },  { -0.95105652, 0.00000000, -0.30901699 } },
        { { -1.41179776, -0.07851752, 1.02573111 },  { -0.68819096, -0.52573111, 0.50000000 },  { 0.16245985, 0.85065081, 0.50000000 },   { -0.95105652, 0.00000000, -0.30901699 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.42532540, 0.85065081, -0.30901699 } },
        { { 0.63156163, 0.97294471, -0.80901699 },   { -0.26286556, 0.52573111, -0.80901699 },  { -0.26286556, 0.52573111, 0.80901699 },  { 0.42532540, -0.85065081, 0.30901699 },   { -0.00000000, 0.00000000, -1.00000000 },  { -0.42532540, 0.85065081, 0.30901699 },   { 0.26286556, -0.52573111, 0.80901699 }, { 0.26286556, -0.52573111, -0.80901699 }, { -0.42532540, 0.85065081, -0.30901699 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.42532540, -0.85065081, -0.30901699 } },
        { { 0.67466331, -0.44721360, 0.54163381 },   { 0.95105652, 0.00000000, -0.30901699 },   { -0.42532540, 0.85065081, -0.30901699 }, { 0.26286556, -0.52573111, -0.80901699 },  { 0.52573111, 0.85065081, 0.00000000 },    { -0.58778525, 0.00000000, -0.80901699 } },
        { { 1.67466331, -0.44721360, 0.21671412 },   { 0.95105652, 0.00000000, -0.30901699 },   { 0.00000000, 0.00000000, 1.00000000 },   { 0.42532540, -0.85065081, -0.30901699 },  { 0.68819096, 0.52573111, 0.50000000 },    { -0.16245985, -0.85065081, 0.50000000 } },
        { { 0.70171861, -0.40343721, -1.15966780 },  { 0.42532540, -0.85065081, -0.30901699 },  { -0.95105652, 0.00000000, -0.30901699 }, { 0.16245985, 0.85065081, 0.50000000 },    { 0.85065081, -0.52573111, -0.00000000 },  { -0.68819096, -0.52573111, -0.50000000 }, { -0.42532540, 0.85065081, 0.30901699 }, { 0.95105652, 0.00000000, 0.30901699 },   { -0.16245985, -0.85065081, -0.50000000 }, { -0.85065081, 0.52573111, -0.00000000 }, { 0.68819096, 0.52573111, 0.50000000 } },
        { { -0.46074124, -0.07851752, -1.33474811 }, { 0.26286556, -0.52573111, -0.80901699 },  { -0.68819096, -0.52573111, 0.50000000 }, { 0.16245985, 0.85065081, 0.50000000 },    { 0.58778525, -0.00000000, -0.80901699 },  { -0.52573111, -0.85065081, 0.00000000 },  { -0.26286556, 0.52573111, 0.80901699 }, { 0.68819096, 0.52573111, -0.50000000 },  { -0.16245985, -0.85065081, -0.50000000 }, { -0.58778525, -0.00000000, 0.80901699 }, { 0.52573111, 0.85065081, 0.00000000 } },
        { { 0.73196734, -0.40343721, -0.50000000 },  { -0.16245985, -0.85065081, -0.50000000 }, { -0.85065081, 0.52573111, -0.00000000 }, { -0.16245985, -0.85065081, 0.50000000 },  { -0.58778525, 0.00000000, -0.80901699 },  { -0.58778525, -0.00000000, 0.80901699 } },
        { { -1.22744972, -0.44721360, 1.15966780 },  { -0.95105652, 0.00000000, 0.30901699 },   { 0.42532540, -0.85065081, 0.30901699 },  { -0.26286556, 0.52573111, 0.80901699 },   { -0.52573111, -0.85065081, 0.00000000 },  { 0.58778525, 0.00000000, 0.80901699 } },
        { { 0.03541584, -0.97294471, -1.02573111 },  { -0.68819096, -0.52573111, -0.50000000 }, { 0.16245985, 0.85065081, -0.50000000 },  { 0.58778525, 0.00000000, 0.80901699 },    { -0.52573111, -0.85065081, 0.00000000 },  { -0.26286556, 0.52573111, -0.80901699 },  { 0.68819096, 0.52573111, 0.50000000 },  { -0.16245985, -0.85065081, 0.50000000 }, { -0.58778525, 0.00000000, -0.80901699 },  { 0.52573111, 0.85065081, 0.00000000 },   { 0.26286556, -0.52573111, 0.80901699 } },
        { { -0.86417845, -0.44721360, -0.04163381 }, { -0.58778525, -0.00000000, 0.80901699 },  { 0.52573111, 0.85065081, 0.00000000 },   { 0.26286556, -0.52573111, 0.80901699 },   { -0.42532540, 0.85065081, 0.30901699 },   { 0.95105652, 0.00000000, 0.30901699 } },
        { { -0.85065081, 1.52573111, -0.00000000 },  { -0.85065081, 0.52573111, -0.00000000 },  { 0.68819096, 0.52573111, 0.50000000 },   { -0.26286556, 0.52573111, -0.80901699 },  { -0.26286556, 0.52573111, 0.80901699 },   { 0.68819096, 0.52573111, -0.50000000 } },
        { { 0.85065081, -1.52573111, -0.00000000 },  { 0.85065081, -0.52573111, -0.00000000 },  { -0.68819096, -0.52573111, 0.50000000 }, { 0.26286556, -0.52573111, -0.80901699 },  { 0.26286556, -0.52573111, 0.80901699 },   { -0.68819096, -0.52573111, -0.50000000 } },
        { { -0.29828139, -0.40343721, 0.83474811 },  { 0.42532540, -0.85065081, 0.30901699 },   { 0.68819096, 0.52573111, -0.50000000 },  { -0.16245985, -0.85065081, -0.50000000 }, { 0.95105652, 0.00000000, 0.30901699 },    { -0.00000000, 0.00000000, -1.00000000 } },
        { { -0.30664194, -0.44721360, 0.80901699 },  { 0.58778525, 0.00000000, 0.80901699 },    { 0.16245985, 0.85065081, -0.50000000 },  { 0.85065081, -0.52573111, -0.00000000 },  { 0.16245985, 0.85065081, 0.50000000 },    { 0.58778525, -0.00000000, -0.80901699 } },
        { { -0.22744972, -0.44721360, 0.83474811 },  { -0.95105652, 0.00000000, 0.30901699 },   { -0.00000000, 0.00000000, -1.00000000 }, { -0.42532540, 0.85065081, 0.30901699 },   { -0.68819096, -0.52573111, -0.50000000 }, { 0.16245985, 0.85065081, -0.50000000 } }
    },
    ["三角柱"] = {
        { { 1.31707015, 0.86602540, 0.52082162 },   { 0.98974332, 0.00000000, 0.14285714 },  { 0.24743583, 0.65465367, -0.71428571 },   { -0.74230749, 0.65465367, 0.14285714 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.61470817, -1.41499321, -0.61307180 }, { 0.12371791, -0.98198051, 0.14285714 }, { -0.61858957, -0.32732684, -0.71428571 }, { 0.24743583, 0.65465367, -0.71428571 }, { 0.98974332, 0.00000000, 0.14285714 } },
        { { -0.31951088, 1.15465367, -1.36893938 }, { 0.24743583, 0.65465367, -0.71428571 }, { -0.61858957, -0.32732684, -0.71428571 }, { -0.74230749, 0.65465367, 0.14285714 } },
        { { -1.56062458, 0.22164097, 0.52082162 },  { -0.74230749, 0.65465367, 0.14285714 }, { -0.61858957, -0.32732684, -0.71428571 }, { 0.12371791, -0.98198051, 0.14285714 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.55669003, -0.50000000, 0.79751081 },  { 0.98974332, 0.00000000, 0.14285714 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.12371791, -0.98198051, 0.14285714 } }
    },
    ["四面体"] = {
        { { 1.41421356, 0.81649658, 0.00000000 },    { 0.94280904, 0.00000000, -0.33333333 },   { -0.47140452, 0.81649658, -0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.47140452, -0.81649658, -1.33333333 }, { -0.47140452, -0.81649658, -0.33333333 }, { -0.47140452, 0.81649658, -0.33333333 },  { 0.94280904, 0.00000000, -0.33333333 } },
        { { -1.41421356, 0.81649658, 0.00000000 },   { -0.47140452, 0.81649658, -0.33333333 },  { -0.47140452, -0.81649658, -0.33333333 }, { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.41421356, -0.81649658, 0.00000000 },   { 0.94280904, 0.00000000, -0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.47140452, -0.81649658, -0.33333333 } }
    },
    ["菱形十二面体"] = {
        { { 1.04488699, 0.40824829, 1.55943997 },    { 0.69985421, 0.00000000, 0.71428571 },    { 0.58321184, 0.69006556, 0.42857143 },    { -0.11664237, 0.69006556, 0.71428571 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.73263716, -0.67266933, 0.48558518 },   { 0.76343421, -0.59470084, 0.25199029 },   { 0.93839777, -0.13179079, -0.31943828 },  { 0.87481777, 0.46291005, 0.14285714 },    { 0.69985421, 0.00000000, 0.71428571 } },
        { { 0.63334804, 1.68122878, 0.55137953 },    { 0.58321184, 0.69006556, 0.42857143 },    { 0.53014948, 0.78543027, -0.31943828 },   { -0.20249908, 0.84436891, -0.49601942 },  { -0.60223843, 0.78543027, 0.14285714 },   { -0.11664237, 0.69006556, 0.71428571 } },
        { { 0.12364946, 1.19068668, 1.50242622 },    { 0.20775790, 0.40397141, 0.89086685 },    { 0.38272145, 0.86688146, 0.31943828 },    { -0.34992711, 0.92582010, 0.14285714 },   { -0.52489066, 0.46291005, 0.71428571 } },
        { { -1.60027189, -0.61171544, 0.94879490 },  { -0.89384435, -0.13179079, 0.42857143 },  { -0.53014948, -0.78543027, 0.31943828 },  { -0.59372948, -0.19072943, 0.78173371 },  { -0.85454974, -0.49933613, 0.14285714 },  { -0.36895369, -0.59470084, 0.71428571 } },
        { { 1.48008906, 0.34727674, 1.23450918 },    { 0.69985421, 0.00000000, 0.71428571 },    { 0.87481777, 0.46291005, 0.14285714 },    { 0.47507842, 0.40397141, 0.78173371 },    { 0.94690671, 0.03642608, 0.31943828 },    { 0.58321184, 0.69006556, 0.42857143 } },
        { { 1.01250695, -0.56190557, 1.48012539 },   { 0.69985421, 0.00000000, 0.71428571 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.36895369, -0.59470084, 0.71428571 },  { 0.10287460, -0.96224618, 0.25199029 },   { 0.76343421, -0.59470084, 0.25199029 } },
        { { -0.74081253, 1.17628234, 1.32584508 },   { -0.11664237, 0.69006556, 0.71428571 },   { -0.60223843, 0.78543027, 0.14285714 },   { -0.93839777, 0.13179079, 0.31943828 },   { -0.45280171, 0.03642608, 0.89086685 } },
        { { -1.39356235, 0.94283470, 0.83709382 },   { -0.52489066, 0.46291005, 0.71428571 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.61074737, 0.61721340, -0.49601942 },  { -0.94690671, -0.03642608, -0.31943828 }, { -0.89384435, -0.13179079, 0.42857143 } },
        { { -0.71812068, 0.81018679, 1.63192455 },   { -0.52489066, 0.46291005, 0.71428571 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.11664237, 0.69006556, 0.71428571 },   { -0.45280171, 0.03642608, 0.89086685 },   { 0.20775790, 0.40397141, 0.89086685 } },
        { { -0.81365070, -1.45938460, 0.94788061 },  { -0.36895369, -0.59470084, 0.71428571 },  { -0.85454974, -0.49933613, 0.14285714 },  { -0.38272145, -0.86688146, -0.31943828 }, { 0.10287460, -0.96224618, 0.25199029 } },
        { { 1.11746162, 0.27781576, 1.53766265 },    { 0.47507842, 0.40397141, 0.78173371 },    { 0.13891908, -0.24966806, 0.95831485 },   { 0.61074737, -0.61721340, 0.49601942 },   { 0.94690671, 0.03642608, 0.31943828 } },
        { { 1.60027189, 0.61171544, -0.94879490 },   { 0.89384435, 0.13179079, -0.42857143 },   { 0.36895369, 0.59470084, -0.71428571 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.59372948, 0.19072943, -0.78173371 },   { 0.53014948, 0.78543027, -0.31943828 } },
        { { 1.63210590, -1.07462549, 0.12918219 },   { 0.76343421, -0.59470084, 0.25199029 },   { 0.71037185, -0.49933613, -0.49601942 },  { 0.97119211, -0.19072943, 0.14285714 },   { 0.60223843, -0.78543027, -0.14285714 },  { 0.93839777, -0.13179079, -0.31943828 } },
        { { -0.06519651, 1.53008433, -1.15969818 },  { 0.08910684, 0.61721340, -0.78173371 },   { -0.61074737, 0.61721340, -0.49601942 },  { -0.34992711, 0.92582010, 0.14285714 },   { 0.34992711, 0.92582010, -0.14285714 } },
        { { -0.24304226, 1.21415820, 1.41365825 },   { -0.04981224, 0.86688146, 0.49601942 },   { -0.71037185, 0.49933613, 0.49601942 },   { -0.59372948, -0.19072943, 0.78173371 },  { 0.13891908, -0.24966806, 0.95831485 },   { 0.47507842, 0.40397141, 0.78173371 } },
        { { 0.24304226, -1.21415820, -1.41365825 },  { 0.04981224, -0.86688146, -0.49601942 },  { -0.47507842, -0.40397141, -0.78173371 }, { -0.13891908, 0.24966806, -0.95831485 },  { 0.59372948, 0.19072943, -0.78173371 },   { 0.71037185, -0.49933613, -0.49601942 } },
        { { -1.47091011, 1.26535492, 0.26566524 },   { -0.60223843, 0.78543027, 0.14285714 },   { -0.97119211, 0.19072943, -0.14285714 },  { -0.71037185, 0.49933613, 0.49601942 },   { -0.76343421, 0.59470084, -0.25199029 },  { -0.93839777, 0.13179079, 0.31943828 } },
        { { -0.19562376, -1.83869103, 0.52082162 },  { -0.34992711, -0.92582010, 0.14285714 },  { 0.34992711, -0.92582010, -0.14285714 },  { 0.61074737, -0.61721340, 0.49601942 },   { -0.08910684, -0.61721340, 0.78173371 } },
        { { 0.76160450, 1.39780271, -1.07536723 },   { 0.53014948, 0.78543027, -0.31943828 },   { 0.59372948, 0.19072943, -0.78173371 },   { -0.13891908, 0.24966806, -0.95831485 },  { -0.20249908, 0.84436891, -0.49601942 } },
        { { -1.35168761, -0.09760867, -1.30195718 }, { -0.57145277, 0.24966806, -0.78173371 },  { -0.20775790, -0.40397141, -0.89086685 }, { -0.38272145, -0.86688146, -0.31943828 }, { -0.85454974, -0.49933613, 0.14285714 },  { -0.97119211, 0.19072943, -0.14285714 } },
        { { -1.25313057, 0.74336906, -1.25194837 },  { -0.61074737, 0.61721340, -0.49601942 },  { -0.13891908, 0.24966806, -0.95831485 },  { -0.47507842, -0.40397141, -0.78173371 }, { -0.94690671, -0.03642608, -0.31943828 } },
        { { -0.63334804, -1.68122878, -0.55137953 }, { -0.58321184, -0.69006556, -0.42857143 }, { 0.11664237, -0.69006556, -0.71428571 },  { 0.60223843, -0.78543027, -0.14285714 },  { 0.20249908, -0.84436891, 0.49601942 },   { -0.53014948, -0.78543027, 0.31943828 } },
        { { 0.98799274, 0.75124815, 1.41109032 },    { 0.20775790, 0.40397141, 0.89086685 },    { 0.57145277, -0.24966806, 0.78173371 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.38272145, 0.86688146, 0.31943828 } },
        { { -0.22354590, 1.17911897, -1.54757338 },  { 0.08910684, 0.61721340, -0.78173371 },   { -0.57145277, 0.24966806, -0.78173371 },  { -0.20249908, 0.84436891, -0.49601942 },  { -0.13891908, 0.24966806, -0.95831485 },  { -0.61074737, 0.61721340, -0.49601942 } },
        { { 0.22354590, -1.17911897, 1.54757338 },   { -0.08910684, -0.61721340, 0.78173371 },  { 0.61074737, -0.61721340, 0.49601942 },   { 0.13891908, -0.24966806, 0.95831485 },   { 0.20249908, -0.84436891, 0.49601942 },   { 0.57145277, -0.24966806, 0.78173371 } },
        { { -0.83800696, -1.71253537, -0.23510733 }, { -0.34992711, -0.92582010, 0.14285714 },  { -0.87481777, -0.46291005, -0.14285714 }, { -0.47507842, -0.40397141, -0.78173371 }, { 0.04981224, -0.86688146, -0.49601942 } },
        { { -0.76160450, -1.39780271, 1.07536723 },  { -0.53014948, -0.78543027, 0.31943828 },  { 0.20249908, -0.84436891, 0.49601942 },   { 0.13891908, -0.24966806, 0.95831485 },   { -0.59372948, -0.19072943, 0.78173371 } },
        { { 1.81557840, -0.44349857, 0.19663018 },   { 0.94690671, 0.03642608, 0.31943828 },    { 0.61074737, -0.61721340, 0.49601942 },   { 0.34992711, -0.92582010, -0.14285714 },  { 0.52489066, -0.46291005, -0.71428571 },  { 0.89384435, 0.13179079, -0.42857143 } },
        { { 1.56256793, -0.61800757, -0.93099765 },  { 0.93839777, -0.13179079, -0.31943828 },  { 0.60223843, -0.78543027, -0.14285714 },  { 0.11664237, -0.69006556, -0.71428571 },  { 0.45280171, -0.03642608, -0.89086685 } },
        { { 0.40006330, 1.91698332, -0.02004904 },   { 0.34992711, 0.92582010, -0.14285714 },   { -0.34992711, 0.92582010, 0.14285714 },   { 0.38272145, 0.86688146, 0.31943828 },    { -0.10287460, 0.96224618, -0.25199029 },  { -0.04981224, 0.86688146, 0.49601942 } },
        { { 1.05635465, 1.40574475, -0.66308061 },   { 0.34992711, 0.92582010, -0.14285714 },   { 0.87481777, 0.46291005, 0.14285714 },    { 0.93839777, -0.13179079, -0.31943828 },  { 0.45280171, -0.03642608, -0.89086685 },  { 0.08910684, 0.61721340, -0.78173371 } },
        { { 1.63619195, -0.49933613, -0.87398390 },  { 0.71037185, -0.49933613, -0.49601942 },  { 0.59372948, 0.19072943, -0.78173371 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.97119211, -0.19072943, 0.14285714 } },
        { { -1.90760071, 0.20975928, 0.08584339 },   { -0.93839777, 0.13179079, 0.31943828 },   { -0.76343421, 0.59470084, -0.25199029 },  { -0.69985421, 0.00000000, -0.71428571 },  { -0.87481777, -0.46291005, -0.14285714 } },
        { { -0.79553439, -1.09713805, 1.30195718 },  { -0.08910684, -0.61721340, 0.78173371 },  { -0.45280171, 0.03642608, 0.89086685 },   { -0.93839777, 0.13179079, 0.31943828 },   { -0.87481777, -0.46291005, -0.14285714 }, { -0.34992711, -0.92582010, 0.14285714 } },
        { { -1.89701221, 0.19072943, 0.23510733 },   { -0.97119211, 0.19072943, -0.14285714 },  { -0.85454974, -0.49933613, 0.14285714 },  { -0.59372948, -0.19072943, 0.78173371 },  { -0.71037185, 0.49933613, 0.49601942 } },
        { { -1.72714156, -0.38370282, -0.83966175 }, { -0.94690671, -0.03642608, -0.31943828 }, { -0.47507842, -0.40397141, -0.78173371 }, { -0.87481777, -0.46291005, -0.14285714 }, { -0.69985421, 0.00000000, -0.71428571 },  { -0.58321184, -0.69006556, -0.42857143 } },
        { { 0.82741846, 1.73156522, 0.08584339 },    { 0.38272145, 0.86688146, 0.31943828 },    { 0.85454974, 0.49933613, -0.14285714 },   { 0.36895369, 0.59470084, -0.71428571 },   { -0.10287460, 0.96224618, -0.25199029 } },
        { { -0.29861301, -1.65359673, -0.93099765 }, { -0.38272145, -0.86688146, -0.31943828 }, { -0.20775790, -0.40397141, -0.89086685 }, { 0.52489066, -0.46291005, -0.71428571 },  { 0.34992711, -0.92582010, -0.14285714 } },
        { { -0.31265274, 0.56190557, -1.76583967 },  { 0.00000000, 0.00000000, -1.00000000 },   { -0.69985421, 0.00000000, -0.71428571 },  { -0.76343421, 0.59470084, -0.25199029 },  { -0.10287460, 0.96224618, -0.25199029 },  { 0.36895369, 0.59470084, -0.71428571 } },
        { { 0.71812068, -0.81018679, -1.63192455 },  { 0.52489066, -0.46291005, -0.71428571 },  { -0.20775790, -0.40397141, -0.89086685 }, { 0.45280171, -0.03642608, -0.89086685 },  { 0.11664237, -0.69006556, -0.71428571 },  { 0.00000000, 0.00000000, -1.00000000 } },
        { { 1.82074494, 0.52264286, 0.31943828 },    { 0.94690671, 0.03642608, 0.31943828 },    { 0.89384435, 0.13179079, -0.42857143 },   { 0.53014948, 0.78543027, -0.31943828 },   { 0.58321184, 0.69006556, 0.42857143 } },
        { { 0.58399769, -1.82692993, 0.10762071 },   { 0.10287460, -0.96224618, 0.25199029 },   { 0.04981224, -0.86688146, -0.49601942 },  { 0.71037185, -0.49933613, -0.49601942 },  { 0.76343421, -0.59470084, 0.25199029 } },
        { { -0.89686416, 1.45674135, -0.87398390 },  { -0.20249908, 0.84436891, -0.49601942 },  { -0.57145277, 0.24966806, -0.78173371 },  { -0.97119211, 0.19072943, -0.14285714 },  { -0.60223843, 0.78543027, 0.14285714 } },
        { { -1.82074494, -0.52264286, -0.31943828 }, { -0.94690671, -0.03642608, -0.31943828 }, { -0.58321184, -0.69006556, -0.42857143 }, { -0.53014948, -0.78543027, 0.31943828 },  { -0.89384435, -0.13179079, 0.42857143 } },
        { { -0.38260680, -0.08972958, 1.88039069 },  { -0.45280171, 0.03642608, 0.89086685 },   { -0.08910684, -0.61721340, 0.78173371 },  { 0.57145277, -0.24966806, 0.78173371 },   { 0.20775790, 0.40397141, 0.89086685 } },
        { { -0.43285765, -1.85804469, -0.44224638 }, { -0.38272145, -0.86688146, -0.31943828 }, { 0.34992711, -0.92582010, -0.14285714 },  { -0.34992711, -0.92582010, 0.14285714 },  { 0.04981224, -0.86688146, -0.49601942 },  { 0.10287460, -0.96224618, 0.25199029 } },
        { { 0.89686416, -1.45674135, 0.87398390 },   { 0.20249908, -0.84436891, 0.49601942 },   { 0.60223843, -0.78543027, -0.14285714 },  { 0.97119211, -0.19072943, 0.14285714 },   { 0.57145277, -0.24966806, 0.78173371 } },
        { { 1.05369611, -0.38494156, -1.55943997 },  { 0.52489066, -0.46291005, -0.71428571 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.36895369, 0.59470084, -0.71428571 },   { 0.89384435, 0.13179079, -0.42857143 } },
        { { -0.58399769, 1.82692993, -0.10762071 },  { -0.10287460, 0.96224618, -0.25199029 },  { -0.76343421, 0.59470084, -0.25199029 },  { -0.71037185, 0.49933613, 0.49601942 },   { -0.04981224, 0.86688146, 0.49601942 } },
        { { 0.38260680, 0.08972958, -1.88039069 },   { 0.45280171, -0.03642608, -0.89086685 },  { -0.20775790, -0.40397141, -0.89086685 }, { -0.57145277, 0.24966806, -0.78173371 },  { 0.08910684, 0.61721340, -0.78173371 } },
        { { -1.04488699, -0.40824829, -1.55943997 }, { -0.69985421, 0.00000000, -0.71428571 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.11664237, -0.69006556, -0.71428571 },  { -0.58321184, -0.69006556, -0.42857143 } },
        { { -1.05369611, 0.38494156, 1.55943997 },   { -0.52489066, 0.46291005, 0.71428571 },   { -0.89384435, -0.13179079, 0.42857143 },  { -0.36895369, -0.59470084, 0.71428571 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.83800696, 1.71253537, 0.23510733 },    { 0.34992711, 0.92582010, -0.14285714 },   { -0.04981224, 0.86688146, 0.49601942 },   { 0.47507842, 0.40397141, 0.78173371 },    { 0.87481777, 0.46291005, 0.14285714 } }
    },
    ["四角棱柱体"] = {
        { { 1.35105733, 0.70710678, 0.91068360 },    { 0.94280904, 0.00000000, 0.33333333 },   { 0.47140452, 0.81649658, -0.33333333 },  { -0.47140452, 0.81649658, 0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.28790110, -0.81649658, -0.91068360 },  { 0.47140452, -0.81649658, -0.33333333 }, { 0.00000000, 0.00000000, -1.00000000 },  { 0.47140452, 0.81649658, -0.33333333 },  { 0.94280904, 0.00000000, 0.33333333 } },
        { { 0.06315623, 1.52360336, -0.91068360 },   { 0.47140452, 0.81649658, -0.33333333 },  { 0.00000000, 0.00000000, -1.00000000 },  { -0.94280904, 0.00000000, -0.33333333 }, { -0.47140452, 0.81649658, 0.33333333 } },
        { { -1.35105733, -0.70710678, -0.91068360 }, { -0.94280904, 0.00000000, -0.33333333 }, { 0.00000000, 0.00000000, -1.00000000 },  { 0.47140452, -0.81649658, -0.33333333 }, { -0.47140452, -0.81649658, 0.33333333 } },
        { { 1.35105733, -0.70710678, 0.91068360 },   { 0.94280904, 0.00000000, 0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 },   { -0.47140452, -0.81649658, 0.33333333 }, { 0.47140452, -0.81649658, -0.33333333 } },
        { { -1.28790110, 0.81649658, 0.91068360 },   { -0.47140452, 0.81649658, 0.33333333 },  { -0.94280904, 0.00000000, -0.33333333 }, { -0.47140452, -0.81649658, 0.33333333 }, { 0.00000000, 0.00000000, 1.00000000 } }
    },
    ["大十二面合二十面体"] = {
        { { 1.02312447, 0.85065081, 1.08323268 },    { 0.79136735, 0.00000000, 0.61134092 },    { 0.90073163, 0.40141511, -0.16597724 },   { 0.21872856, 0.80283022, -0.55463632 },   { -0.57263879, 0.80283022, -0.16597724 },  { -0.68200307, 0.40141511, 0.61134092 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.45308610, 0.43282092, 0.81461372 },   { 0.41492683, 0.78330833, 0.46288636 },    { 0.03316764, 0.94870045, -0.31443180 },   { 0.02784896, 0.33078424, -0.94329540 },   { 0.40428948, -0.45252409, -0.79484085 },  { 0.78604867, -0.61791621, -0.01752268 },  { 0.79136735, 0.00000000, 0.61134092 } },
        { { -0.17109250, -0.03271894, -0.54096814 }, { -0.57263879, 0.80283022, -0.16597724 },  { 0.15442484, 0.93663526, 0.31443180 },    { -0.40428948, 0.45252409, 0.79484085 },   { -0.78604867, 0.61791621, 0.01752268 },   { 0.00860580, 0.99980943, 0.01752268 },    { -0.10075848, 0.59839432, 0.79484085 },   { -0.82782211, 0.46458928, 0.31443180 },  { -0.26910779, 0.94870045, -0.16597724 },  { 0.11265140, 0.78330833, 0.61134092 },    { -0.68200307, 0.40141511, 0.61134092 } },
        { { -1.68681432, -0.29340185, 0.11115901 },  { -0.87085111, 0.16539212, 0.46288636 },   { -0.76148684, 0.56680723, -0.31443180 },  { -0.27568204, 0.18491401, -0.94329540 },  { 0.10075848, -0.59839432, -0.79484085 },  { -0.00860580, -0.99980943, -0.01752268 }, { -0.49441060, -0.61791621, 0.61134092 } },
        { { -1.07810516, 1.29918786, 0.30591452 },   { -0.26910779, 0.94870045, -0.16597724 },  { -0.76351839, 0.33078424, -0.55463632 },  { -0.87616979, -0.45252409, -0.16597724 }, { -0.49441060, -0.61791621, 0.61134092 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.11265140, 0.78330833, 0.61134092 } },
        { { 1.78254699, -0.09862320, 0.69986426 },   { 0.79136735, 0.00000000, 0.61134092 },    { 0.78604867, -0.61791621, -0.01752268 },  { 0.89870007, 0.16539212, -0.40618176 },   { 0.83439636, 0.29919716, 0.46288636 },    { 0.76148684, -0.56680723, 0.31443180 },   { 0.87085111, -0.16539212, -0.46288636 },  { 0.87616979, 0.45252409, 0.16597724 },   { 0.76351839, -0.33078424, 0.55463632 },   { 0.82782211, -0.46458928, -0.31443180 },  { 0.90073163, 0.40141511, -0.16597724 } },
        { { 0.37955779, -0.35682209, -0.22716423 },  { 0.79136735, 0.00000000, 0.61134092 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.11265140, 0.78330833, 0.61134092 },    { 0.83439636, 0.29919716, 0.46288636 },    { 0.27568204, -0.18491401, 0.94329540 },   { -0.10075848, 0.59839432, 0.79484085 },   { 0.69060887, 0.59839432, 0.40618176 },   { 0.57795747, -0.18491401, 0.79484085 },   { -0.14378748, 0.29919716, 0.94329540 },   { 0.41492683, 0.78330833, 0.46288636 } },
        { { -0.76622129, 0.57665882, -0.36957546 },  { -0.68200307, 0.40141511, 0.61134092 },   { 0.11265140, 0.78330833, 0.61134092 },    { 0.83439636, 0.29919716, 0.46288636 },    { 0.76148684, -0.56680723, 0.31443180 },   { -0.03316764, -0.94870045, 0.31443180 },  { -0.75491259, -0.46458928, 0.46288636 } },
        { { -1.03030479, -0.71653941, 1.44984607 },  { -0.49441060, -0.61791621, 0.61134092 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.68200307, 0.40141511, 0.61134092 },   { -0.75491259, -0.46458928, 0.46288636 },  { -0.02784896, -0.33078424, 0.94329540 },  { -0.40428948, 0.45252409, 0.79484085 },   { -0.89870007, -0.16539212, 0.40618176 }, { -0.21669700, -0.56680723, 0.79484085 },  { -0.14378748, 0.29919716, 0.94329540 },   { -0.87085111, 0.16539212, 0.46288636 } },
        { { 0.84077076, -1.31530933, 0.71193358 },   { 0.76351839, -0.33078424, 0.55463632 },   { -0.02784896, -0.33078424, 0.94329540 },  { -0.75491259, -0.46458928, 0.46288636 },  { -0.69060887, -0.59839432, -0.40618176 }, { 0.10075848, -0.59839432, -0.79484085 },  { 0.82782211, -0.46458928, -0.31443180 } },
        { { 0.69666207, 1.77218442, 0.22590846 },    { 0.15442484, 0.93663526, 0.31443180 },    { 0.87616979, 0.45252409, 0.16597724 },    { 0.49441060, 0.61791621, -0.61134092 },   { 0.00860580, 0.99980943, 0.01752268 },    { 0.69060887, 0.59839432, 0.40618176 },    { 0.75491259, 0.46458928, -0.46288636 },   { 0.03316764, 0.94870045, -0.31443180 },  { 0.41492683, 0.78330833, 0.46288636 },    { 0.90073163, 0.40141511, -0.16597724 },   { 0.21872856, 0.80283022, -0.55463632 } },
        { { 0.56374315, 0.42940744, -1.78180055 },   { 0.02784896, 0.33078424, -0.94329540 },   { 0.75491259, 0.46458928, -0.46288636 },   { 0.68200307, -0.40141511, -0.61134092 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.49441060, 0.61791621, -0.61134092 },   { 0.87085111, -0.16539212, -0.46288636 },  { 0.14378748, -0.29919716, -0.94329540 }, { 0.21669700, 0.56680723, -0.79484085 },   { 0.89870007, 0.16539212, -0.40618176 },   { 0.40428948, -0.45252409, -0.79484085 } },
        { { -0.00378915, 1.02560121, 0.06591112 },   { 0.21669700, 0.56680723, -0.79484085 },   { -0.57795747, 0.18491401, -0.79484085 },  { -0.69060887, -0.59839432, -0.40618176 }, { -0.00860580, -0.99980943, -0.01752268 }, { 0.78604867, -0.61791621, -0.01752268 },  { 0.89870007, 0.16539212, -0.40618176 } },
        { { 0.89393281, 0.49049309, 0.12851898 },    { 0.57795747, -0.18491401, 0.79484085 },   { 0.57263879, -0.80283022, 0.16597724 },   { -0.15442484, -0.93663526, -0.31443180 }, { -0.87616979, -0.45252409, -0.16597724 }, { -0.87085111, 0.16539212, 0.46288636 },   { -0.14378748, 0.29919716, 0.94329540 } },
        { { 0.67069437, 0.63983298, -1.44380274 },   { 0.75491259, 0.46458928, -0.46288636 },   { 0.68200307, -0.40141511, -0.61134092 },  { -0.11265140, -0.78330833, -0.61134092 }, { -0.83439636, -0.29919716, -0.46288636 }, { -0.76148684, 0.56680723, -0.31443180 },  { 0.03316764, 0.94870045, -0.31443180 } },
        { { 1.08634461, -1.24278070, 0.97589026 },   { 0.76148684, -0.56680723, 0.31443180 },   { 0.27568204, -0.18491401, 0.94329540 },   { -0.21872856, -0.80283022, 0.55463632 },  { 0.57263879, -0.80283022, 0.16597724 },   { 0.57795747, -0.18491401, 0.79484085 },   { -0.21669700, -0.56680723, 0.79484085 },  { 0.26910779, -0.94870045, 0.16597724 },  { 0.76351839, -0.33078424, 0.55463632 },   { -0.02784896, -0.33078424, 0.94329540 },  { -0.03316764, -0.94870045, 0.31443180 } },
        { { 0.54155478, -0.10916624, -0.13338239 },  { 0.21669700, 0.56680723, -0.79484085 },   { -0.26910779, 0.94870045, -0.16597724 },  { -0.76351839, 0.33078424, -0.55463632 },  { 0.02784896, 0.33078424, -0.94329540 },   { 0.03316764, 0.94870045, -0.31443180 },   { -0.76148684, 0.56680723, -0.31443180 },  { -0.27568204, 0.18491401, -0.94329540 }, { 0.21872856, 0.80283022, -0.55463632 },   { -0.57263879, 0.80283022, -0.16597724 },  { -0.57795747, 0.18491401, -0.79484085 } },
        { { -0.93920258, -0.12742312, 0.39733907 },  { -0.21872856, -0.80283022, 0.55463632 },  { 0.27568204, -0.18491401, 0.94329540 },   { 0.83439636, 0.29919716, 0.46288636 },    { 0.89870007, 0.16539212, -0.40618176 },   { 0.40428948, -0.45252409, -0.79484085 },  { -0.15442484, -0.93663526, -0.31443180 } },
        { { 0.16335753, 0.36596608, 0.40295515 },    { -0.82782211, 0.46458928, 0.31443180 },   { -0.90073163, -0.40141511, 0.16597724 },  { -0.79136735, -0.00000000, -0.61134092 }, { -0.78604867, 0.61791621, 0.01752268 },   { -0.89870007, -0.16539212, 0.40618176 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.76148684, 0.56680723, -0.31443180 }, { -0.87085111, 0.16539212, 0.46288636 },   { -0.87616979, -0.45252409, -0.16597724 }, { -0.76351839, 0.33078424, -0.55463632 } },
        { { 0.13612752, 0.54173610, -0.10479026 },   { -0.27568204, 0.18491401, -0.94329540 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.11265140, -0.78330833, -0.61134092 }, { 0.00000000, -0.00000000, -1.00000000 },  { -0.79136735, -0.00000000, -0.61134092 }, { -0.41492683, -0.78330833, -0.46288636 }, { 0.14378748, -0.29919716, -0.94329540 }, { -0.57795747, 0.18491401, -0.79484085 },  { -0.69060887, -0.59839432, -0.40618176 }, { 0.10075848, -0.59839432, -0.79484085 } },
        { { 0.42627581, 0.37095988, 0.06055910 },    { 0.82782211, -0.46458928, -0.31443180 },  { 0.10075848, -0.59839432, -0.79484085 },  { -0.00860580, -0.99980943, -0.01752268 }, { 0.78604867, -0.61791621, -0.01752268 },  { 0.40428948, -0.45252409, -0.79484085 },  { -0.15442484, -0.93663526, -0.31443180 }, { 0.57263879, -0.80283022, 0.16597724 },  { 0.68200307, -0.40141511, -0.61134092 },  { -0.11265140, -0.78330833, -0.61134092 }, { 0.26910779, -0.94870045, 0.16597724 } },
        { { -0.90118056, -1.29918786, 0.66615916 },  { -0.03316764, -0.94870045, 0.31443180 },  { -0.02784896, -0.33078424, 0.94329540 },  { -0.40428948, 0.45252409, 0.79484085 },   { -0.78604867, 0.61791621, 0.01752268 },   { -0.79136735, -0.00000000, -0.61134092 }, { -0.41492683, -0.78330833, -0.46288636 } },
        { { -0.16155050, 0.26122816, 0.98075367 },   { 0.15442484, 0.93663526, 0.31443180 },    { -0.57263879, 0.80283022, -0.16597724 },  { -0.57795747, 0.18491401, -0.79484085 },  { 0.14378748, -0.29919716, -0.94329540 },  { 0.87085111, -0.16539212, -0.46288636 },  { 0.87616979, 0.45252409, 0.16597724 } },
        { { 0.38781240, -0.10108610, -0.40295515 },  { -0.15442484, -0.93663526, -0.31443180 }, { -0.87616979, -0.45252409, -0.16597724 }, { -0.49441060, -0.61791621, 0.61134092 },  { -0.00860580, -0.99980943, -0.01752268 }, { -0.69060887, -0.59839432, -0.40618176 }, { -0.75491259, -0.46458928, 0.46288636 },  { -0.03316764, -0.94870045, 0.31443180 }, { -0.41492683, -0.78330833, -0.46288636 }, { -0.90073163, -0.40141511, 0.16597724 },  { -0.21872856, -0.80283022, 0.55463632 } },
        { { -0.05447637, -1.02560121, -0.03729555 }, { 0.76148684, -0.56680723, 0.31443180 },   { 0.27568204, -0.18491401, 0.94329540 },   { -0.10075848, 0.59839432, 0.79484085 },   { 0.00860580, 0.99980943, 0.01752268 },    { 0.49441060, 0.61791621, -0.61134092 },   { 0.87085111, -0.16539212, -0.46288636 } },
        { { -1.55260126, 0.63983298, -0.35189006 },  { -0.82782211, 0.46458928, 0.31443180 },   { -0.26910779, 0.94870045, -0.16597724 },  { 0.21669700, 0.56680723, -0.79484085 },   { 0.14378748, -0.29919716, -0.94329540 },  { -0.41492683, -0.78330833, -0.46288636 }, { -0.90073163, -0.40141511, 0.16597724 } },
        { { -1.12476350, 1.12793119, 0.63754359 },   { -0.40428948, 0.45252409, 0.79484085 },   { 0.15442484, 0.93663526, 0.31443180 },    { 0.21872856, 0.80283022, -0.55463632 },   { -0.27568204, 0.18491401, -0.94329540 },  { -0.83439636, -0.29919716, -0.46288636 }, { -0.89870007, -0.16539212, 0.40618176 } },
        { { -0.02350610, -0.38613077, 0.95213810 },  { -0.10075848, 0.59839432, 0.79484085 },   { -0.82782211, 0.46458928, 0.31443180 },   { -0.76351839, 0.33078424, -0.55463632 },  { 0.02784896, 0.33078424, -0.94329540 },   { 0.75491259, 0.46458928, -0.46288636 },   { 0.69060887, 0.59839432, 0.40618176 } },
        { { -0.80899737, 0.35048741, -0.52810823 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.11265140, -0.78330833, -0.61134092 }, { 0.26910779, -0.94870045, 0.16597724 },   { 0.76351839, -0.33078424, 0.55463632 },   { 0.87616979, 0.45252409, 0.16597724 },    { 0.49441060, 0.61791621, -0.61134092 } },
        { { 0.10304296, -0.28934558, -0.98075367 },  { 0.82782211, -0.46458928, -0.31443180 },  { 0.26910779, -0.94870045, 0.16597724 },   { -0.21669700, -0.56680723, 0.79484085 },  { -0.14378748, 0.29919716, 0.94329540 },   { 0.41492683, 0.78330833, 0.46288636 },    { 0.90073163, 0.40141511, -0.16597724 } },
        { { -0.67821392, -0.62418610, -0.45457020 }, { -0.89870007, -0.16539212, 0.40618176 },  { -0.78604867, 0.61791621, 0.01752268 },   { 0.00860580, 0.99980943, 0.01752268 },    { 0.69060887, 0.59839432, 0.40618176 },    { 0.57795747, -0.18491401, 0.79484085 },   { -0.21669700, -0.56680723, 0.79484085 } },
        { { -1.13248875, -1.25206592, -0.30591452 }, { -0.90073163, -0.40141511, 0.16597724 },  { -0.79136735, -0.00000000, -0.61134092 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.68200307, -0.40141511, -0.61134092 },  { 0.57263879, -0.80283022, 0.16597724 },   { -0.21872856, -0.80283022, 0.55463632 } }
    },
    ["斜方截半二十面体"] = {
        { { 0.39104262, 0.13264791, 1.94797420 },    { 0.26070853, 0.00000000, 0.96541756 },    { 0.25612124, 0.26066817, 0.93083512 },    { -0.00458729, 0.26066817, 0.96541756 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.93880588, -0.01719824, 1.74583610 },   { 0.46332768, -0.14111426, 0.87487955 },   { 0.66135954, -0.02156034, 0.74975910 },   { 0.65677226, 0.23910783, 0.71517666 },    { 0.45415311, 0.38022209, 0.80571467 },    { 0.25612124, 0.26066817, 0.93083512 },    { 0.26070853, 0.00000000, 0.96541756 } },
        { { 0.35781988, 0.89459057, 1.69751613 },    { 0.25612124, 0.26066817, 0.93083512 },    { 0.45415311, 0.38022209, 0.80571467 },    { 0.51386686, 0.57366439, 0.63784796 },    { 0.41245387, 0.76710669, 0.49135439 },    { 0.18865047, 0.88666060, 0.42218951 },    { -0.07205807, 0.88666060, 0.45677195 },   { -0.27008993, 0.76710669, 0.58189240 },   { -0.32980368, 0.57366439, 0.74975910 },   { -0.22839069, 0.38022209, 0.89625267 },   { -0.00458729, 0.26066817, 0.96541756 } },
        { { -0.82784529, -0.22053221, 1.79754027 },  { -0.44301952, -0.02156034, 0.89625267 },  { -0.53701012, -0.24988800, 0.80571467 },  { -0.31320671, -0.36944192, 0.87487955 },  { -0.21921612, -0.14111426, 0.96541756 } },
        { { 0.38074749, -0.40824829, 1.87036175 },   { 0.26070853, 0.00000000, 0.96541756 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.21921612, -0.14111426, 0.96541756 },  { -0.31320671, -0.36944192, 0.87487955 },  { -0.24607057, -0.59776958, 0.76296842 },  { -0.04345142, -0.73888384, 0.67243041 },  { 0.21725711, -0.73888384, 0.63784796 },   { 0.43647323, -0.59776958, 0.67243041 },   { 0.53046382, -0.36944192, 0.76296842 },   { 0.46332768, -0.14111426, 0.87487955 } },
        { { -0.45118531, -0.01719824, 1.93021552 },  { -0.21921612, -0.14111426, 0.96541756 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.00458729, 0.26066817, 0.96541756 },   { -0.22839069, 0.38022209, 0.89625267 },   { -0.44760681, 0.23910783, 0.86167023 },   { -0.44301952, -0.02156034, 0.89625267 } },
        { { 1.25248301, 0.65270853, 1.40369911 },    { 0.65677226, 0.23910783, 0.71517666 },    { 0.71648601, 0.43255013, 0.54730996 },    { 0.51386686, 0.57366439, 0.63784796 },    { 0.45415311, 0.38022209, 0.80571467 } },
        { { 1.09412914, -1.09343363, 1.23970975 },   { 0.43647323, -0.59776958, 0.67243041 },   { 0.54051449, -0.70654333, 0.45677195 },   { 0.73854635, -0.58698941, 0.33165150 },   { 0.83253695, -0.35866175, 0.42218951 },   { 0.72849568, -0.24988800, 0.63784796 },   { 0.53046382, -0.36944192, 0.76296842 } },
        { { 1.64028071, -0.18015087, 1.04255131 },   { 0.72849568, -0.24988800, 0.63784796 },   { 0.83253695, -0.35866175, 0.42218951 },   { 0.93374312, -0.30633370, 0.18515792 },   { 0.99345687, -0.11289140, 0.01729122 },   { 0.98886958, 0.14777677, -0.01729122 },   { 0.92173344, 0.37610443, 0.09461991 },    { 0.81769217, 0.48487817, 0.31027837 },    { 0.71648601, 0.43255013, 0.54730996 },    { 0.65677226, 0.23910783, 0.71517666 },    { 0.66135954, -0.02156034, 0.74975910 } },
        { { -0.77724900, 1.41593935, 1.14917174 },   { -0.27008993, 0.76710669, 0.58189240 },   { -0.42959229, 0.81943473, 0.37944326 },   { -0.64880841, 0.67832047, 0.34486081 },   { -0.70852216, 0.48487817, 0.51272751 },   { -0.54901979, 0.43255013, 0.71517666 },   { -0.32980368, 0.57366439, 0.74975910 } },
        { { -1.32376345, 0.50228726, 1.34359451 },   { -0.54901979, 0.43255013, 0.71517666 },   { -0.70852216, 0.48487817, 0.51272751 },   { -0.86518943, 0.37610443, 0.33165150 },   { -0.95918002, 0.14777677, 0.24111349 },   { -0.95459273, -0.11289140, 0.27569593 },  { -0.85317975, -0.30633370, 0.42218951 },  { -0.69367738, -0.35866175, 0.62463865 },  { -0.53701012, -0.24988800, 0.80571467 },  { -0.44301952, -0.02156034, 0.89625267 },  { -0.44760681, 0.23910783, 0.86167023 } },
        { { -0.62979307, -1.44208726, 1.22018782 },  { -0.40273784, -0.70654333, 0.58189240 },  { -0.20011869, -0.84765758, 0.49135439 },  { -0.04345142, -0.73888384, 0.67243041 },  { -0.24607057, -0.59776958, 0.76296842 } },
        { { -0.73308857, -1.09343363, 1.48208636 },  { -0.24607057, -0.59776958, 0.76296842 },  { -0.31320671, -0.36944192, 0.87487955 },  { -0.53701012, -0.24988800, 0.80571467 },  { -0.69367738, -0.35866175, 0.62463865 },  { -0.62654124, -0.58698941, 0.51272751 },  { -0.40273784, -0.70654333, 0.58189240 } },
        { { 0.87104936, 1.68762658, 0.59858403 },    { 0.51366004, 0.81943473, 0.25432281 },    { 0.28985663, 0.93898865, 0.18515792 },    { 0.18865047, 0.88666060, 0.42218951 },    { 0.41245387, 0.76710669, 0.49135439 } },
        { { 1.58953519, -1.04158056, 0.59464367 },   { 0.73854635, -0.58698941, 0.33165150 },   { 0.83975252, -0.53466137, 0.09461991 },   { 0.93374312, -0.30633370, 0.18515792 },   { 0.83253695, -0.35866175, 0.42218951 } },
        { { 0.01934913, -1.61746942, 1.14586833 },   { -0.04345142, -0.73888384, 0.67243041 },  { -0.20011869, -0.84765758, 0.49135439 },  { -0.09607742, -0.95643133, 0.27569593 },  { 0.16463111, -0.95643133, 0.24111349 },   { 0.32129838, -0.84765758, 0.42218951 },   { 0.21725711, -0.73888384, 0.63784796 } },
        { { 0.85730203, -1.69079138, 0.46491517 },   { 0.32129838, -0.84765758, 0.42218951 },   { 0.16463111, -0.95643133, 0.24111349 },   { 0.13035427, -0.99131669, -0.01729122 },  { 0.23156043, -0.93898865, -0.25432281 },  { 0.42959229, -0.81943473, -0.37944326 },  { 0.64880841, -0.67832047, -0.34486081 },  { 0.80547568, -0.56954673, -0.16378480 },  { 0.83975252, -0.53466137, 0.09461991 },   { 0.73854635, -0.58698941, 0.33165150 },   { 0.54051449, -0.70654333, 0.45677195 } },
        { { -1.41924635, 1.21489254, 0.68912204 },   { -0.64880841, 0.67832047, 0.34486081 },   { -0.80547568, 0.56954673, 0.16378480 },   { -0.86518943, 0.37610443, 0.33165150 },   { -0.70852216, 0.48487817, 0.51272751 } },
        { { 0.21886208, 1.85990959, 0.64994741 },    { 0.18865047, 0.88666060, 0.42218951 },    { 0.28985663, 0.93898865, 0.18515792 },    { 0.13035427, 0.99131669, -0.01729122 },   { -0.13035427, 0.99131669, 0.01729122 },   { -0.23156043, 0.93898865, 0.25432281 },   { -0.07205807, 0.88666060, 0.45677195 } },
        { { -0.76756409, 1.78212244, 0.21159714 },   { -0.23156043, 0.93898865, 0.25432281 },   { -0.13035427, 0.99131669, 0.01729122 },   { -0.16463111, 0.95643133, -0.24111349 },  { -0.32129838, 0.84765758, -0.42218951 },  { -0.54051449, 0.70654333, -0.45677195 },  { -0.73854635, 0.58698941, -0.33165150 },  { -0.83975252, 0.53466137, -0.09461991 },  { -0.80547568, 0.56954673, 0.16378480 },   { -0.64880841, 0.67832047, 0.34486081 },   { -0.42959229, 0.81943473, 0.37944326 } },
        { { -1.87442945, -0.46656034, 0.44545665 },  { -0.95459273, -0.11289140, 0.27569593 },  { -0.98886958, -0.14777677, 0.01729122 },  { -0.92173344, -0.37610443, -0.09461991 }, { -0.82032045, -0.56954673, 0.05187366 },  { -0.78604361, -0.53466137, 0.31027837 },  { -0.85317975, -0.30633370, 0.42218951 } },
        { { -1.29237200, -1.37779516, 0.49126721 },  { -0.78604361, -0.53466137, 0.31027837 },  { -0.82032045, -0.56954673, 0.05187366 },  { -0.71627919, -0.67832047, -0.16378480 }, { -0.51366004, -0.81943473, -0.25432281 }, { -0.28985663, -0.93898865, -0.18515792 }, { -0.13035427, -0.99131669, 0.01729122 },  { -0.09607742, -0.95643133, 0.27569593 },  { -0.20011869, -0.84765758, 0.49135439 },  { -0.40273784, -0.70654333, 0.58189240 },  { -0.62654124, -0.58698941, 0.51272751 } },
        { { 1.04996871, 1.41593935, 0.90679513 },    { 0.41245387, 0.76710669, 0.49135439 },    { 0.51386686, 0.57366439, 0.63784796 },    { 0.71648601, 0.43255013, 0.54730996 },    { 0.81769217, 0.48487817, 0.31027837 },    { 0.71627919, 0.67832047, 0.16378480 },    { 0.51366004, 0.81943473, 0.25432281 } },
        { { 1.90870629, 0.50144570, -0.18705194 },   { 0.98886958, 0.14777677, -0.01729122 },   { 0.95459273, 0.11289140, -0.27569593 },   { 0.85317975, 0.30633370, -0.42218951 },   { 0.78604361, 0.53466137, -0.31027837 },   { 0.82032045, 0.56954673, -0.05187366 },   { 0.92173344, 0.37610443, 0.09461991 } },
        { { 1.32664885, 1.41268052, -0.23286250 },   { 0.82032045, 0.56954673, -0.05187366 },   { 0.78604361, 0.53466137, -0.31027837 },   { 0.62654124, 0.58698941, -0.51272751 },   { 0.40273784, 0.70654333, -0.58189240 },   { 0.20011869, 0.84765758, -0.49135439 },   { 0.09607742, 0.95643133, -0.27569593 },   { 0.13035427, 0.99131669, -0.01729122 },   { 0.28985663, 0.93898865, 0.18515792 },    { 0.51366004, 0.81943473, 0.25432281 },    { 0.71627919, 0.67832047, 0.16378480 } },
        { { 1.95049671, -0.14777677, -0.37260958 },  { 0.95918002, -0.14777677, -0.24111349 },  { 0.95459273, 0.11289140, -0.27569593 },   { 0.98886958, 0.14777677, -0.01729122 },   { 0.99345687, -0.11289140, 0.01729122 } },
        { { -0.07863474, -1.94759455, 0.40719202 },  { -0.09607742, -0.95643133, 0.27569593 },  { -0.13035427, -0.99131669, 0.01729122 },  { 0.13035427, -0.99131669, -0.01729122 },  { 0.16463111, -0.95643133, 0.24111349 } },
        { { -1.98477356, 0.11289140, 0.11420487 },   { -0.99345687, 0.11289140, -0.01729122 },  { -0.98886958, -0.14777677, 0.01729122 },  { -0.95459273, -0.11289140, 0.27569593 },  { -0.95918002, 0.14777677, 0.24111349 } },
        { { 0.11291158, 1.98247991, -0.14878731 },   { 0.13035427, 0.99131669, -0.01729122 },   { 0.09607742, 0.95643133, -0.27569593 },   { -0.16463111, 0.95643133, -0.24111349 },  { -0.13035427, 0.99131669, 0.01729122 } },
        { { -1.75527959, -0.91267650, -0.22611600 }, { -0.92173344, -0.37610443, -0.09461991 }, { -0.81769217, -0.48487817, -0.31027837 }, { -0.71627919, -0.67832047, -0.16378480 }, { -0.82032045, -0.56954673, 0.05187366 } },
        { { -1.90524189, 0.04315427, -0.42199456 },  { -0.99345687, 0.11289140, -0.01729122 },  { -0.93374312, 0.30633370, -0.18515792 },  { -0.83253695, 0.35866175, -0.42218951 },  { -0.72849568, 0.24988800, -0.63784796 },  { -0.66135954, 0.02156034, -0.74975910 },  { -0.65677226, -0.23910783, -0.71517666 }, { -0.71648601, -0.43255013, -0.54730996 }, { -0.81769217, -0.48487817, -0.31027837 }, { -0.92173344, -0.37610443, -0.09461991 }, { -0.98886958, -0.14777677, 0.01729122 } },
        { { -0.32006824, -1.91223764, -0.41291583 }, { -0.28985663, -0.93898865, -0.18515792 }, { -0.18865047, -0.88666060, -0.42218951 }, { 0.07205807, -0.88666060, -0.45677195 },  { 0.23156043, -0.93898865, -0.25432281 },  { 0.13035427, -0.99131669, -0.01729122 },  { -0.13035427, -0.99131669, 0.01729122 } },
        { { 1.92574145, -0.46656034, -0.05862808 },  { 0.99345687, -0.11289140, 0.01729122 },   { 0.93374312, -0.30633370, 0.18515792 },   { 0.83975252, -0.53466137, 0.09461991 },   { 0.80547568, -0.56954673, -0.16378480 },  { 0.86518943, -0.37610443, -0.33165150 },  { 0.95918002, -0.14777677, -0.24111349 } },
        { { -1.89146461, 0.50144570, 0.31703279 },   { -0.95918002, 0.14777677, 0.24111349 },   { -0.86518943, 0.37610443, 0.33165150 },   { -0.80547568, 0.56954673, 0.16378480 },   { -0.83975252, 0.53466137, -0.09461991 },  { -0.93374312, 0.30633370, -0.18515792 },  { -0.99345687, 0.11289140, -0.01729122 } },
        { { 1.60617501, 0.76092486, -0.89794682 },   { 0.85317975, 0.30633370, -0.42218951 },   { 0.69367738, 0.35866175, -0.62463865 },   { 0.62654124, 0.58698941, -0.51272751 },   { 0.78604361, 0.53466137, -0.31027837 } },
        { { 1.73392368, -0.21751390, -0.86953134 },  { 0.95918002, -0.14777677, -0.24111349 },  { 0.86518943, -0.37610443, -0.33165150 },  { 0.70852216, -0.48487817, -0.51272751 },  { 0.54901979, -0.43255013, -0.71517666 },  { 0.44760681, -0.23910783, -0.86167023 },  { 0.44301952, 0.02156034, -0.89625267 },   { 0.53701012, 0.24988800, -0.80571467 },   { 0.69367738, 0.35866175, -0.62463865 },   { 0.85317975, 0.30633370, -0.42218951 },   { 0.95459273, 0.11289140, -0.27569593 } },
        { { 0.13731814, 1.72624316, -0.96479231 },   { 0.20011869, 0.84765758, -0.49135439 },   { 0.04345142, 0.73888384, -0.67243041 },   { -0.21725711, 0.73888384, -0.63784796 },  { -0.32129838, 0.84765758, -0.42218951 },  { -0.16463111, 0.95643133, -0.24111349 },  { 0.09607742, 0.95643133, -0.27569593 } },
        { { 0.93675137, -1.46826739, -0.94672260 },  { 0.42959229, -0.81943473, -0.37944326 },  { 0.27008993, -0.76710669, -0.58189240 },  { 0.32980368, -0.57366439, -0.74975910 },  { 0.54901979, -0.43255013, -0.71517666 },  { 0.70852216, -0.48487817, -0.51272751 },  { 0.64880841, -0.67832047, -0.34486081 } },
        { { 0.32733615, -1.75485245, -0.88230223 },  { 0.07205807, -0.88666060, -0.45677195 },  { 0.27008993, -0.76710669, -0.58189240 },  { 0.42959229, -0.81943473, -0.37944326 },  { 0.23156043, -0.93898865, -0.25432281 } },
        { { -1.19817041, 1.20220737, -1.02405129 },  { -0.54051449, 0.70654333, -0.45677195 },  { -0.43647323, 0.59776958, -0.67243041 },  { -0.53046382, 0.36944192, -0.76296842 },  { -0.72849568, 0.24988800, -0.63784796 },  { -0.83253695, 0.35866175, -0.42218951 },  { -0.73854635, 0.58698941, -0.33165150 } },
        { { -0.60286928, 1.47442777, -1.19487433 },  { -0.21725711, 0.73888384, -0.63784796 },  { -0.43647323, 0.59776958, -0.67243041 },  { -0.54051449, 0.70654333, -0.45677195 },  { -0.32129838, 0.84765758, -0.42218951 } },
        { { -0.76984319, -1.63529853, -0.83561562 }, { -0.41245387, -0.76710669, -0.49135439 }, { -0.18865047, -0.88666060, -0.42218951 }, { -0.28985663, -0.93898865, -0.18515792 }, { -0.51366004, -0.81943473, -0.25432281 } },
        { { -0.51415251, -1.40102908, -1.25803541 }, { -0.41245387, -0.76710669, -0.49135439 }, { -0.51386686, -0.57366439, -0.63784796 }, { -0.45415311, -0.38022209, -0.80571467 }, { -0.25612124, -0.26066817, -0.93083512 }, { 0.00458729, -0.26066817, -0.96541756 },  { 0.22839069, -0.38022209, -0.89625267 },  { 0.32980368, -0.57366439, -0.74975910 },  { 0.27008993, -0.76710669, -0.58189240 },  { 0.07205807, -0.88666060, -0.45677195 },  { -0.18865047, -0.88666060, -0.42218951 } },
        { { -1.15117488, -1.46826739, -0.66976354 }, { -0.51366004, -0.81943473, -0.25432281 }, { -0.71627919, -0.67832047, -0.16378480 }, { -0.81769217, -0.48487817, -0.31027837 }, { -0.71648601, -0.43255013, -0.54730996 }, { -0.51386686, -0.57366439, -0.63784796 }, { -0.41245387, -0.76710669, -0.49135439 } },
        { { 0.47312581, 1.33331351, -1.40126383 },   { 0.24607057, 0.59776958, -0.76296842 },   { 0.04345142, 0.73888384, -0.67243041 },   { 0.20011869, 0.84765758, -0.49135439 },   { 0.40273784, 0.70654333, -0.58189240 } },
        { { 0.12603162, 1.00601787, -1.66791260 },   { 0.24607057, 0.59776958, -0.76296842 },   { 0.31320671, 0.36944192, -0.87487955 },   { 0.21921612, 0.14111426, -0.96541756 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.26070853, 0.00000000, -0.96541756 },  { -0.46332768, 0.14111426, -0.87487955 },  { -0.53046382, 0.36944192, -0.76296842 },  { -0.43647323, 0.59776958, -0.67243041 },  { -0.21725711, 0.73888384, -0.63784796 },  { 0.04345142, 0.73888384, -0.67243041 } },
        { { 0.72540962, -0.98726508, -1.56977764 },  { 0.32980368, -0.57366439, -0.74975910 },  { 0.22839069, -0.38022209, -0.89625267 },  { 0.44760681, -0.23910783, -0.86167023 },  { 0.54901979, -0.43255013, -0.71517666 } },
        { { -1.13695474, 0.56841378, -1.53275992 },  { -0.53046382, 0.36944192, -0.76296842 },  { -0.46332768, 0.14111426, -0.87487955 },  { -0.66135954, 0.02156034, -0.74975910 },  { -0.72849568, 0.24988800, -0.63784796 } },
        { { -1.13683774, -0.10235567, -1.62071565 }, { -0.66135954, 0.02156034, -0.74975910 },  { -0.46332768, 0.14111426, -0.87487955 },  { -0.26070853, 0.00000000, -0.96541756 },  { -0.25612124, -0.26066817, -0.93083512 }, { -0.45415311, -0.38022209, -0.80571467 }, { -0.65677226, -0.23910783, -0.71517666 } },
        { { 0.88975584, 1.20220737, -1.30101034 },   { 0.40273784, 0.70654333, -0.58189240 },   { 0.62654124, 0.58698941, -0.51272751 },   { 0.69367738, 0.35866175, -0.62463865 },   { 0.53701012, 0.24988800, -0.80571467 },   { 0.31320671, 0.36944192, -0.87487955 },   { 0.24607057, 0.59776958, -0.76296842 } },
        { { 0.67957600, -0.36302384, -1.82646820 },  { 0.44760681, -0.23910783, -0.86167023 },  { 0.22839069, -0.38022209, -0.89625267 },  { 0.00458729, -0.26066817, -0.96541756 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.21921612, 0.14111426, -0.96541756 },   { 0.44301952, 0.02156034, -0.89625267 } },
        { { -0.39104262, -0.13264791, -1.94797420 }, { -0.26070853, 0.00000000, -0.96541756 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.00458729, -0.26066817, -0.96541756 },  { -0.25612124, -0.26066817, -0.93083512 } },
        { { 1.13695474, -0.56841378, 1.53275992 },   { 0.53046382, -0.36944192, 0.76296842 },   { 0.72849568, -0.24988800, 0.63784796 },   { 0.66135954, -0.02156034, 0.74975910 },   { 0.46332768, -0.14111426, 0.87487955 } },
        { { -0.72540962, 0.98726508, 1.56977764 },   { -0.32980368, 0.57366439, 0.74975910 },   { -0.54901979, 0.43255013, 0.71517666 },   { -0.44760681, 0.23910783, 0.86167023 },   { -0.22839069, 0.38022209, 0.89625267 } },
        { { 0.60286928, -1.47442777, 1.19487433 },   { 0.21725711, -0.73888384, 0.63784796 },   { 0.32129838, -0.84765758, 0.42218951 },   { 0.54051449, -0.70654333, 0.45677195 },   { 0.43647323, -0.59776958, 0.67243041 } },
        { { -0.32733615, 1.75485245, 0.88230223 },   { -0.07205807, 0.88666060, 0.45677195 },   { -0.23156043, 0.93898865, 0.25432281 },   { -0.42959229, 0.81943473, 0.37944326 },   { -0.27008993, 0.76710669, 0.58189240 } },
        { { -1.60617501, -0.76092486, 0.89794682 },  { -0.85317975, -0.30633370, 0.42218951 },  { -0.78604361, -0.53466137, 0.31027837 },  { -0.62654124, -0.58698941, 0.51272751 },  { -0.69367738, -0.35866175, 0.62463865 } },
        { { 1.75527959, 0.91267650, 0.22611600 },    { 0.92173344, 0.37610443, 0.09461991 },    { 0.82032045, 0.56954673, -0.05187366 },   { 0.71627919, 0.67832047, 0.16378480 },    { 0.81769217, 0.48487817, 0.31027837 } },
        { { 1.41924635, -1.21489254, -0.68912204 },  { 0.64880841, -0.67832047, -0.34486081 },  { 0.70852216, -0.48487817, -0.51272751 },  { 0.86518943, -0.37610443, -0.33165150 },  { 0.80547568, -0.56954673, -0.16378480 } },
        { { -1.58953519, 1.04158056, -0.59464367 },  { -0.73854635, 0.58698941, -0.33165150 },  { -0.83253695, 0.35866175, -0.42218951 },  { -0.93374312, 0.30633370, -0.18515792 },  { -0.83975252, 0.53466137, -0.09461991 } },
        { { -1.25248301, -0.65270853, -1.40369911 }, { -0.65677226, -0.23910783, -0.71517666 }, { -0.45415311, -0.38022209, -0.80571467 }, { -0.51386686, -0.57366439, -0.63784796 }, { -0.71648601, -0.43255013, -0.54730996 } },
        { { 0.82784529, 0.22053221, -1.79754027 },   { 0.44301952, 0.02156034, -0.89625267 },   { 0.21921612, 0.14111426, -0.96541756 },   { 0.31320671, 0.36944192, -0.87487955 },   { 0.53701012, 0.24988800, -0.80571467 } }
    },
    ["斜方二十面体"] = {
        { { 0.96711545, 0.70710678, 1.36893938 },    { 0.69985421, 0.00000000, 0.71428571 },    { 0.87481777, 0.46291005, 0.14285714 },    { 0.34992711, 0.92582010, -0.14285714 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.52489066, 0.46291005, 0.71428571 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.40477902, 0.54439355, 0.48008568 },   { 0.58321184, 0.69006556, 0.42857143 },    { 0.53014948, 0.78543027, -0.31943828 },   { 0.59372948, 0.19072943, -0.78173371 },   { 0.71037185, -0.49933613, -0.49601942 },  { 0.76343421, -0.59470084, 0.25199029 },   { 0.69985421, 0.00000000, 0.71428571 } },
        { { -0.26581867, 0.13910483, -0.46870222 },  { -0.34992711, 0.92582010, 0.14285714 },   { 0.38272145, 0.86688146, 0.31943828 },    { 0.20775790, 0.40397141, 0.89086685 },    { -0.52489066, 0.46291005, 0.71428571 } },
        { { -1.53848452, -0.89453933, 0.37705717 },  { -0.89384435, -0.13179079, 0.42857143 },  { -0.94690671, -0.03642608, -0.31943828 }, { -0.47507842, -0.40397141, -0.78173371 }, { 0.04981224, -0.86688146, -0.49601942 },  { 0.10287460, -0.96224618, 0.25199029 },   { -0.36895369, -0.59470084, 0.71428571 } },
        { { -1.22640859, 1.27164705, 0.75441651 },   { -0.60223843, 0.78543027, 0.14285714 },   { -0.93839777, 0.13179079, 0.31943828 },   { -0.45280171, 0.03642608, 0.89086685 },   { -0.11664237, 0.69006556, 0.71428571 } },
        { { 1.66905715, -0.07796849, 0.94788061 },   { 0.69985421, 0.00000000, 0.71428571 },    { 0.76343421, -0.59470084, 0.25199029 },   { 0.93839777, -0.13179079, -0.31943828 },  { 0.87481777, 0.46291005, 0.14285714 } },
        { { 0.35482143, -0.40824829, -0.13086854 },  { 0.69985421, 0.00000000, 0.71428571 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.11664237, 0.69006556, 0.71428571 },   { 0.58321184, 0.69006556, 0.42857143 } },
        { { -0.27866002, 0.75425407, -0.21010010 },  { -0.52489066, 0.46291005, 0.71428571 },   { 0.20775790, 0.40397141, 0.89086685 },    { 0.57145277, -0.24966806, 0.78173371 },   { 0.20249908, -0.84436891, 0.49601942 },   { -0.53014948, -0.78543027, 0.31943828 },  { -0.89384435, -0.13179079, 0.42857143 } },
        { { 0.07574332, 0.26998291, 0.48069082 },    { -0.36895369, -0.59470084, 0.71428571 },  { 0.10287460, -0.96224618, 0.25199029 },   { -0.38272145, -0.86688146, -0.31943828 }, { -0.85454974, -0.49933613, 0.14285714 } },
        { { 0.62511786, 0.54439355, 0.05963204 },    { -0.11664237, 0.69006556, 0.71428571 },   { 0.00000000, 0.00000000, 1.00000000 },    { -0.36895369, -0.59470084, 0.71428571 },  { -0.85454974, -0.49933613, 0.14285714 },  { -0.97119211, 0.19072943, -0.14285714 },  { -0.60223843, 0.78543027, 0.14285714 } },
        { { 1.18783901, -1.35744938, -0.23595975 },  { 0.76343421, -0.59470084, 0.25199029 },   { 0.10287460, -0.96224618, 0.25199029 },   { -0.38272145, -0.86688146, -0.31943828 }, { -0.20775790, -0.40397141, -0.89086685 }, { 0.45280171, -0.03642608, -0.89086685 },  { 0.93839777, -0.13179079, -0.31943828 } },
        { { 0.78130228, -0.37582372, 1.71424379 },   { 0.13891908, -0.24966806, 0.95831485 },   { 0.61074737, -0.61721340, 0.49601942 },   { 0.94690671, 0.03642608, 0.31943828 },    { 0.47507842, 0.40397141, 0.78173371 } },
        { { 0.42468675, 0.01410268, 0.71423731 },    { -0.04981224, 0.86688146, 0.49601942 },   { -0.71037185, 0.49933613, 0.49601942 },   { -0.97119211, 0.19072943, -0.14285714 },  { -0.57145277, 0.24966806, -0.78173371 },  { 0.08910684, 0.61721340, -0.78173371 },   { 0.34992711, 0.92582010, -0.14285714 } },
        { { 1.51954958, 0.19072943, -1.15969818 },   { 0.59372948, 0.19072943, -0.78173371 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.71037185, -0.49933613, -0.49601942 } },
        { { 0.23336844, -0.67285516, -0.42836639 },  { 0.61074737, -0.61721340, 0.49601942 },   { -0.08910684, -0.61721340, 0.78173371 },  { -0.45280171, 0.03642608, 0.89086685 },   { -0.11664237, 0.69006556, 0.71428571 },   { 0.58321184, 0.69006556, 0.42857143 },    { 0.94690671, 0.03642608, 0.31943828 } },
        { { 1.14007498, 0.42313481, -1.35295725 },   { 0.89384435, 0.13179079, -0.42857143 },   { 0.52489066, -0.46291005, -0.71428571 },  { -0.20775790, -0.40397141, -0.89086685 }, { -0.57145277, 0.24966806, -0.78173371 },  { -0.20249908, 0.84436891, -0.49601942 },  { 0.53014948, 0.78543027, -0.31943828 } },
        { { -0.02895594, -1.45674135, 1.25194837 },  { 0.20249908, -0.84436891, 0.49601942 },   { 0.13891908, -0.24966806, 0.95831485 },   { -0.59372948, -0.19072943, 0.78173371 },  { -0.53014948, -0.78543027, 0.31943828 } },
        { { -0.20583291, -0.63442380, 0.49581439 },  { -0.58321184, -0.69006556, -0.42857143 }, { 0.11664237, -0.69006556, -0.71428571 },  { 0.45280171, -0.03642608, -0.89086685 },  { 0.08910684, 0.61721340, -0.78173371 },   { -0.61074737, 0.61721340, -0.49601942 },  { -0.94690671, -0.03642608, -0.31943828 } },
        { { -0.53613424, 0.07304131, 0.63080718 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.61074737, 0.61721340, -0.49601942 },  { -0.13891908, 0.24966806, -0.95831485 },  { 0.59372948, 0.19072943, -0.78173371 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.38272145, 0.86688146, 0.31943828 } },
        { { -0.15930175, -0.49105774, -0.20779013 }, { -0.08910684, -0.61721340, 0.78173371 },  { -0.45280171, 0.03642608, 0.89086685 },   { 0.20775790, 0.40397141, 0.89086685 },    { 0.57145277, -0.24966806, 0.78173371 } },
        { { 0.24341019, -0.29565753, -0.40376923 },  { 0.08910684, 0.61721340, -0.78173371 },   { 0.34992711, 0.92582010, -0.14285714 },   { -0.34992711, 0.92582010, 0.14285714 },   { -0.61074737, 0.61721340, -0.49601942 } },
        { { 0.32512622, 0.60311072, 0.47036481 },    { 0.13891908, -0.24966806, 0.95831485 },   { 0.61074737, -0.61721340, 0.49601942 },   { 0.34992711, -0.92582010, -0.14285714 },  { -0.38272145, -0.86688146, -0.31943828 }, { -0.85454974, -0.49933613, 0.14285714 },  { -0.59372948, -0.19072943, 0.78173371 } },
        { { 0.21544825, 0.49933613, 0.11805495 },    { -0.71037185, 0.49933613, 0.49601942 },   { -0.59372948, -0.19072943, 0.78173371 },  { -0.85454974, -0.49933613, 0.14285714 },  { -0.97119211, 0.19072943, -0.14285714 } },
        { { 0.01300143, 0.38274385, -0.40376923 },   { -0.47507842, -0.40397141, -0.78173371 }, { -0.87481777, -0.46291005, -0.14285714 }, { -0.34992711, -0.92582010, 0.14285714 },  { 0.04981224, -0.86688146, -0.49601942 } },
        { { -1.42505276, 1.07677429, -0.34509289 },  { -0.60223843, 0.78543027, 0.14285714 },   { -0.20249908, 0.84436891, -0.49601942 },  { -0.13891908, 0.24966806, -0.95831485 },  { -0.47507842, -0.40397141, -0.78173371 }, { -0.87481777, -0.46291005, -0.14285714 }, { -0.93839777, 0.13179079, 0.31943828 } },
        { { 0.09695378, 0.60311072, 0.56351582 },    { 0.57145277, -0.24966806, 0.78173371 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.71037185, -0.49933613, -0.49601942 },  { 0.04981224, -0.86688146, -0.49601942 },  { -0.34992711, -0.92582010, 0.14285714 },  { -0.08910684, -0.61721340, 0.78173371 } },
        { { -1.26581784, 0.86204050, -1.15969818 },  { -0.57145277, 0.24966806, -0.78173371 },  { -0.97119211, 0.19072943, -0.14285714 },  { -0.60223843, 0.78543027, 0.14285714 },   { -0.20249908, 0.84436891, -0.49601942 } },
        { { 0.31422761, 0.35442598, 0.29212108 },    { 0.93839777, -0.13179079, -0.31943828 },  { 0.45280171, -0.03642608, -0.89086685 },  { 0.11664237, -0.69006556, -0.71428571 },  { 0.60223843, -0.78543027, -0.14285714 } },
        { { 1.11971859, 1.16671995, 0.83324796 },    { 0.47507842, 0.40397141, 0.78173371 },    { 0.94690671, 0.03642608, 0.31943828 },    { 0.89384435, 0.13179079, -0.42857143 },   { 0.36895369, 0.59470084, -0.71428571 },   { -0.10287460, 0.96224618, -0.25199029 },  { -0.04981224, 0.86688146, 0.49601942 } },
        { { -0.34773591, 0.69531543, 0.29378367 },   { 0.47507842, 0.40397141, 0.78173371 },    { 0.87481777, 0.46291005, 0.14285714 },    { 0.93839777, -0.13179079, -0.31943828 },  { 0.60223843, -0.78543027, -0.14285714 },  { 0.20249908, -0.84436891, 0.49601942 },   { 0.13891908, -0.24966806, 0.95831485 } },
        { { 0.07306849, -0.44979070, 0.31943828 },   { 0.94690671, 0.03642608, 0.31943828 },    { 0.58321184, 0.69006556, 0.42857143 },    { 0.53014948, 0.78543027, -0.31943828 },   { 0.89384435, 0.13179079, -0.42857143 } },
        { { -1.51814034, -0.93110228, 0.37095254 },  { -0.53014948, -0.78543027, 0.31943828 },  { -0.59372948, -0.19072943, 0.78173371 },  { -0.71037185, 0.49933613, 0.49601942 },   { -0.76343421, 0.59470084, -0.25199029 },  { -0.69985421, -0.00000000, -0.71428571 }, { -0.58321184, -0.69006556, -0.42857143 } },
        { { -1.58928992, 0.08972958, -1.07536723 },  { -0.94690671, -0.03642608, -0.31943828 }, { -0.61074737, 0.61721340, -0.49601942 },  { -0.13891908, 0.24966806, -0.95831485 },  { -0.47507842, -0.40397141, -0.78173371 } },
        { { 0.82741846, 1.73156522, 0.08584339 },    { 0.38272145, 0.86688146, 0.31943828 },    { 0.85454974, 0.49933613, -0.14285714 },   { 0.36895369, 0.59470084, -0.71428571 },   { -0.10287460, 0.96224618, -0.25199029 } },
        { { -0.46682989, -0.08016620, 0.29212108 },  { -0.38272145, -0.86688146, -0.31943828 }, { 0.34992711, -0.92582010, -0.14285714 },  { 0.52489066, -0.46291005, -0.71428571 },  { -0.20775790, -0.40397141, -0.89086685 } },
        { { 0.03080517, 0.05382231, 0.55303317 },    { -0.93839777, 0.13179079, 0.31943828 },   { -0.87481777, -0.46291005, -0.14285714 }, { -0.69985421, -0.00000000, -0.71428571 }, { -0.76343421, 0.59470084, -0.25199029 } },
        { { 0.26726124, 0.70710678, -0.34534633 },   { 0.00000000, 0.00000000, -1.00000000 },   { -0.69985421, -0.00000000, -0.71428571 }, { -0.87481777, -0.46291005, -0.14285714 }, { -0.34992711, -0.92582010, 0.14285714 },  { 0.34992711, -0.92582010, -0.14285714 },  { 0.52489066, -0.46291005, -0.71428571 } },
        { { -0.22839041, -1.09831385, -1.55943997 }, { 0.11664237, -0.69006556, -0.71428571 },  { -0.58321184, -0.69006556, -0.42857143 }, { -0.69985421, -0.00000000, -0.71428571 }, { 0.00000000, 0.00000000, -1.00000000 } },
        { { -1.05369611, 0.38494156, 1.55943997 },   { -0.52489066, 0.46291005, 0.71428571 },   { -0.89384435, -0.13179079, 0.42857143 },  { -0.36895369, -0.59470084, 0.71428571 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.22924876, 0.36534763, -0.35164984 },   { 0.71037185, -0.49933613, -0.49601942 },  { 0.04981224, -0.86688146, -0.49601942 },  { 0.10287460, -0.96224618, 0.25199029 },   { 0.76343421, -0.59470084, 0.25199029 } },
        { { 0.34368875, -0.29921350, 0.31943828 },   { -0.53014948, -0.78543027, 0.31943828 },  { -0.58321184, -0.69006556, -0.42857143 }, { -0.94690671, -0.03642608, -0.31943828 }, { -0.89384435, -0.13179079, 0.42857143 } },
        { { -0.04168334, 1.62963000, 0.80738832 },   { 0.38272145, 0.86688146, 0.31943828 },    { -0.10287460, 0.96224618, -0.25199029 },  { -0.76343421, 0.59470084, -0.25199029 },  { -0.93839777, 0.13179079, 0.31943828 },   { -0.45280171, 0.03642608, 0.89086685 },   { 0.20775790, 0.40397141, 0.89086685 } },
        { { -0.43395411, 0.23199647, 0.25990952 },   { -0.20249908, 0.84436891, -0.49601942 },  { -0.13891908, 0.24966806, -0.95831485 },  { 0.59372948, 0.19072943, -0.78173371 },   { 0.53014948, 0.78543027, -0.31943828 } },
        { { -0.19562376, -1.83869103, 0.52082162 },  { -0.34992711, -0.92582010, 0.14285714 },  { 0.34992711, -0.92582010, -0.14285714 },  { 0.61074737, -0.61721340, 0.49601942 },   { -0.08910684, -0.61721340, 0.78173371 } },
        { { 0.85840260, -0.83573757, -1.36893938 },  { 0.11664237, -0.69006556, -0.71428571 },  { 0.00000000, 0.00000000, -1.00000000 },   { 0.36895369, 0.59470084, -0.71428571 },   { 0.85454974, 0.49933613, -0.14285714 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.60223843, -0.78543027, -0.14285714 } },
        { { -0.27795281, -0.27781576, -1.88039069 }, { -0.20775790, -0.40397141, -0.89086685 }, { -0.57145277, 0.24966806, -0.78173371 },  { 0.08910684, 0.61721340, -0.78173371 },   { 0.45280171, -0.03642608, -0.89086685 } },
        { { -0.58399769, 1.82692993, -0.10762071 },  { -0.10287460, 0.96224618, -0.25199029 },  { -0.76343421, 0.59470084, -0.25199029 },  { -0.71037185, 0.49933613, 0.49601942 },   { -0.04981224, 0.86688146, 0.49601942 } },
        { { -0.12291231, 0.36270437, 0.40376923 },   { 0.57145277, -0.24966806, 0.78173371 },   { 0.97119211, -0.19072943, 0.14285714 },   { 0.60223843, -0.78543027, -0.14285714 },  { 0.20249908, -0.84436891, 0.49601942 } },
        { { -0.01300143, -0.38274385, 0.40376923 },  { 0.47507842, 0.40397141, 0.78173371 },    { -0.04981224, 0.86688146, 0.49601942 },   { 0.34992711, 0.92582010, -0.14285714 },   { 0.87481777, 0.46291005, 0.14285714 } },
        { { -0.52880545, -0.07796849, -0.15484575 }, { 0.00000000, 0.00000000, -1.00000000 },   { 0.52489066, -0.46291005, -0.71428571 },  { 0.89384435, 0.13179079, -0.42857143 },   { 0.36895369, 0.59470084, -0.71428571 } }
    },
    ["五角星棱镜"] = {
        { { 1.21170182, 0.95105652, 0.27405869 },   { 0.99874221, 0.00000000, 0.05013971 },    { 0.09537139, 0.42591921, -0.89972058 },   { -0.90337082, 0.42591921, 0.05013971 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.27184559, -1.53991597, 0.05095815 },  { 0.01821432, -0.77049509, 0.63718565 },   { -0.88515650, -0.34457588, -0.31267464 }, { 0.09537139, 0.42591921, -0.89972058 },  { 0.99874221, 0.00000000, 0.05013971 } },
        { { -0.56005088, 0.73493620, -1.58887234 }, { 0.09537139, 0.42591921, -0.89972058 },   { -0.88515650, -0.34457588, -0.31267464 }, { -0.29737125, 0.90211136, -0.31267464 }, { -0.26789987, -0.34457588, -0.89972058 }, { -0.90337082, 0.42591921, 0.05013971 } },
        { { 0.48706003, -0.05068325, -1.48594808 }, { -0.26789987, -0.34457588, -0.89972058 }, { -0.29737125, 0.90211136, -0.31267464 },  { 0.60599957, 0.47619215, 0.63718565 },   { 0.63547095, -0.77049509, 0.05013971 } },
        { { 1.65416448, -0.30901699, 0.73929147 },  { 0.99874221, 0.00000000, 0.05013971 },    { 0.00000000, 0.00000000, 1.00000000 },    { 0.63547095, -0.77049509, 0.05013971 },  { 0.60599957, 0.47619215, 0.63718565 },    { 0.01821432, -0.77049509, 0.63718565 } },
        { { -0.60512931, -0.47660246, 1.36180269 }, { 0.01821432, -0.77049509, 0.63718565 },   { 0.60599957, 0.47619215, 0.63718565 },    { -0.29737125, 0.90211136, -0.31267464 }, { -0.88515650, -0.34457588, -0.31267464 } },
        { { -1.50157797, -0.34350167, 0.27405869 }, { -0.90337082, 0.42591921, 0.05013971 },   { -0.26789987, -0.34457588, -0.89972058 }, { 0.63547095, -0.77049509, 0.05013971 },  { 0.00000000, 0.00000000, 1.00000000 } }
    },
    ["小十二面体"] = {
        { { 0.59480098, 0.70710678, 1.58887234 },    { 0.43646635, 0.00000000, 0.89972058 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.61302070, 0.78847424, 0.05013971 },    { 0.21823318, 0.97460776, -0.05013971 },   { -0.21823318, 0.97460776, 0.05013971 },   { -0.52966304, 0.78847424, 0.31267464 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.39478752, 0.18613352, 0.89972058 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.48480568, -0.28327418, 1.04566311 },   { 0.54118279, -0.40406244, 0.73746507 },   { 0.68757805, -0.62199136, 0.37465073 },   { 0.81973413, -0.57054532, -0.05013971 },  { 0.88717189, -0.26937496, -0.37465073 },  { 0.86413240, 0.16648288, -0.47493015 },   { 0.75941596, 0.57054532, -0.31267464 },   { 0.61302070, 0.78847424, 0.05013971 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.41342686, 0.43585784, 0.79944116 },   { 0.43646635, 0.00000000, 0.89972058 } },
        { { -1.31157967, 0.60809214, 1.32633741 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.86413240, -0.16648288, 0.47493015 },  { -0.55982213, -0.21792892, 0.79944116 },  { -0.39478752, 0.18613352, 0.89972058 } },
        { { -0.18235933, -0.13009425, 1.82431469 },  { -0.39478752, 0.18613352, 0.89972058 },   { -0.55982213, -0.21792892, 0.79944116 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.12063633, -0.87171568, 0.47493015 },  { 0.31583002, -0.87171568, 0.37465073 },   { 0.68757805, -0.62199136, 0.37465073 },   { 0.85261266, -0.21792892, 0.47493015 },   { 0.74789622, 0.18613352, 0.63718565 },    { 0.41342686, 0.43585784, 0.79944116 },   { -0.02303949, 0.43585784, 0.89972058 } },
        { { -0.04793934, -0.19273371, -0.16901124 }, { -0.45510569, -0.62199136, 0.63718565 },  { -0.55982213, -0.21792892, 0.79944116 },  { -0.16503460, -0.40406244, 0.89972058 } },
        { { -0.11487840, -0.21462883, 0.09352369 },  { 0.43646635, 0.00000000, 0.89972058 },    { 0.41342686, 0.43585784, 0.79944116 },    { 0.74789622, 0.18613352, 0.63718565 } },
        { { 0.64889455, -0.31622777, 1.82431469 },   { 0.43646635, 0.00000000, 0.89972058 },    { 0.00000000, 0.00000000, 1.00000000 },    { -0.16503460, -0.40406244, 0.89972058 },  { 0.16943475, -0.65378676, 0.73746507 },   { 0.54118279, -0.40406244, 0.73746507 } },
        { { 0.13529514, 1.14296462, 1.58887234 },    { -0.02303949, 0.43585784, 0.89972058 },   { 0.41342686, 0.43585784, 0.79944116 },    { 0.48086462, 0.73702820, 0.47493015 },    { 0.08607710, 0.92316172, 0.37465073 },    { -0.22535277, 0.73702820, 0.63718565 } },
        { { -0.63365361, -1.23195748, 1.20791862 },  { -0.16503460, -0.40406244, 0.89972058 },  { -0.55982213, -0.21792892, 0.79944116 },  { -0.86413240, -0.16648288, 0.47493015 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.81533398, -0.48730388, -0.31267464 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.08607710, -0.92316172, -0.37465073 }, { 0.21823318, -0.97460776, -0.05013971 },  { 0.31583002, -0.87171568, 0.37465073 },  { 0.16943475, -0.65378676, 0.73746507 } },
        { { -0.87951347, -0.28327418, 1.58887234 },  { -0.16503460, -0.40406244, 0.89972058 },  { 0.00000000, 0.00000000, 1.00000000 },    { -0.02303949, 0.43585784, 0.89972058 },   { -0.22535277, 0.73702820, 0.63718565 },   { -0.52966304, 0.78847424, 0.31267464 },   { -0.81973413, 0.57054532, 0.05013971 },   { -0.98476873, 0.16648288, -0.05013971 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.75941596, -0.57054532, 0.31267464 }, { -0.45510569, -0.62199136, 0.63718565 } },
        { { -0.03063571, -0.19273371, -0.17298680 }, { 0.68757805, -0.62199136, 0.37465073 },   { 0.54118279, -0.40406244, 0.73746507 },   { 0.85261266, -0.21792892, 0.47493015 } },
        { { 1.43034825, 1.09727000, -0.35833774 },   { 0.96172924, 0.26937496, -0.05013971 },   { 0.86413240, 0.16648288, -0.47493015 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.16503460, 0.40406244, -0.89972058 },   { -0.16943475, 0.65378676, -0.73746507 },  { -0.31583002, 0.87171568, -0.37465073 },  { -0.21823318, 0.97460776, 0.05013971 },   { 0.08607710, 0.92316172, 0.37465073 },    { 0.48086462, 0.73702820, 0.47493015 },   { 0.81533398, 0.48730388, 0.31267464 } },
        { { -0.04578829, 0.09392077, -0.23893845 },  { 0.61302070, 0.78847424, 0.05013971 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.48086462, 0.73702820, 0.47493015 } },
        { { -1.83079479, 0.14858670, 0.06645269 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.81973413, 0.57054532, 0.05013971 },   { -0.68757805, 0.62199136, -0.37465073 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.43646635, -0.00000000, -0.89972058 }, { -0.41342686, -0.43585784, -0.79944116 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.61302070, -0.78847424, -0.05013971 }, { -0.75941596, -0.57054532, 0.31267464 }, { -0.86413240, -0.16648288, 0.47493015 } },
        { { -0.77437741, 1.80250280, -0.02261598 },  { -0.21823318, 0.97460776, 0.05013971 },   { -0.31583002, 0.87171568, -0.37465073 },  { -0.68757805, 0.62199136, -0.37465073 },  { -0.81973413, 0.57054532, 0.05013971 },   { -0.52966304, 0.78847424, 0.31267464 } },
        { { -0.05596002, -0.18079386, -0.17941939 }, { -0.98476873, 0.16648288, -0.05013971 },  { -0.81973413, 0.57054532, 0.05013971 },   { -0.88717189, 0.26937496, 0.37465073 } },
        { { 0.77437741, -1.80250280, 0.02261598 },   { 0.21823318, -0.97460776, -0.05013971 },  { 0.52966304, -0.78847424, -0.31267464 },  { 0.81973413, -0.57054532, -0.05013971 },  { 0.68757805, -0.62199136, 0.37465073 },   { 0.31583002, -0.87171568, 0.37465073 } },
        { { -0.06963470, 0.07790178, -0.23893845 },  { -0.96172924, -0.26937496, 0.05013971 },  { -0.86413240, -0.16648288, 0.47493015 },  { -0.75941596, -0.57054532, 0.31267464 } },
        { { 1.40875689, -1.04582396, 0.54768583 },   { 0.85261266, -0.21792892, 0.47493015 },   { 0.54118279, -0.40406244, 0.73746507 },   { 0.16943475, -0.65378676, 0.73746507 },   { -0.12063633, -0.87171568, 0.47493015 },  { -0.21823318, -0.97460776, 0.05013971 },  { -0.08607710, -0.92316172, -0.37465073 }, { 0.22535277, -0.73702820, -0.63718565 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.88717189, -0.26937496, -0.37465073 }, { 0.98476873, -0.16648288, 0.05013971 } },
        { { 1.75895687, 0.60809214, 0.62087267 },    { 0.81533398, 0.48730388, 0.31267464 },    { 0.74789622, 0.18613352, 0.63718565 },    { 0.85261266, -0.21792892, 0.47493015 },   { 0.98476873, -0.16648288, 0.05013971 },   { 0.96172924, 0.26937496, -0.05013971 } },
        { { -1.44331613, 1.09727000, 0.30189504 },   { -0.88717189, 0.26937496, 0.37465073 },   { -0.59710080, 0.48730388, 0.63718565 },   { -0.22535277, 0.73702820, 0.63718565 },   { 0.08607710, 0.92316172, 0.37465073 },    { 0.21823318, 0.97460776, -0.05013971 },   { 0.12063633, 0.87171568, -0.47493015 },   { -0.16943475, 0.65378676, -0.73746507 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.85261266, 0.21792892, -0.47493015 }, { -0.98476873, 0.16648288, -0.05013971 } },
        { { 0.05637471, -0.06800150, 0.24537104 },   { 0.08607710, 0.92316172, 0.37465073 },    { -0.21823318, 0.97460776, 0.05013971 },   { 0.21823318, 0.97460776, -0.05013971 } },
        { { -0.58925534, -1.69961072, 0.78312818 },  { -0.12063633, -0.87171568, 0.47493015 },  { -0.45510569, -0.62199136, 0.63718565 },  { -0.75941596, -0.57054532, 0.31267464 },  { -0.61302070, -0.78847424, -0.05013971 }, { -0.21823318, -0.97460776, 0.05013971 } },
        { { 1.31157967, -0.60809214, -1.32633741 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.39478752, -0.18613352, -0.89972058 },  { 0.55982213, 0.21792892, -0.79944116 },   { 0.86413240, 0.16648288, -0.47493015 },   { 0.88717189, -0.26937496, -0.37465073 } },
        { { -0.02796215, -0.18079386, -0.18585199 }, { 0.86413240, 0.16648288, -0.47493015 },   { 0.96172924, 0.26937496, -0.05013971 },   { 0.75941596, 0.57054532, -0.31267464 } },
        { { 0.05989855, -1.68171454, -0.73929147 },  { 0.21823318, -0.97460776, -0.05013971 },  { -0.21823318, -0.97460776, 0.05013971 },  { -0.61302070, -0.78847424, -0.05013971 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.43646635, -0.00000000, -0.89972058 }, { 0.00000000, -0.00000000, -1.00000000 },  { 0.39478752, -0.18613352, -0.89972058 },  { 0.59710080, -0.48730388, -0.63718565 }, { 0.52966304, -0.78847424, -0.31267464 } },
        { { -0.52825822, 1.18794345, -1.29924483 },  { -0.31583002, 0.87171568, -0.37465073 },  { 0.12063633, 0.87171568, -0.47493015 },   { 0.45510569, 0.62199136, -0.63718565 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.39478752, -0.18613352, -0.89972058 },  { 0.02303949, -0.43585784, -0.89972058 },  { -0.41342686, -0.43585784, -0.79944116 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.85261266, 0.21792892, -0.47493015 }, { -0.68757805, 0.62199136, -0.37465073 } },
        { { -0.04361343, -0.17341462, -0.18982755 }, { -0.16943475, 0.65378676, -0.73746507 },  { 0.12063633, 0.87171568, -0.47493015 },   { -0.31583002, 0.87171568, -0.37465073 } },
        { { 0.17703097, -0.02519521, -0.18982755 },  { -0.54118279, 0.40406244, -0.73746507 },  { -0.68757805, 0.62199136, -0.37465073 },  { -0.85261266, 0.21792892, -0.47493015 } },
        { { -0.63919925, -1.44413498, -1.16408190 }, { -0.48086462, -0.73702820, -0.47493015 }, { -0.41342686, -0.43585784, -0.79944116 }, { 0.02303949, -0.43585784, -0.89972058 },  { 0.22535277, -0.73702820, -0.63718565 },  { -0.08607710, -0.92316172, -0.37465073 } },
        { { 1.47389483, 0.44975706, -1.00182639 },   { 0.75941596, 0.57054532, -0.31267464 },   { 0.96172924, 0.26937496, -0.05013971 },   { 0.98476873, -0.16648288, 0.05013971 },   { 0.81973413, -0.57054532, -0.05013971 },  { 0.52966304, -0.78847424, -0.31267464 },  { 0.22535277, -0.73702820, -0.63718565 },  { 0.02303949, -0.43585784, -0.89972058 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.16503460, 0.40406244, -0.89972058 },  { 0.45510569, 0.62199136, -0.63718565 } },
        { { 0.06309193, -0.09392077, 0.23496289 },   { 0.52966304, -0.78847424, -0.31267464 },  { 0.59710080, -0.48730388, -0.63718565 },  { 0.22535277, -0.73702820, -0.63718565 } },
        { { -1.75895687, -0.60809214, -0.62087267 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.96172924, -0.26937496, 0.05013971 },  { -0.98476873, 0.16648288, -0.05013971 },  { -0.85261266, 0.21792892, -0.47493015 },  { -0.74789622, -0.18613352, -0.63718565 } },
        { { -0.14417840, 0.21462883, -0.03400463 },  { 0.00000000, -0.00000000, -1.00000000 },  { 0.02303949, -0.43585784, -0.89972058 },  { 0.39478752, -0.18613352, -0.89972058 } },
        { { -0.21242820, 0.31622777, -1.92459411 },  { 0.00000000, -0.00000000, -1.00000000 },  { -0.43646635, -0.00000000, -0.89972058 }, { -0.54118279, 0.40406244, -0.73746507 },  { -0.16943475, 0.65378676, -0.73746507 },  { 0.16503460, 0.40406244, -0.89972058 } },
        { { -0.25060912, -0.02849531, -0.06627479 }, { -0.39478752, 0.18613352, 0.89972058 },   { -0.02303949, 0.43585784, 0.89972058 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { -0.06309193, 0.09392077, -0.23496289 },  { -0.52966304, 0.78847424, 0.31267464 },   { -0.22535277, 0.73702820, 0.63718565 },   { -0.59710080, 0.48730388, 0.63718565 } },
        { { 0.19000870, -0.04451430, -0.17298680 },  { 0.31583002, -0.87171568, 0.37465073 },   { -0.12063633, -0.87171568, 0.47493015 },  { 0.16943475, -0.65378676, 0.73746507 } },
        { { -0.04163682, 0.07790178, -0.24537104 },  { 0.88717189, -0.26937496, -0.37465073 },  { 0.81973413, -0.57054532, -0.05013971 },  { 0.98476873, -0.16648288, 0.05013971 } },
        { { -0.05637471, 0.06800150, -0.24537104 },  { -0.08607710, -0.92316172, -0.37465073 }, { -0.21823318, -0.97460776, 0.05013971 },  { 0.21823318, -0.97460776, -0.05013971 } },
        { { 0.17794437, -0.04247473, -0.18585199 },  { -0.48086462, -0.73702820, -0.47493015 }, { -0.81533398, -0.48730388, -0.31267464 }, { -0.61302070, -0.78847424, -0.05013971 } },
        { { -0.24213174, -0.02519521, -0.09352369 }, { 0.16503460, 0.40406244, -0.89972058 },   { 0.55982213, 0.21792892, -0.79944116 },   { 0.45510569, 0.62199136, -0.63718565 } },
        { { 0.11487840, 0.21462883, -0.09352369 },   { -0.43646635, -0.00000000, -0.89972058 }, { -0.74789622, -0.18613352, -0.63718565 }, { -0.41342686, -0.43585784, -0.79944116 } },
        { { 1.22803497, 1.39844036, -0.62087267 },   { 0.75941596, 0.57054532, -0.31267464 },   { 0.45510569, 0.62199136, -0.63718565 },   { 0.12063633, 0.87171568, -0.47493015 },   { 0.21823318, 0.97460776, -0.05013971 },   { 0.61302070, 0.78847424, 0.05013971 } }
    },
    ["大双三斜三十二面体"] = {
        { { 1.46985532, 0.40824829, 1.07868933 },    { 0.94280904, 0.00000000, 0.33333333 },    { 0.23570226, 0.91287093, 0.33333333 },   { 0.00000000, 0.00000000, 1.00000000 } },
        { { 1.52549707, 0.00000000, -1.07868933 },   { 0.61707653, -0.25231132, -0.74535599 },  { 0.47140452, 0.81649658, -0.33333333 },  { 0.94280904, 0.00000000, 0.33333333 } },
        { { 1.42273369, 0.37174803, -0.46132114 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.47140452, -0.81649658, -0.33333333 }, { -0.52704628, -0.40824829, -0.74535599 }, { -0.67271828, 0.66055961, -0.33333333 },  { 0.23570226, 0.91287093, 0.33333333 } },
        { { -0.76274854, -1.32111922, -1.07868933 }, { -0.52704628, -0.40824829, -0.74535599 }, { 0.47140452, -0.81649658, -0.33333333 }, { -0.47140452, -0.81649658, 0.33333333 } },
        { { -0.38942360, -1.41799754, -0.46132114 }, { -0.47140452, -0.81649658, 0.33333333 },  { -0.94280904, 0.00000000, -0.33333333 }, { -0.09003025, 0.66055961, -0.74535599 },  { 0.90842055, 0.25231132, -0.33333333 },   { 0.67271828, -0.66055961, 0.33333333 } },
        { { -0.76274854, 1.32111922, -1.07868933 },  { -0.09003025, 0.66055961, -0.74535599 },  { -0.94280904, 0.00000000, -0.33333333 }, { -0.47140452, 0.81649658, 0.33333333 } },
        { { -1.03331009, 1.04624950, -0.46132114 },  { -0.47140452, 0.81649658, 0.33333333 },   { 0.47140452, 0.81649658, -0.33333333 },  { 0.61707653, -0.25231132, -0.74535599 },  { -0.23570226, -0.91287093, -0.33333333 }, { -0.90842055, -0.25231132, 0.33333333 } },
        { { 1.61552733, -0.66055961, 0.66666667 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.09003025, -0.66055961, 0.74535599 },  { 0.47140452, -0.81649658, -0.33333333 } },
        { { 0.86082812, 0.60150096, 1.12798781 },    { 0.94280904, 0.00000000, 0.33333333 },    { 0.47140452, 0.81649658, -0.33333333 },  { -0.67271828, 0.66055961, -0.33333333 },  { -0.90842055, -0.25231132, 0.33333333 },  { 0.09003025, -0.66055961, 0.74535599 } },
        { { 1.07545695, -0.97324899, 0.52092581 },   { 0.94280904, 0.00000000, 0.33333333 },    { 0.00000000, 0.00000000, 1.00000000 },   { -0.90842055, -0.25231132, 0.33333333 },  { -0.52704628, -0.40824829, -0.74535599 }, { 0.61707653, -0.25231132, -0.74535599 } },
        { { 0.70710678, 1.72936751, 0.00000000 },    { 0.23570226, 0.91287093, 0.33333333 },    { 0.90842055, 0.25231132, -0.33333333 },  { -0.09003025, 0.66055961, -0.74535599 } },
        { { 0.79760783, 0.68311801, 1.12798781 },    { 0.23570226, 0.91287093, 0.33333333 },    { -0.61707653, 0.25231132, 0.74535599 },  { -0.47140452, -0.81649658, 0.33333333 },  { 0.47140452, -0.81649658, -0.33333333 },  { 0.90842055, 0.25231132, -0.33333333 } },
        { { -0.23570226, 1.72936751, 0.66666667 },   { 0.23570226, 0.91287093, 0.33333333 },    { -0.67271828, 0.66055961, -0.33333333 }, { -0.61707653, 0.25231132, 0.74535599 } },
        { { -1.37982507, -1.06880790, 0.66666667 },  { -0.47140452, -0.81649658, 0.33333333 },  { -0.61707653, 0.25231132, 0.74535599 },  { -0.94280904, 0.00000000, -0.33333333 } },
        { { -1.38058683, -0.44474855, 0.52092581 },  { -0.47140452, -0.81649658, 0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 },   { 0.23570226, 0.91287093, 0.33333333 },    { -0.09003025, 0.66055961, -0.74535599 },  { -0.52704628, -0.40824829, -0.74535599 } },
        { { 0.19279364, -1.03230764, 1.12798781 },   { 0.67271828, -0.66055961, 0.33333333 },   { 0.52704628, 0.40824829, 0.74535599 },   { -0.47140452, 0.81649658, 0.33333333 },   { -0.94280904, 0.00000000, -0.33333333 },  { -0.23570226, -0.91287093, -0.33333333 } },
        { { 1.61552733, -0.66055961, 0.66666667 },   { 0.67271828, -0.66055961, 0.33333333 },   { 0.90842055, 0.25231132, -0.33333333 },  { 0.52704628, 0.40824829, 0.74535599 } },
        { { -0.76274854, 1.32111922, -1.07868933 },  { -0.67271828, 0.66055961, -0.33333333 },  { 0.47140452, 0.81649658, -0.33333333 },  { -0.00000000, 0.00000000, -1.00000000 } },
        { { -0.70710678, -1.72936751, -0.00000000 }, { -0.23570226, -0.91287093, -0.33333333 }, { 0.09003025, -0.66055961, 0.74535599 },  { -0.90842055, -0.25231132, 0.33333333 } },
        { { -0.68650414, -1.26206056, 0.55776352 },  { 0.09003025, -0.66055961, 0.74535599 },   { -0.61707653, 0.25231132, 0.74535599 },  { -0.67271828, 0.66055961, -0.33333333 },  { -0.00000000, 0.00000000, -1.00000000 },  { 0.47140452, -0.81649658, -0.33333333 } },
        { { -0.52704628, -0.40824829, -1.74535599 }, { -0.52704628, -0.40824829, -0.74535599 }, { -0.09003025, 0.66055961, -0.74535599 }, { 0.61707653, -0.25231132, -0.74535599 } },
        { { 1.08848105, -1.06880790, -1.07868933 },  { 0.47140452, -0.81649658, -0.33333333 },  { -0.00000000, 0.00000000, -1.00000000 }, { 0.90842055, 0.25231132, -0.33333333 } },
        { { -1.46985532, -0.40824829, -1.07868933 }, { -0.52704628, -0.40824829, -0.74535599 }, { -0.90842055, -0.25231132, 0.33333333 }, { -0.67271828, 0.66055961, -0.33333333 } },
        { { -0.74972444, 1.22556031, 0.55776352 },   { -0.61707653, 0.25231132, 0.74535599 },   { 0.52704628, 0.40824829, 0.74535599 },   { 0.90842055, 0.25231132, -0.33333333 },   { -0.00000000, 0.00000000, -1.00000000 },  { -0.94280904, 0.00000000, -0.33333333 } },
        { { -1.46985532, -0.40824829, -1.07868933 }, { -0.94280904, 0.00000000, -0.33333333 },  { -0.00000000, 0.00000000, -1.00000000 }, { -0.23570226, -0.91287093, -0.33333333 } },
        { { 1.38058683, 0.44474855, -0.52092581 },   { 0.47140452, 0.81649658, -0.33333333 },   { 0.52704628, 0.40824829, 0.74535599 },   { 0.09003025, -0.66055961, 0.74535599 },   { -0.23570226, -0.91287093, -0.33333333 }, { -0.00000000, 0.00000000, -1.00000000 } },
        { { -0.38137427, -1.47705619, 1.07868933 },  { -0.47140452, -0.81649658, 0.33333333 },  { 0.67271828, -0.66055961, 0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 } },
        { { 0.76274854, 1.32111922, 1.07868933 },    { 0.52704628, 0.40824829, 0.74535599 },    { 0.47140452, 0.81649658, -0.33333333 },  { -0.47140452, 0.81649658, 0.33333333 } },
        { { 0.68650414, 1.26206056, -0.55776352 },   { -0.09003025, 0.66055961, -0.74535599 },  { -0.47140452, 0.81649658, 0.33333333 },  { 0.00000000, 0.00000000, 1.00000000 },    { 0.67271828, -0.66055961, 0.33333333 },   { 0.61707653, -0.25231132, -0.74535599 } },
        { { 0.09003025, -0.66055961, 1.74535599 },   { 0.09003025, -0.66055961, 0.74535599 },   { 0.52704628, 0.40824829, 0.74535599 },   { -0.61707653, 0.25231132, 0.74535599 } },
        { { 0.23570226, -1.72936751, -0.66666667 },  { -0.23570226, -0.91287093, -0.33333333 }, { 0.61707653, -0.25231132, -0.74535599 }, { 0.67271828, -0.66055961, 0.33333333 } },
        { { -1.08848105, 1.06880790, 1.07868933 },   { -0.47140452, 0.81649658, 0.33333333 },   { -0.90842055, -0.25231132, 0.33333333 }, { 0.00000000, 0.00000000, 1.00000000 } }
    },
}


local function vector_mod(v)
    return ((v.x ^ 2) + (v.y ^ 2) + (v.z ^ 2)) ^ (1 / 2)
end

local function scale_vector(v, s)
    return { x = v.x * s, y = v.y * s, z = v.z * s }
end

local function sub(d, s)
    return { x = d.x - s.x, y = d.y - s.y, z = d.z - s.z }
end

local function print_vec(o)
    print(("%s %s %s %s"):format(o.x, o.y, o.z, vector_mod(o)))
end

local function get_T_by_center_and_control(center_p, control_p)
    local move = center_p
    local scale_and_rot = sub(control_p, center_p)
    local scale = vector_mod(scale_and_rot)
    local rot = scale_vector(scale_and_rot, 1 / scale)
    local rz = math.asin(rot.y)
    local ry = math.asin(-rot.z / math.cos(rz))
    local T = {
        { scale * math.cos(ry) * math.cos(rz),  -scale * math.cos(ry) * math.sin(rz), scale * math.sin(ry), move.x },
        { scale * math.sin(rz),                 scale * math.cos(rz),                 0,                    move.y },
        { -scale * math.sin(ry) * math.cos(rz), scale * math.sin(ry) * math.sin(rz),  scale * math.cos(ry), move.z },
        { 0,                                    0,                                    0,                    1 },
    }
    return T
end

local function trans(p, T)
    return {
        x = p.x * T[1][1] + p.y * T[1][2] + p.z * T[1][3] + T[1][4],
        y = p.x * T[2][1] + p.y * T[2][2] + p.z * T[2][3] + T[2][4],
        z = p.x * T[3][1] + p.y * T[3][2] + p.z * T[3][3] + T[3][4],
    }
end

local function trans_from_arr(p, T)
    return {
        x = p[1] * T[1][1] + p[2] * T[1][2] + p[3] * T[1][3] + T[1][4],
        y = p[1] * T[2][1] + p[2] * T[2][2] + p[3] * T[2][3] + T[2][4],
        z = p[1] * T[3][1] + p[2] * T[3][2] + p[3] * T[3][3] + T[3][4],
    }
end

local function to_surface_data(T, unit_surface)
    local t_surface = {}
    local normal = nil
    local rpoint = nil
    for i, upoint in ipairs(unit_surface) do
        local tpoint = trans_from_arr(upoint, T)
        if i == 1 then
            normal = tpoint
        elseif i == 2 then
            normal = to_unit_vector(sub(normal, tpoint))
            t_surface[#t_surface + 1] = tpoint
            rpoint = { x = tpoint.x, y = tpoint.y, z = tpoint.z }
        else
            t_surface[#t_surface + 1] = tpoint
        end
    end
    local xs, ys, zs = {}, {}, {}
    for _, tpoint in ipairs(t_surface) do
        xs[#xs + 1] = tpoint.x
        ys[#ys + 1] = tpoint.y
        zs[#zs + 1] = tpoint.z
    end
    t_surface[#t_surface + 1] = rpoint
    return {
        n = normal,
        points = t_surface,
        min = { x = math.min(unpack(xs)), y = math.min(unpack(ys)), z = math.min(unpack(zs)) },
        max = { x = math.max(unpack(xs)), y = math.max(unpack(ys)), z = math.max(unpack(zs)) }
    }
end

local function point_in_surface(surface, p, thick)
    local d = vector_dot(surface.n, vector(surface.points[1], p))
    if math.abs(d) > thick then
        return false
    end
    local check_vector = nil
    local check_normal = nil
    for i, cp in ipairs(surface.points) do
        local new_vector = vector(cp, p)
        if check_vector then
            local new_normal = normal_vec(check_vector, new_vector)
            if check_normal then
                if vector_dot(check_normal, new_normal) < 0 then
                    return false
                end
            end
            check_normal = new_normal
        end
        check_vector = new_vector
    end
    -- print(json.encode(check_normal))
    -- print(json.encode(first_normal))
    -- print(vector_dot(check_normal, first_normal))
    return true
end

local function to_surfaces(T, target_upoly)
    local mins = {}
    local maxs = {}
    local tsurfaces = {}
    for i, usurface in ipairs(target_upoly) do
        local surface_data = to_surface_data(T, usurface)
        mins[#mins + 1] = surface_data.min
        maxs[#maxs + 1] = surface_data.max
        tsurfaces[#tsurfaces + 1] = surface_data
    end
    local xs, ys, zs = {}, {}, {}
    for _, tpoint in ipairs(mins) do
        xs[#xs + 1] = tpoint.x
        ys[#ys + 1] = tpoint.y
        zs[#zs + 1] = tpoint.z
    end
    local min = { x = math.min(unpack(xs)), y = math.min(unpack(ys)), z = math.min(unpack(zs)) }
    xs, ys, zs = {}, {}, {}
    for _, tpoint in ipairs(maxs) do
        xs[#xs + 1] = tpoint.x
        ys[#ys + 1] = tpoint.y
        zs[#zs + 1] = tpoint.z
    end
    local max = { x = math.max(unpack(xs)), y = math.max(unpack(ys)), z = math.max(unpack(zs)) }

    local enclosure = function(p, thickness)
        for surface_i, surface in ipairs(tsurfaces) do
            if point_in_surface(surface, p, thickness) then
                return true
            end
        end
        return false
    end

    return min, max, enclosure
end

coromega:when_called_by_game_menu({
    triggers = { "生成复杂凸多面体", "生成凸多面体" },
    argument_hint = "",
    usage = "",
}):start_new(function(chat)
    local input = chat.msg
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)

    local poly_index_to_poly = {}
    local poly_index = 1
    local ask = "请选择需要生成的复杂多面体序号: "
    for poly_name, poly in pairs(upoly) do
        poly_index_to_poly[poly_index] = poly
        player:say(("[%s: %s]"):format(poly_index, poly_name))
        poly_index = poly_index + 1
    end

    local target_upoly = nil
    while true do
        local num = tonumber(player:ask("请选择需要生成的复杂多面体序号: "))
        if num and poly_index_to_poly[num] then
            target_upoly = poly_index_to_poly[num]
            break
        else
            player:say("已取消")
            return
        end
    end

    local center = query_player_block_pos(player, "中心坐标")
    if center then
        player:say(("%s 坐标为 %s %s %s"):format("中心坐标", center.x, center.y, center.z))
    else
        return
    end
    local control = query_player_block_pos(player, "尺寸和引导坐标")
    if control then
        player:say(("%s 坐标为 %s %s %s"):format("尺寸和引导坐标", control.x, control.y, control.z))
    else
        return
    end
    local block = player:ask("请输入填充物, 例如 air 0")

    local thick = query_player_number(player, "厚度")
    if thick then
        player:say(("%s 为 %s"):format("厚度", thick))
    else
        return
    end

    T = get_T_by_center_and_control(center, control)
    local min, max, check_enclosure = to_surfaces(T, target_upoly)

    -- print(check_enclosure({ x = 742, y = 222, z = 707 }, thick))

    local enclosure = function(start_x, start_y, start_z, end_x, end_y, end_z)
        for x = start_x, end_x do
            for y = start_y, end_y do
                for z = start_z, end_z do
                    if check_enclosure({ x = x, y = y, z = z }, thick) then
                        coromega:send_wo_cmd(("setblock %s %s %s %s"):format(x, y, z, block))
                    end
                end
            end
        end
    end
    fill(min.x, min.y, min.z, max.x, max.y, max.z, enclosure)
end)

-- coromega:start_new(function()
--     coromega:sleep(1)
--     local center = { x = -1000, y = 200, z = -1000 }
--     local control = { x = -1040, y = 200, z = -1040 }
--     T = get_T_by_center_and_control(center, control)
--     local uploy_name = "星形截角立方体"
--     local target_upoly = upoly[uploy_name]

--     local min, max, check_enclosure = to_surfaces(T, target_upoly)

--     local block = "sea_lantern"
--     local thick = 0.8

--     -- print(check_enclosure({ x = 742, y = 222, z = 707 }, thick))

--     local enclosure = function(start_x, start_y, start_z, end_x, end_y, end_z)
--         for x = start_x, end_x do
--             for y = start_y, end_y do
--                 for z = start_z, end_z do
--                     if check_enclosure({ x = x, y = y, z = z }, thick) then
--                         coromega:send_wo_cmd(("setblock %s %s %s %s"):format(x, y, z, block))
--                     end
--                 end
--             end
--         end
--     end
--     fill(min.x, min.y, min.z, max.x, max.y, max.z, enclosure)
-- end)

coromega:run()
