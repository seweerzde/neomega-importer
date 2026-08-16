-- ORIG_VERSION_HASH: 73078ec341b62e4cd32225172c79a581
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
local ban_trigger = config["封禁菜单触发词"]
local unban_trigger = config["解封菜单触发词"]
local qq_ban_permission = config["从QQ接受封禁指令"]
local qq_unban_permission = config["从QQ接受解封指令"]
local slow_ban = config["等待玩家进服再封禁以显示时间"]
local db_head_ban_time = "ban_until:"
local db_head_ban_reson = "ban_reason:"
local cmds = omega.cmds
-- db 为数据库操作
local db = omega.storage.get_kv_db(config["数据文件名"])
local qq_ban_matcher = {}
for who, format in pairs(qq_ban_permission) do
    -- who is something like "2401PT@好友:1634268014"
    -- format is something like "#ban 玩家名 秒数 原因"
    -- then replace 玩家名/秒数/原因 with .+
    local matcher_str = who .. ">" .. format:gsub("玩家名", ""):gsub("秒数", ""):gsub("原因", ""):gsub(
        "^%s*(.-)%s*$", "%1")
    -- 2401PT#1634268014@好友:1634268014 -> 好友:1634268014
    local resp_target = who:sub(who:find("@") + 1)
    qq_ban_matcher[#qq_ban_matcher + 1] = { matcher_str, resp_target }
end

local qq_unban_matcher = {}
for who, format in pairs(qq_unban_permission) do
    local matcher_str = who .. ">" .. format:gsub("玩家名", ""):gsub("^%s*(.-)%s*$", "%1")
    local resp_target = who:sub(who:find("@") + 1)
    qq_unban_matcher[#qq_unban_matcher + 1] = { matcher_str, resp_target }
end

local TERM_RED = "\27[31m"

local ban_block_name = config["封禁命令块名"]
if config["封禁命令块格式"] ~= "tell @a[tag=omega_bot] 玩家名 秒数 原因" then
    -- raise error
    error(TERM_RED .. "命令块封禁命令格式 并不是一个可配置的选项, 只是告诉你该怎么填命令块而已，若希望修改，请修改对应lua文件",
        0)
end
local unban_block_name = config["解封命令块名"]
if config["解封命令块格式"] ~= "tell @a[tag=omega_bot] 玩家名" then
    -- raise error
    error(TERM_RED .. "命令块解封命令格式 并不是一个可配置的选项, 只是告诉你该怎么填命令块而已，若希望修改，请修改对应lua文件",
        0)
end

local function get_db_user_name(name)
    return db_head_ban_time .. name
end
local function get_db_ban_reason(name)
    return db_head_ban_reson .. name
end

local take_num_from_string = function(str, options)
    for _, opt in pairs(options) do
        local num = str:match("(%d+)" .. opt)
        if num then
            return tonumber(num)
        end
    end
    return 0
end

-- return time in seconds and ok(bool)
local function parse_natural_positive_time_string(time_string)
    -- time string can be a single number, or a string like "1d2h3m4s", or chinese like "1天2小时3分钟4秒"
    local time_seconds = 0
    local ok = false
    -- try to parse as a single number
    local time_num = tonumber(time_string)
    if time_num then
        time_seconds = time_num
    else
        time_seconds = time_seconds + take_num_from_string(time_string, { "d", "D", "天" }) * 86400
        time_seconds = time_seconds + take_num_from_string(time_string, { "h", "H", "小时", "时" }) * 3600
        time_seconds = time_seconds + take_num_from_string(time_string, { "m", "M", "分钟", "分" }) * 60
        time_seconds = time_seconds + take_num_from_string(time_string, { "s", "S", "秒" })
    end
    if time_seconds > 0 then
        ok = true
    end
    return time_seconds, ok
end

local function ban_player(player_name, time_until, reason)
    local ban_until_time_str = os.date("%Y-%m-%d %H:%M:%S", time_until)
    local reason = ("您已经被封禁\n原因:%s\n解封时间:%s"):format(reason, ban_until_time_str)
    cmds.send_ws_cmd(("kick %s %s"):format(player_name, reason))
end

local function handle_ban_cmd(args, onResult)
    -- args should be [玩家名, 秒数, 原因]
    if not args[1] then
        onResult("没有参数:玩家")
        return
    end
    if not args[2] then
        args[2] = "86400"
    end
    if not args[3] then
        args[3] = "未指定"
    end
    local ban_time_num, ok = parse_natural_positive_time_string(args[2])
    if not ok then
        onResult("无效时间 请输入 数字 或 x天y时")
        return
    end
    --获取当前时间戳 与 封禁秒数相加 获取解封时间
    local now_time_num = os.time()
    local ban_until_time = ban_time_num + now_time_num
    local ban_until_time_str = os.date("%Y-%m-%d %H:%M:%S", ban_until_time)
    db:set(get_db_user_name(args[1]), tostring(ban_until_time))
    db:set(get_db_ban_reason(args[1]), args[3])
    -- immediately ban if player is online
    ban_player(args[1], ban_until_time, args[3])
    if onResult then
        onResult(("已封禁: %s 到: %s 原因: %s"):format(args[1], ban_until_time_str, args[3] or ""))
    end
end

local function handle_unban_cmd(args, onResult)
    --如果不存在通讯方式返回
    if not onResult then
        return
    end
    -- args should be [玩家名]
    if not args[1] then
        onResult("请输入玩家名")
        return
    end
    --获取玩家名字
    local user_name       = args[1]
    -- 获取数据库中 ban_until:xxxx 与 ban_reason:xxxx 来获取对应的时间戳与
    local db_user_name    = get_db_user_name(user_name)
    local db_reason_key   = get_db_ban_reason(user_name)
    --获取对应的数据库value
    local user_time_value = db:get(db_user_name)
    local reason_value    = db:get(db_reason_key)
    --判断玩家是否存在
    if not user_time_value then
        onResult(("没有找到封禁玩家%s"):format(user_name))
        return
    end
    --判断是否重复解封
    if user_time_value == "" then
        onResult(("玩家:%s已经达到解封时间解封,无需重复解封"):format(user_name))
        return
    end
    --获取其原本封禁时间
    local ban_until_time_str = os.date("%Y-%m-%d %H:%M:%S", tonumber(user_time_value))
    onResult(("已解封 %s(%s) 其原本解封时间为:%s"):format(user_name, reason_value, ban_until_time_str))
    db:set(db_user_name, "")
    --if not db_reason_key then
    --  onResult(("没有找到玩家%s封禁原因"):format(args[1]))
    --    return
    --end
    db:set(db_reason_key, "")
end

cbs = {}
local mux_poller = omega.listen.make_mux_poller()
omega.cmds.send_ws_cmd("tag @s add omega_bot")
cbs[omega.players.make_player_change_poller()] = function(event)
    local player, action = event.player, event.action
    local name, found = player:get_username()
    if not found then
        return
    end
    --如果下线
    if action == "offline" then
        return
    end
    local ban_until_str = db:get(get_db_user_name(name))
    local ban_until = tonumber(ban_until_str)
    -- 如果不是数字 则不接受处理
    if ban_until == nil then
        return
    end
    --如果大于当前时间戳 处理 如果小于等于当前时间戳则解封
    local now_time_num = os.time()
    if ban_until <= now_time_num then
        db:set(get_db_user_name(name), "")
        db:set(get_db_ban_reason(name), "")
        return
    else
        local ban_reason = db:get(get_db_ban_reason(name))
        if action == "exist" or (not slow_ban) then
            ban_player(name, ban_until, ban_reason)
        else -- slow ban
            mux_poller:event_after(4.0, function()
                ban_player(name, ban_until, ban_reason)
            end)
        end
    end
end

cbs[omega.players.make_specific_command_block_tell_poller(ban_block_name)] = function(game_chat)
    handle_ban_cmd(game_chat.msg, function() end)
end

cbs[omega.players.make_specific_command_block_tell_poller(unban_block_name)] = function(game_chat)
    handle_unban_cmd(game_chat.msg, function() end)
end

local ban_backend_poller = omega.menu.add_backend_menu_entry({
    triggers = ban_trigger,
    argument_hint = "[玩家名] [秒数] [原因]",
    usage = "封禁玩家",
})

local ban_game_poller = omega.menu.add_game_menu_entry({
    triggers = ban_trigger,
    argument_hint = "[玩家名] [秒数] [原因]",
    usage = "封禁玩家",
})

local unban_backend_poller = omega.menu.add_backend_menu_entry({
    triggers = unban_trigger,
    argument_hint = "[玩家名]",
    usage = "解封玩家",
})

local unban_game_poller = omega.menu.add_game_menu_entry({
    triggers = unban_trigger,
    argument_hint = "[玩家名] [秒数] [原因]",
    usage = "解封玩家",
})
cbs[ban_backend_poller] = function(cmds)
    handle_ban_cmd(cmds, function(result)
        print(result)
    end)
end

local function ask_for_ban_reason_and_ban(disp, ask, player, time)
    disp("请输入封禁原因")
    ask(function(resp)
        if resp == nil or resp == "" then
            ask_for_ban_reason_and_ban(disp, ask, player, time)
        end
        handle_ban_cmd({ player, time, resp }, function(result)
            disp(result)
        end)
    end)
end

local function ask_for_ban_time_and_ban(disp, ask, player)
    disp("请输入封禁时间, 可以是数字或x天y时的形式")
    ask(function(resp)
        if resp == nil or resp == "" then
            ask_for_ban_time_and_ban(disp, ask, player)
        end
        local ban_time_num, ok = parse_natural_positive_time_string(resp)
        if not ok then
            disp("无效时间 请输入 数字 或 x天y时")
            ask_for_ban_time_and_ban(disp, ask, player)
        end
        disp(("将被封禁: %s (%ss)"):format(resp, ban_time_num))
        ask_for_ban_reason_and_ban(disp, ask, player, ban_time_num)
    end)
end

local function ask_for_player_name_and_ban(disp, ask)
    disp("请选择要封禁玩家/或输入名字")
    local all_players = omega.players.get_all_online_players()
    local replace_if_match = {}
    for i, player in pairs(all_players) do
        local player_name, found = player:get_username()
        disp(("%s: %s"):format(i, player_name))
        replace_if_match[("%s"):format(i)] = player_name
    end
    ask(function(resp)
        if resp == nil or resp == "" then
            ask_for_player_name_and_ban(disp, ask)
        end
        local player_name = replace_if_match[resp]
        if player_name == nil then
            player_name = resp
        end
        disp(("你选择了: %s"):format(player_name))
        ask_for_ban_time_and_ban(disp, ask, player_name)
    end)
end

cbs[omega.players.resp] = function(event)
    event.cb(event.output)
end

cbs[ban_game_poller] = function(chat)
    local disp = function(msg) omega.players.say_to(chat.name, msg) end
    local ask = function(on_resp)
        omega.players.intercept_just_next_input(chat.name, function(chat) on_resp(chat.msg[1]) end)
    end
    local msg = chat.msg
    -- if no msg[1] then ask for player name
    if not msg[1] then
        ask_for_player_name_and_ban(disp, ask)
        return
    elseif not msg[2] then
        ask_for_ban_time_and_ban(disp, ask, msg[1])
        return
    elseif not msg[3] then
        ask_for_ban_reason_and_ban(disp, ask, msg[1], msg[2])
        return
    else
        handle_ban_cmd(msg, disp)
    end
end
cbs[unban_backend_poller] = function(cmds)
    handle_unban_cmd(cmds, function(result)
        print(result)
    end)
end
cbs[unban_game_poller] = function(chat)
    handle_unban_cmd(chat.msg, function(result)
        omega.players.say_to(chat.name, result)
    end)
end
cbs[omega.cqhttp.make_default_message_poller()] = function(qq_msg)
    local qq_str = ("%s@%s>%s"):format(qq_msg.name, qq_msg.source, qq_msg.msg)
    for _, macher_and_target in pairs(qq_ban_matcher) do
        local matcher_str = macher_and_target[1] -- perfix like "2401PT@好友:1634268014>#ban
        local resp_target = macher_and_target[2]
        -- take 玩家名 秒数 原因 from qq_str by matcher_str
        if qq_str:sub(1, matcher_str:len()) == matcher_str then
            local cmd = qq_str:sub(matcher_str:len() + 1)
            -- trim space
            cmd = cmd:gsub("^%s*(.-)%s*$", "%1")
            -- split by space
            local args = {}
            for arg in cmd:gmatch("%S+") do
                args[#args + 1] = arg
            end
            handle_ban_cmd(args, function(result)
                omega.cqhttp.send_to(resp_target, result)
            end)
        end
    end
    for _, macher_and_target in pairs(qq_unban_matcher) do
        local matcher_str = macher_and_target[1] -- perfix like "2401PT@好友:1634268014>#ban
        local resp_target = macher_and_target[2]
        -- take 玩家名 秒数 原因 from qq_str by matcher_str
        if qq_str:sub(1, matcher_str:len()) == matcher_str then
            local cmd = qq_str:sub(matcher_str:len() + 1)
            -- trim space
            cmd = cmd:gsub("^%s*(.-)%s*$", "%1")
            -- split by space
            local args = {}
            for arg in cmd:gmatch("%S+") do
                args[#args + 1] = arg
            end
            handle_unban_cmd(args, function(result)
                omega.cqhttp.send_to(resp_target, result)
            end)
        end
    end
end
cbs[omega.cmds.resp] = function(response)
    local cb = response.cb
    local packet = response.output
    cb(packet)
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
