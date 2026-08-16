-- ORIG_VERSION_HASH: 1666256da2dc697ed1c943899e5d1e5f
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
-- © 2024 Yeah Plugins
-- Authors: Yeah (耶)
-- QQ: 1246517085 (Yeah)
-- QQ Group: 870300327
-- Thank you for your use

local cqhttp_extension, use_cqhttp_extension
local json = require("json")
function string:args(...)
    local message = self
    local args = {...}
    return message:gsub("%%%(%d+%)", function(n)
        n = n:gsub("%%%(", ""):gsub("%)", "")
        n = tonumber(n)
        if args[n] then
            return tostring(args[n])
        else
            return "%("..tostring(n)..")"
        end
    end)
end

-- 定义CoreCqhttp类
local CoreCqhttp = {}
CoreCqhttp.__index = CoreCqhttp

-- 构造函数
function CoreCqhttp:new()
    local instance = setmetatable({}, CoreCqhttp)
    instance.callbacks = {}
    instance.callback_values = {}
    instance.messages = {}
    instance.menu = {}
    return instance
end

function CoreCqhttp:http_request(method, url, options)
    local max_attempts = 5
    local attempt = 0
    local response, error_message

    while attempt < max_attempts do
        response, error_message = self.coromega:http_request(method, url, options)
        if response ~= nil then
            return response, error_message
        else
            attempt = attempt + 1
            self.coromega:warning_out(self.coromega:sprint("§bCoreCqhttp§r §eHTTP请求失败，错误信息：" .. error_message .. "，已重试次数：" .. tostring(attempt) .. "§r"))
            self.coromega:sleep(1)
        end
    end
    self.coromega:error_out(self.coromega:sprint("§bCoreCqhttp§r §eHTTP请求失败§r"))
    return response, error_message
end

-- 将接收到的消息转换为来源信息（好友或群聊）
function CoreCqhttp:to_source(data)
    if data.post_type == "message" then
        if data.message_type == "private" then
            return "好友:"..tostring(data.user_id)
        elseif data.message_type == "group" then
            return "群聊:"..tostring(data.group_id)
        end
    end
    return ""
end

-- 将接收到的消息转换为发送者信息
function CoreCqhttp:to_sender(data)
    if data.post_type == "message" then
        local name = data.sender.card or data.sender.nickname
        return name.."#"..tostring(data.sender.user_id)
    end
    return ""
end

-- 检查消息是否匹配前缀规则
function CoreCqhttp:perfix_match(msg, perfix_rule)
    for _, v in pairs(perfix_rule) do
        if v == "" then
            return true, v
        end
        if msg:sub(1, v:len()) == v then
            return true, v
        end
    end
    return false, nil
end

function CoreCqhttp:remove_prefix(str, prefix)
    if str:sub(1, #prefix) == prefix then
        return str:sub(#prefix + 1)
    else
        return str
    end
end

-- 添加CQHTTP菜单项
function CoreCqhttp:add_cqhttp_menu(info, uuid)
    self.menu[uuid] = info
end

-- 构建一个选择菜单
function CoreCqhttp:choose(player, options, func, timeout, ending_text)
    -- 确保options是一个表，并且至少有一个选项
    if type(options) ~= "table" or #options == 0 then
        return nil
    end

    -- 构建选择提示信息
    local choice_message =  ""
    local ending = "\n"
    for index, option in ipairs(options) do
        if index == #options then
            if ending_text then
                ending = "\n" .. ending_text
            else
                ending = ""
            end
        end
        if func then
            choice_message = choice_message .. func(index, option)
        else
            choice_message = choice_message .. ("[%(1)] %(2)"):args(tostring(index), option)
        end
        choice_message = choice_message .. ending
    end

    -- 获取玩家的选择
    local choice = player:ask(choice_message, timeout)

    if choice == nil then
        choice = #options
    end
    -- 确保玩家的选择是一个有效的数字，并且在选项范围内
    local choice_index = tonumber(choice)
    if choice_index and 1 <= choice_index and choice_index <= #options then
        return options[choice_index]
    else
        return self:choose(player, options, func, timeout, ending_text)
    end
end

-- 运行CQHTTP插件
function CoreCqhttp:run(coromega)
    self.coromega = coromega
    self.config = self.coromega.config
    self.coromega:when_receive_cqhttp_message():start_new(function(message_type, data, raw_message_string)
        local message = json.decode(raw_message_string)
        if message.post_type == "message" then
            local source = self:to_source(message)
            if not self:perfix_match(source, self.config["CQHTTP的使用范围"] or {""}) then
                return
            end
            local raw_message = message.raw_message
            local sender = self:to_sender(message)
            local id = sender .. "@" .. source
            if not self.messages[id] then
                self.messages[id] = {}
            end
            table.insert(self.messages[id], message.message_id)
            if self.callbacks[id] then
                self.callback_values[id] = message.raw_message
                self.callbacks[id] = nil
                return
            end

            local success, match = self:perfix_match(message.raw_message, self.config["唤醒前缀"] or {""})
            if success then
                message.raw_message = self:remove_prefix(message.raw_message, match)
            else
                return
            end
            local can_use_menu, menu_uuid
            if message.raw_message ~= raw_message then
                can_use_menu = true
            end
            message.raw_message = message.raw_message:gsub("^ ", "")

            for uuid, info in pairs(self.menu) do
                if info.usage == self.config["菜单提示信息"] and info.argument_hint == self.config["菜单参数提示信息"] then
                    menu_uuid = uuid
                end
                local success, match = self:perfix_match(message.raw_message, info.triggers)
                if success then
                    local msg = {}
                    for m in string.gmatch(self:remove_prefix(message.raw_message, match), "%S+") do
                        table.insert(msg, m)
                    end
                    self.coromega:call_other_plugin_api_no_result("/cqhttp/menu/run/" .. uuid, {user = {sender = sender, source = source, user_id = message.user_id, nickname = message.sender.nickname}, chat = {msg = msg, raw_msg = raw_message, r_msg = self:remove_prefix(message.raw_message, match), cqhttp = true}})
                    can_use_menu = false
                end
            end
            if can_use_menu and menu_uuid and self.config["当匹配到有字唤醒前缀且没有对应菜单项时打开菜单"] then
                self.coromega:call_other_plugin_api_no_result("/cqhttp/menu/run/" .. menu_uuid, {user = {sender = sender, source = source, user_id = message.user_id, nickname = message.sender.nickname}})
            end
        end
    end)
end

-- 实例化CoreCqhttp对象
local omega = require("omega")
local coromega = require("coromega").from(omega)
local core_cqhttp = CoreCqhttp:new()
core_cqhttp:run(coromega)
coromega:soft_set("/cqhttp/config", json.encode(core_cqhttp.config))

coromega:when_called_by_api_named("/cqhttp/menu/add"):start_new(function(args, set_result)
    core_cqhttp:add_cqhttp_menu(args.info, args.uuid)
end)

coromega:when_called_by_api_named("/cqhttp/player/say"):start_new(function(args, set_result)
    local text = args.text
    if core_cqhttp.config["发送消息自动过滤§"] then
        text = text:gsub("§.", "")
    end
    if core_cqhttp.config["发送消息为图片"] then
        text = text:gsub("&", "&amp;")
        text = text:gsub("%[", "&#91;")
        text = text:gsub("%]", "&#93;")
        text = text:gsub(",", "&#44;")
        text = text:gsub("\n", "%%0A")
        local url = core_cqhttp.config["图片链接"]
        text = ("[CQ:image,url=https://api.lolimi.cn/API/tuwen/zxtw.php?image=%s&size=85&text=%s]"):format(url or "https://api.lolimi.cn/API/dmt/api.php?type=image", text)
    end
    if core_cqhttp.config["发送消息自动回复"] then
        text = ("[CQ:reply,id=%d]"):format(core_cqhttp.messages[args.id][#core_cqhttp.messages[args.id]]) .. text
    end
    if core_cqhttp.config["发送消息自动@"] then
        text = ("[CQ:at,qq=%d] "):format(args.user_id) .. text
    end
    local message_id
    if cqhttp_extension then
        message_id = cqhttp_extension:send_cqhttp_message(args.source, text)
    else
        core_cqhttp.coromega:send_cqhttp_message(args.source, text)
    end
    if core_cqhttp.config["发送消息后延时撤回"] > 0 and use_cqhttp_extension then
        core_cqhttp.coromega:start_new(function()
            core_cqhttp.coromega:sleep(core_cqhttp.config["发送消息后延时撤回"])
            cqhttp_extension:send("delete_msg", {message_id = message_id})
        end)
    end
    core_cqhttp.coromega:sleep(0.1)
    return message_id
end)

coromega:when_called_by_api_named("/cqhttp/player/ask"):start_new(function(args, set_result)
    local uuid = coromega:uuid()
    core_cqhttp.callbacks[args.id] = uuid
    if args.timeout and args.timeout > 0 then
        coromega:start_new(function()
            coromega:sleep(args.timeout)
            if core_cqhttp.callbacks[args.id] == uuid then
                core_cqhttp.callback_values[args.id] = nil
                core_cqhttp.callbacks[args.id] = nil
            end
        end)
    end
    while core_cqhttp.callbacks[args.id] == uuid do
        coromega:sleep(0.05)
    end
    local msg = core_cqhttp.callback_values[args.id]
    core_cqhttp.callback_values[args.id] = nil
    set_result(msg)
end)

coromega:when_called_by_api_named("/cqhttp/menu"):start_new(function(args, set_result)
    set_result(core_cqhttp.menu)
end)

-- CQHTTP功能扩展
coromega:soft_set("/cqhttp/extension", "false")
-- 定义一个函数来获取正向WS服务器的监听地址
function get_ws_address(content)
    -- 使用模式匹配来查找正向WS服务器的监听地址
    local address_pattern = "      address: (%S+)"
    for line in string.gmatch(content, "[^\n]+") do
        local address = string.match(line, address_pattern)
        if address then
            return address
        end
    end

    -- 如果没有找到，返回nil
    return nil
end

local CqhttpExtension = {}

function CqhttpExtension:new(core_cqhttp_config, headers)
    local self = {}
    self.core_cqhttp_config = core_cqhttp_config
    self.address = self.core_cqhttp_config["CQHTTP功能扩展WebSocket地址"]
    if self.address == "[自动从cqhttp获取]" then
        local path = coromega:path_join(coromega:code_path_of("LuaLoader"):gsub("LuaLoader", ".."), "cqhttp", "config.yml")
        if not coromega:path_exist(path) then
            coromega:error_out("§c你没有启动 cqhttp 无法使用扩展功能")
            self.address = nil
        else
            self.address = "ws://" .. get_ws_address(coromega:load_text(path))
            if self.address then
                coromega:success_out(("§a已自动获取到 cqhttp 的 WebSocket 地址为 %s"):format(self.address))
            else
                coromega:error_out("§c自动获取 cqhttp 的 WebSocket 地址时失败")
            end
        end
    end
    self.headers = headers
    self.ws = nil
    self.callbacks = {}
    self.callback_values = {}
    self.retry_time = 0
    setmetatable(self, {__index = CqhttpExtension})
    return self
end

function CqhttpExtension:connect()
    local err
    local retry_time = 0
    while true do
        self.ws, err = coromega:connect_to_websocket(self.address, self.headers)
        if self.ws ~= nil then
            break
        end
        if retry_time < 300 then
            retry_time = retry_time + 1
        end
        coromega:error_out(("§c无法连接到 cqhttp(%s), %ss后重试"):format(err, retry_time))
        coromega:sleep(retry_time)
    end
    coromega:success_out("§a已成功连接到 cqhttp")
    self.ws:when_new_msg(function(msg)
        if msg == nil then
            coromega:error_out("§ccqhttp 已断开连接")
            coromega:sleep(self.retry_time)
            self:connect()
            return
        else
            self:handle(msg)
        end
    end)
end

function CqhttpExtension:handle(msg)
    msg = json.decode(msg)
    if msg.retcode == 1403 then
        self.retry_time = self.retry_time + 1
        coromega:error_out(("§c连接到 cqhttp 的 Access Token 不正确, %ss后重试"):format(self.retry_time))
        return
    elseif msg.echo and self.callbacks[msg.echo] then
        self.callback_values[msg.echo] = msg
        self.callbacks[msg.echo] = nil
    end
    self.retry_time = 0
end

function CqhttpExtension:start()
    if not self.address or self.address == "" then
        return
    end
    self:connect()
    return self
end

function CqhttpExtension:wait()
    while not self.ws do
        coromega:sleep(0.05)
    end
    return true
end

function CqhttpExtension:send(action, params, wait_result)
    self:wait()

    local echo, result
    if wait_result then
        echo = coromega:uuid()
        self.callbacks[echo] = true
    end

    local message = {action = action, params = params, echo = echo}
    self.ws:send(message)

    if wait_result then
        repeat
            coromega:sleep(0.05)
        until not self.callbacks[echo]

        result = self.callback_values[echo]
        self.callbacks[echo] = nil
        self.callback_values[echo] = nil
        return result
    end
end

function CqhttpExtension:send_cqhttp_message(source, message)
    local source_id, message_type
    source_id = core_cqhttp:remove_prefix(source, "群聊:")
    message_type = "group_id"
    if source_id == source then
        source_id = core_cqhttp:remove_prefix(source, "好友:")
        message_type = "user_id"
    end
    local result = cqhttp_extension:send("send_msg", {[message_type] = tonumber(source_id), message = message}, true).data or {}
    return result.message_id
end

cqhttp_extension = CqhttpExtension:new(core_cqhttp.config, {Authorization = "Bearer " .. core_cqhttp.config["CQHTTP功能扩展WebSocket的AccessToken"] or ""}):start()
use_cqhttp_extension = cqhttp_extension
if use_cqhttp_extension then
    coromega:soft_set("/cqhttp/extension", "true")
    coromega:when_called_by_api_named("/cqhttp/extension/send"):start_new(function(args, set_result)
        set_result(cqhttp_extension:send(args.action, args.params, args.wait_result))
    end)
end

coromega:when_called_by_api_named("/cqhttp/check_running"):start_new(function(args, set_result)
    coromega:soft_set("/cqhttp/running/" .. args.uuid, "true")
    set_result(true)
end)

-- 菜单
local cqhttp = require("qq_extend_lib").run(coromega, true) -- 这里的 true 代表跳过检查 CQHTTPCore 是否运行中，由于我们是在 CQHTTPCore 里面获取的 cqhttp 对象，这个时候 CQHTTPCore 一定是在运行中了，所以要跳过检查，否则将会无法运行，在其他插件使用的时候不需要这个 true 参数，仅限在 CQHTTPCore 中
cqhttp:add_cqhttp_menu({
    triggers = core_cqhttp.config["菜单触发词"],
    argument_hint = core_cqhttp.config["菜单参数提示信息"],
    usage = core_cqhttp.config["菜单提示信息"]
}, function(player, msg)
    local contents = {}
    local options = {}
    local menu = coromega:call_other_plugin_api("/cqhttp/menu", {})
    for uuid, data in pairs(menu) do
        local text = data.triggers[1] .. " " .. data.argument_hint .. " " .. data.usage
        contents[text] = uuid
        table.insert(options, text)
    end
    table.insert(options, "退出")
    local timeout = core_cqhttp.config["菜单超时关闭秒数"]
    local timeout_tip_text = ""
    if timeout and timeout > 0 then
        timeout_tip_text = ("，%s秒后自动关闭"):format(timeout)
    end
    local result = core_cqhttp:choose(player, options, function(index, option)
        local message = ""
        if index == 1 then
            message = "请选择菜单项" .. timeout_tip_text .. "\n"
        end
        return message .. ("[%(1)] %(2)"):args(index, option)
    end, timeout)
    if result == "退出" then
        player:say("已退出")
        return
    end
    coromega:call_other_plugin_api_no_result("/cqhttp/menu/run/"..contents[result], { user = { sender = player.sender, source = player.source, user_id = player.user_id }})
end)

coromega:run()