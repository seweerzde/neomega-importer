-- ORIG_VERSION_HASH: fb2680e591ef81ec847d025c1a58bf0f
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)

local db = coromega:key_value_db("聚落数据")

local regions = {}
db:iter(function(k, v)
    regions[k] = v
    return true
end)

local function handle_player_position(pos, player, yRot)
    local player_name = player:name()
    local is_op = player:is_op()
    -- coromega:print(("%s @ %s %s %s, %s"):format(player_name, pos.x, pos.y, pos.z, yRot))
    for region_name, region_info in pairs(regions) do
        local r2 = (pos.x - region_info.center.x) ^ 2 + (pos.z - region_info.center.z) ^ 2
        if r2 < region_info.effect_inner_r2 then
            if region_info.members[player_name] or is_op then
                coromega:send_wo_cmd(("title @a[name=%s,tag=!雪球菜单] actionbar §6§l聚落:%s"):format(player_name, region_name))
            else
                coromega:send_wo_cmd(("tp %s %s"):format(player_name, coromega.config["遣返坐标"]))
            end
        elseif r2 < region_info.effect_outer_r2 then
            coromega:send_wo_cmd(("title @a[name=%s,tag=!雪球菜单] actionbar §6§l聚落:%s§7:边缘"):format(player_name, region_name))
            if not region_info.members[player_name] and not is_op then
                coromega:send_wo_cmd(("title @a[name=%s,tag=!雪球菜单] title §c§l请离开此聚落"):format(player_name, region_name))
            end
        end
    end
end

coromega:start_new(function()
    while true do
        coromega:sleep(1.5)
        local resp = coromega:send_ws_cmd("querytarget @a", true)
        local playerqs = json.decode(resp.OutputMessages[1].Parameters[1])
        for _, playerq in pairs(playerqs) do
            -- coromega:info_out(json.encode(playerq))
            local player = coromega:get_player_by_uuid_string(playerq.uniqueId)
            local player_pos = playerq.position
            if playerq.dimension == 0 then
                handle_player_position(player_pos, player, playerq.yRot)
                            end
        end
            end
end)

local function query_player_number(player, hint)
    while true do
        local num = tonumber(player:ask(("请输入[%s]:"):format(hint)))
        if num then
            return num
        else
            player:say("已取消")
            return
        end
    end
end

coromega:when_called_by_game_menu({
    triggers = { "保护此聚落" },
    argument_hint = "",
    usage = "对一片区域施加保护",
}):start_new(function(chat)
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)
    if not player:is_op() then
        player:say("无权限")
        return
    end
    local pos = nil
    pos = player:get_pos()
    if pos.dimension ~= 0 then
        player:say("只能在主世界使用")
        return
    end
    local name = player:ask("请输入此聚落的名字,或取消:")
    if regions[name] then
        player:say("名称冲突")
        return
    end
    if name == "取消" then
        player:say("已取消")
        return
    end
    local effect_inner = query_player_number(player, "生效半径")
    local effect_outer = 50
    --  query_player_number(player, "缓冲范围,建议50")
    effect_outer = effect_inner + effect_outer

    for old_region_name, old_region_info in pairs(regions) do
        local r2 = (pos.position.x - old_region_info.center.x) ^ 2 + (pos.position.z - old_region_info.center.z) ^ 2
        if r2 < (old_region_info.effect_outer + effect_outer) ^ 2 then
            player:say(("与聚落: %s 范围冲突"):format(old_region_name))
            return
        end
    end

    local info = {
        center = pos.position,
        effect_inner = effect_inner,
        effect_outer = effect_outer,
        effect_inner_r2 = effect_inner ^ 2,
        effect_outer_r2 = effect_outer ^ 2,
        player_admins = {},
        members = {},
    }
    db:set(name, info)
    regions[name] = info
    player:say("聚落添加ok了")
end)

local function to_select_enclosure(strs, player)
    table.sort(strs)
    local targets = {}
    for i, str in pairs(strs) do
        player:say(("[%s]: %s"):format(i, str))
        targets[tostring(i)] = str
        targets[str] = str
    end
    return targets
end

coromega:when_called_by_game_menu({
    triggers = { "添加聚落管理", "添加聚落协管" },
    argument_hint = "",
    usage = "为一个聚落添加非OP协管",
}):start_new(function(chat)
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)
    if not player:is_op() then
        player:say("无权限")
        return
    end
    local region_names = {}
    for region_name, _ in pairs(regions) do
        region_names[#region_names + 1] = region_name
    end
    local targets = to_select_enclosure(region_names, player)
    local target_region = nil
    while not target_region do
        local input = player:ask("选择要被添加的目标聚落，或取消:")
        if input == "取消" then
            return
        end
        target_region = targets[input]
        if not target_region then
            player:say("无效输入")
        end
    end

    local names = {}
    for _, player in ipairs(coromega:get_all_online_players()) do
        names[#names + 1] = player:name()
    end
    targets = to_select_enclosure(names, player)
    local target_player = nil
    while not target_player do
        local input = player:ask("选择要被添加的非 op 协管，或取消:")
        if input == "取消" then
            return
        end
        target_player = targets[input]
        if not target_player then
            player:say("无效输入")
        end
    end
    local region = regions[target_region]
    if region.player_admins[target_player] then
        player:say("已经是协管了")
        return
    end
    region.player_admins[target_player] = true
    region.members[target_player] = true
    db:set(target_region, region)
    player:say("协管添加ok了")
end)

coromega:when_called_by_game_menu({
    triggers = { "添加聚落成员" },
    argument_hint = "",
    usage = "为一个聚落添加玩家成员",
}):start_new(function(chat)
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)
    local is_op = player:is_op()
    local region_names = {}
    for region_name, region_info in pairs(regions) do
        if is_op or region_info.player_admins[player_name] then
            region_names[#region_names + 1] = region_name
        end
    end
    if #region_names == 0 then
        player:say("无权限")
        return
    end
    local targets = to_select_enclosure(region_names, player)
    local target_region = nil
    while not target_region do
        local input = player:ask("选择要被添加的目标聚落，或取消:")
        if input == "取消" then
            return
        end
        target_region = targets[input]
        if not target_region then
            player:say("无效输入")
        end
    end

    local names = {}
    for _, player in ipairs(coromega:get_all_online_players()) do
        names[#names + 1] = player:name()
    end
    targets = to_select_enclosure(names, player)
    local target_player = nil
    while not target_player do
        local input = player:ask("选择要被添加的玩家，或取消:")
        if input == "取消" then
            return
        end
        target_player = targets[input]
        if not target_player then
            player:say("无效输入")
        end
    end
    local region = regions[target_region]
    if region.members[target_player] then
        player:say("已经是成员了")
        return
    end
    region.members[target_player] = true
    db:set(target_region, region)
    player:say("成员添加ok了")
end)

coromega:when_called_by_game_menu({
    triggers = { "移除聚落成员" },
    argument_hint = "",
    usage = "移除一个聚落的玩家成员",
}):start_new(function(chat)
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)
    local is_op = player:is_op()
    local region_names = {}
    for region_name, region_info in pairs(regions) do
        if is_op or region_info.player_admins[player_name] then
            region_names[#region_names + 1] = region_name
        end
    end
    if #region_names == 0 then
        player:say("无权限")
        return
    end
    local targets = to_select_enclosure(region_names, player)
    local target_region = nil
    while not target_region do
        local input = player:ask("选择要被移除成员的目标聚落，或取消:")
        if input == "取消" then
            return
        end
        target_region = targets[input]
        if not target_region then
            player:say("无效输入")
        end
    end
    local region=regions[target_region]
    local names = {}
    for name, is_in in pairs(region.members) do
        if is_in then
            names[#names + 1] = name
        end
    end
    targets = to_select_enclosure(names, player)
    local target_player = nil
    while not target_player do
        local input = player:ask("选择要被移除的玩家，或取消:")
        if input == "取消" then
            return
        end
        target_player = targets[input]
        if not target_player then
            player:say("无效输入")
        end
    end
    region.members[target_player] = nil
    region.player_admins[target_player] = nil
    db:set(target_region, region)
    player:say("成员删除ok了")
end)

coromega:when_called_by_game_menu({
    triggers = { "前往聚落" },
    argument_hint = "",
    usage = "前往指定聚落",
}):start_new(function(chat)
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)
    local is_op = player:is_op()
    local region_names = {}
    for region_name, region_info in pairs(regions) do
        if is_op or region_info.members[player_name] then
            region_names[#region_names + 1] = region_name
        end
    end
    if #region_names == 0 then
        player:say("无权限")
        return
    end
    local targets = to_select_enclosure(region_names, player)
    local target_region = nil
    while not target_region do
        local input = player:ask("选择要前往目标聚落，或取消:")
        if input == "取消" then
            return
        end
        target_region = targets[input]
        if not target_region then
            player:say("无效输入")
        end
    end
    local target_region = regions[target_region]
    coromega:send_wo_cmd(("tp %s %s %s %s"):format(player_name, target_region.center.x, target_region.center.y,
        target_region.center.z))
end)

coromega:when_called_by_game_menu({
    triggers = { "移除聚落" },
    argument_hint = "",
    usage = "移除指定聚落 (可恢复)",
}):start_new(function(chat)
    local player_name = chat.name
    local player = coromega:get_player_by_name(player_name)
    local is_op = player:is_op()
    if not is_op then
        player:say("无权限")
        return
    end
    local region_names = {}
    for region_name, region_info in pairs(regions) do
        if is_op or region_info.members[player_name] then
            region_names[#region_names + 1] = region_name
        end
    end
    local targets = to_select_enclosure(region_names, player)
    local target_region = nil
    while not target_region do
        local input = player:ask("选择要移除的目标聚落，或取消:")
        if input == "取消" then
            return
        end
        target_region = targets[input]
        if not target_region then
            player:say("无效输入")
        end
    end
    db:delete(target_region)
    regions[target_region]=nil
    player:say("移除完成")
end)


coromega:run()
