-- ORIG_VERSION_HASH: dd507f1e87b3a95e25860bede50ca201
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
local mux_poller = omega.listen.make_mux_poller()
local qq_to_game_cmd_perfix_rule = config["QQ消息满足以下任一前缀时才处理命令"]
local qq_to_game_perfix_rule = config["QQ消息满足以下任一前缀时才转发"]
local qq_cmd_permission = config["命令权限"]
local game_msg_ignore_perfix_rule = config["游戏消息没有这些前缀时才转发"]
local game_msg_qq_receivers = config["游戏消息转发的目标"]

local qq_cmd_permission_trim_nick_name ={}
for rule,permissions in pairs(qq_cmd_permission) do
    local nick_name=rule:match("(.*)#.*")
    local rule_trim_nick_name=rule:match(".*(#.*)")
    if rule_trim_nick_name then
        qq_cmd_permission_trim_nick_name[rule_trim_nick_name]={
            nick_name=nick_name,
            permissions=permissions
        }
    end 
end

local version = config["配置版本"]
if not version or not (tonumber(version)) or tonumber(version) < 2 then
    print("mc qq connection config upgrade")
    config["配置版本"] = 2
    omega.config:upgrade(config)
end
if not version or not (tonumber(version)) or tonumber(version) < 3 then
    print("mc qq connection config upgrade")
    config["QQ群内接受服务器内转发消息的前缀"] = "[服务器] "
    config["服务器内接受QQ群内转发消息的前缀"] = "§6[QGroup] "
    config["配置版本"] = 3
    omega.config:upgrade(config)
end
if not version or not (tonumber(version)) or tonumber(version) < 4 then
    print("mc qq connection config upgrade")
    config["QQ群内接受服务器内转发消息的类型"] = {1}
    config["配置版本"] = 4
    omega.config:upgrade(config)
end
local qgroup_accmsg_perfix = config["QQ群内接受服务器内转发消息的前缀"]
local server_accmsg_perfix = config["服务器内接受QQ群内转发消息的前缀"]
local qgroup_accmsg_type = config["QQ群内接受服务器内转发消息的类型"]
local cbs = {}

local function perfix_match(msg, perfix_rule)
    for _, v in pairs(perfix_rule) do
        -- if ""
        if v == "" then
            return true
        end
        -- if begin with !
        if v:sub(1, 1) == "!" then
            if msg:sub(1, v:len() - 1) == v:sub(2) then
                return false
            end
        elseif msg:sub(1, v:len()) == v then
            return true
        end
    end
    return false
end

local function contains(array, value)
    for i = 1, #array do
        if array[i] == value then
            return true
        end
    end
    return false
end

local function trim_white_space(line)
    return line:gsub("^%s*(.-)%s*$", "%1")
end

local function trim_by_perfix(msg, perfix_rule)
    for _, v in pairs(perfix_rule) do
        if v == "" then
            return trim_white_space(msg)
        elseif msg:sub(1, v:len()) == v then
            return trim_white_space(msg:sub(v:len() + 1))
        end
    end
    return trim_white_space(msg)
end


local send_to_qq = function(target, msg)
    omega.cqhttp.send_to(target, msg)
end

cbs[omega.cmds.resp] = function(response)
    local cb = response.cb
    local packet = response.output
    cb(packet)
end

local function handle_event_send(source, name, cmd)
    omega.cmds.send_ws_cmd_with_resp(cmd, function(output)
        local resp = ""
        if name then
            resp = "@" .. name .. "\n"
        end 
        local data = output:user_data()
        local success_count = data.SuccessCount
        if success_count == 0 then
            resp = resp .. ("%s ❌\n"):format(cmd)
        else
            resp = resp .. ("%s ✅ 成功: %s\n"):format(cmd, success_count)
        end
        local output_messages = ud2lua(data.OutputMessages)
        for _, msg in ipairs(output_messages) do
            if msg.Message and msg.Parameters then
                resp = resp .. ("%s\n"):format(coromega:lang_format(0, msg.Message, unpack(msg.Parameters)))
            else
                resp = resp .. ("%s %s\n"):format(msg.Message, json.encode(msg.Parameters))
            end
        end
        send_to_qq(source, resp)
    end)
end

local function on_qq_cmd(source, name, cmd)
    local cmd_matcher = ("%s@%s"):format(name, source)
    local cmd_permission = qq_cmd_permission[cmd_matcher]
    local nick_name = name:match("(.+)#%d+")
    if not cmd_permission then
        cmd_permission_with_nickname = qq_cmd_permission_trim_nick_name[cmd_matcher]
        if cmd_permission_with_nickname then
            nick_name=cmd_permission_with_nickname.nick_name
            cmd_permission=cmd_permission_with_nickname.permissions
        end
    end 

    local cmd_pub = ("*")
    local cmd_pub_permission = qq_cmd_permission[cmd_pub]
    if cmd_pub_permission then
        if perfix_match(cmd, cmd_pub_permission) then
            handle_event_send(source, "Public Access", cmd)
            return
        end
    end
    if ((cmd ~= cmd_pub) and (cmd_permission == nil)) then
        send_to_qq(source, "你没有权限执行这个命令")
        return
    end
    if perfix_match(cmd, cmd_permission) then
        -- name = nick_name#qq_id
        -- take nick_name
        handle_event_send(source, nick_name, cmd)
        return
    else
        send_to_qq(source, ("你没有权限执行这个命令,你的权限为:%s"):format(json
            .encode(cmd_permission)))
        return
    end
end

local function on_qq_message(source, name, msg)
    msg = trim_white_space(msg)
    if msg == "" then return end
    -- print(("qq > [%s@%s]: %s"):format(name, source, msg))
    if perfix_match(msg, qq_to_game_cmd_perfix_rule) then
        on_qq_cmd(source, name, trim_by_perfix(msg, qq_to_game_cmd_perfix_rule))
    elseif perfix_match(msg, qq_to_game_perfix_rule) then
        local nick_name = name:match("(.+)#%d+")
        if not nick_name then
            nick_name=""
        end 
        omega.players.say_to("@a", ("%s"):format(server_accmsg_perfix) .. "§r" .. nick_name .. ": " .. msg)
    end
end

local function on_game_message(name, msg)
    msg = trim_white_space(msg)
    if msg == "" then return end
    if perfix_match(msg, game_msg_ignore_perfix_rule) then
        return
    end
    local qq_msg = ""
    if name ~= "" then
        qq_msg = (("%s%s: %s"):format(qgroup_accmsg_perfix, name, msg))
    else
        qq_msg = (("%s%s"):format(qgroup_accmsg_perfix, msg))
    end
    for _, v in pairs(game_msg_qq_receivers) do
        send_to_qq(v, qq_msg)
    end
end

cbs[omega.cqhttp.make_default_message_poller()] = function(qq_msg)
    on_qq_message(qq_msg.source, qq_msg.name, qq_msg.msg)
end

cbs[omega.players.make_chat_poller()] = function(game_chat)
    if not contains(qgroup_accmsg_type, game_chat.type) then
        return
    end
    -- chat={name="...",msg={"...","...","..."},type=...,raw_msg=...,raw_name=...,raw_parameters={"...","...","..."},parsed_msg=...}
    local name = game_chat.name
    on_game_message(name, game_chat.parsed_msg)
end

for k, _ in pairs(cbs) do
    mux_poller:poll(k)
end
while mux_poller:block_has_next() do
    local event = mux_poller:block_get_next()
    local cb = cbs[event.type]
    cb(event.data)
end
