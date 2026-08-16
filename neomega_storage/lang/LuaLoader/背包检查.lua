-- ORIG_VERSION_HASH: 9b667c33ec3af49e2c37242e31518ca0
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)

--- @param inventory_item table 包内一格物品信息
function formate_inventory_item(inventory_item)
    local output=(("%-2d个 %s[特殊值=%d]"):format(inventory_item.stackSize,coromega:translate(inventory_item.id),inventory_item.aux))
    if #inventory_item.enchantments>0 then
        for key,value in ipairs(inventory_item.enchantments) do   
            output=output..("\n  附魔: %d级 %s"):format(value.level,value.name)
        end 
    end
    return output
end

--- @param inventory table 战利品（背包）信息
function formate_inventory(inventory)
    local output=(("背包物品: 共计%d个"):format(#inventory.slots))
    for key, value in ipairs(inventory.slots) do      
        output=output.."\n"..formate_inventory_item(value)
    end 
    return output
end

coromega:when_called_by_terminal_menu({
    triggers = { "查包" ,"checkbag"},
    argument_hint = "玩家名",
    usage = "检查玩家背包",
}):start_new(function(input)
    local player_name=input[1]
    while not player_name or player_name == "" do
        player_name = coromega:input("请输入要查询的玩家名：")
        if not player_name or player_name == "" then
            coromega:print("玩家名不能为空")
        end
    end
    print(formate_inventory(coromega:get_player_by_name(player_name):get_inventory()))
end)

local function display_candidates_and_get_selection_resolver_enclosure(disp)
    local candidates = coromega:get_all_online_players()
    local selectable_candidates = {}
    for i, candidate in pairs(candidates) do
        local idx = ("%s"):format(i)
        local name = candidate:name()
        selectable_candidates[idx] = name
        disp(("%s: %s"):format(idx, name))
    end
    return function(selection)
        local seleted_candidate = selectable_candidates[selection]
        if seleted_candidate then
            return seleted_candidate
        else
            return selection
        end
    end
end

coromega:when_called_by_game_menu({
    triggers = { "查包" ,"checkbag","背包检查" },
    argument_hint = "玩家名",
    usage = "检查玩家背包",
}):start_new(function(chat)
    local caller_name = chat.name
    local input = chat.msg
    local caller = coromega:get_player_by_name(caller_name)
    if not caller:is_op() then
        caller:say("抱歉，你不是 OP")
        return
    end
    local player_name = input[1]
    while not player_name or player_name == "" do
        local resolver = display_candidates_and_get_selection_resolver_enclosure(function(info) caller:say(info) end)
        player_name = resolver(caller:ask("请输入目标玩家名, 或输入序号: "))
        if not player_name or player_name == "" then
            caller:say("玩家名不能为空")
        end
        if player_name == "取消" then 
            return
        end 
    end

    local inventory_str=formate_inventory(coromega:get_player_by_name(player_name):get_inventory())
    for line in string.gmatch(inventory_str, "[^\n]+") do
        caller:say(line)
    end    
end)

local qq_check_permission = coromega.config["从QQ接受检查指令"]
local qq_check_matcher = {}
for who, format in pairs(qq_check_permission) do
    local matcher_str = format:gsub("玩家名", ""):gsub("^%s*(.-)%s*$", "%1")
    local resp_target = who:sub(who:find("@") + 1)
    local matchers = qq_check_matcher[who]
    if not matchers then
        matchers = {}
        qq_check_matcher[who] = matchers
    end
    if not qq_check_matcher[who] then
        qq_check_matcher[who] = {}
    end
    matchers[#matchers + 1] = matcher_str
end

coromega:when_receive_filtered_cqhttp_message_from_default():start_new(function(source, name, message)
    local who = ("%s@%s"):format(name, source)    
    local matchers = qq_check_matcher[who]
    if matchers then
        for _, matcher_str in pairs(matchers) do
            if message:sub(1, matcher_str:len()) == matcher_str then
                local cmd = message:sub(matcher_str:len() + 1)
                cmd = cmd:gsub("^%s*(.-)%s*$", "%1")
                local args = {}
                for arg in cmd:gmatch("%S+") do
                    args[#args + 1] = arg
                end
                local player_name = args[1]
                if not player_name then
                    coromega:send_cqhttp_message(source, "玩家名不能为空")
                    return
                end
                local inventory=formate_inventory(coromega:get_player_by_name(player_name):get_inventory())
                coromega:send_cqhttp_message(source,inventory)
            end
        end
    end
end)

coromega:run()
