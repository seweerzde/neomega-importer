-- ORIG_VERSION_HASH: 2a435833ea7eb19b90bc6c54addb23e9
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
local crypto = require("crypto")
-- 服服互通的作者是 SuperScript
package.path = ("%s;%s"):format(
    package.path,
    omega.storage_path.get_code_path("LuaLoader", "?.lua")
)

--- @type Coromega
local coromega = require("coromega").from(omega)
local print = function(...)
    coromega:info_out(...)
end

local version = coromega.config.Version

if version == "0.0.1" then -- 只有当配置文件版本较旧的时候才升级
    coromega.config["是否允许转发频道成员服上下线提示"] = true
    coromega.config.Version = "0.0.2"
    coromega:update_config(coromega.config)
end

local cfg = coromega.config

--- 是否已连接
local is_conn = false
--- 是否需要连接
local need_con = true
--- 中心服务器IP
local con_ip = cfg["互通中心服务器IP"]
local protocol_str = cfg["互通协议(目前不能更改)"]
local enable_chat_in = cfg["是否允许转发互通频道的聊天消息到服内"]
local enable_chat_out = cfg["是否允许转发服内的聊天消息到互通频道"]
local enable_client_evt_msg = cfg["是否允许转发频道成员服上下线提示"]
local server_name = cfg["本服在频道显示的昵称"]
local channel_name = cfg["所在频道名"]
local channel_token = cfg["所在频道密码"]
-- formats
local chat_in_fmt = cfg["消息格式"]["来自互通频道的聊天消息"]
local server_join_fmt = cfg["消息格式"]["来自互通频道的客户端租赁服加入消息"]
local server_leave_fmt = cfg["消息格式"]["来自互通频道的客户端租赁服离开消息"]

--- 用于互通消息收发的数据类
---@class Data
---@field Type string
---@field Content any
Data = {}

--- 获取数据的UUID(如果存在的话)
function Data:get_uuid()
    return self.Content.UUID
end

--- 全局阻塞数据回调
Callback_table = {}

---生成一个数据结构, 用于发往中心服务器
---@param type string 数据类型id
---@param content table 数据正文内容
---@return Data
local function format_data(type, content)
    return { Type = type, Content = content }
end

--- 将服务端返回的 string 形式信息转换为 Data 类
---@param t string
---@return Data
local function make_data(t)
    local t1 = json.decode(t)
    return format_data(t1.Type, t1.Content)
end

--- 向中心服务器发送特定请求并获取返回, 超时则返回 nil
--- 这里只写明客户端发送和等待服务端回应部分的示例, 服务端扩展的实现请跳转至 "扩展组件/示例-消息响应/__init__.py"
--- 以下是一份示例代码, 让服务端返回 EchoData 的内容
---```lua
---data = format_data("测试消息响应", { EchoData = "Hi!" })
---result = get_ws_callback(data)
---```
---result -> { Returns = "Hi!"}
---@param data Data 数据类
---@param timeout integer? 超时时间, 默认为5s
---@return Data?
local function get_ws_callback(data, timeout)
    timeout = timeout or 5
    local uuid = coromega:uuid()
    Callback_table[uuid] = 0
    local spendtime = 0
    data.Content.UUID = uuid
    WS_Con:send(data)
    repeat
        coromega:sleep(0.05)
        spendtime = spendtime + 0.05
        if spendtime > timeout then
            Callback_table[uuid] = nil
            return nil
        end
    until Callback_table[uuid] ~= 0
    local v = Callback_table[uuid]
    Callback_table[uuid] = nil
    return v
end

--- 向服务端发送信息, 注意仅能在连接到中心服务器之后使用
---@param data Data
local function send_data(data)
    WS_Con:send(data)
end

--- 插件正文部分

if false then
    -- 这部分都是未在正式版使用的功能
    coromega:when_called_by_game_menu({
        triggers = { "查询" },
        argument_hint = "[计分板名]",
        usage = "查询分数",
    }):start_new(function(chat)
        local scb_name = chat.msg[1]
        if scb_name == nil then
            omega.players.say_to(chat.name, "§c需要参数: 计分板名")
        elseif not is_conn then
            omega.players.say_to(chat.name, "§c还未连上服服互通")
        else
            local scb_data = get_ws_callback(format_data("scoreboard.get", { ScbName = scb_name, Target = chat.msg }))
            if scb_data == nil then
                omega.players.say_to(chat.name, "§c分数获取超时")
            elseif scb_data.Content.Score == nil then
                omega.players.say_to(chat.name, "§c在该计分板上没有分数记录")
            else
                omega.players.say_to(chat.name, ("§a获取成功, 分数: %s"):format(scb_data.Content.Score))
            end
        end
    end)

    coromega:when_called_by_game_menu({
        triggers = { "上传" },
        argument_hint = "[计分板名] [分数]",
        usage = "上传分数",
    }):start_new(function(chat)
        local scb_name = chat.msg[1]
        local score = chat.msg[2]
        if scb_name == nil then
            omega.players.say_to(chat.name, "§c需要参数: 计分板名")
            return
        elseif score == nil then
            omega.players.say_to(chat.name, "§c需要参数: 分数")
            return
        end
        score = tonumber(score)
        if score == nil then
            omega.players.say_to(chat.name, "§c需要参数: 分数: 数值, 转换失败")
            return
        end
        if not is_conn then
            omega.players.say_to(chat.name, "§c还未连上服服互通")
        else
            local scb_data = get_ws_callback(format_data("scoreboard.add", { ScbName = scb_name, Target = chat.msg }))
            if scb_data == nil then
                omega.players.say_to(chat.name, "§c分数上传超时")
            else
                omega.players.say_to(chat.name, ("§a上传成功, 目前分数: %s"):format(scb_data.Content.Score))
            end
        end
    end)
end

--- 服务端消息处理函数
--- @param data_msg string 来自服务端的消息
local function handler(data_msg)
    if data_msg == nil then
        --- 连接断开
        if not is_conn then
            return
        end
        coromega:print("§7[§cx§7] §r服服互通: 与中心服务器断开连接, 尝试重连")
        is_conn = false
        coromega:start_new(Connector)
        return
    end
    local data = make_data(data_msg)
    --- 数据类型字符串ID
    local data_type = data.Type
    if data_type == "chat.msg" and enable_chat_in then
        --- 处理聊天消息
        omega.players.say_to("@a",
            chat_in_fmt:gsub("%[客户端名%]", data.Content.Sender):gsub("%[玩家名%]", data.Content.ChatName):gsub("%[消息%]",
                data.Content.Msg))
    elseif data_type == "client.join" and enable_client_evt_msg then
        --- 处理频道租赁服加入消息
        omega.players.say_to("@a", server_join_fmt:gsub("%[客户端名%]", data.Content.Name))
    elseif data_type == "client.leave" and enable_client_evt_msg then
        --- 处理频道租赁服退出消息
        omega.players.say_to("@a", server_leave_fmt:gsub("%[客户端名%]", data.Content.Name))
        --- 可以在你这里注册自己的消息处理
    else
        --- 如果遇到很可能是来自服务端的响应消息, 需要交给 get_ws_callback() 处理
        if data.Content.UUID ~= nil then
            if Callback_table[data.Content.UUID] == 0 then
                Callback_table[data.Content.UUID] = data
            end
        end
    end
end

local function on_player_message(chat)
    local player, msg = chat.name, table.concat(chat.msg)
    if coromega:get_player(chat.name) == nil then
        return
    end
    if is_conn and enable_chat_out then
        send_data(format_data("chat.msg", { ChatName = player, Msg = msg }))
    end
end

---获取中心服务器表内可用的服务器
---@param headers table? 数据头, 协议附加数据
function GetAvaliLink(headers)
    -- use SuperLink source
    headers = headers or {}
    local resp, err = coromega:http_request(
        "GET", "https://mirror.ghproxy.com/raw.githubusercontent.com/ToolDelta-Basic/SuperLink/main/source.json")
    if err then
        coromega:print("§7[§cx§7] §c服服互通: 无法获取互通协议: SuperLink协议 官方源")
    end
    local src = json.decode(resp.body)
    for ip_name, ip_ip in pairs(src) do
        local ws_con = TestWSServerAvali(ip_ip, headers)
        if ws_con ~= nil then
            coromega:print("§7[§a!§7] §r已成功检测到可用中心服务器 " .. ip_name)
            return ws_con
        end
    end
    return nil
end

---测试ws服务器是否可用
---@param ws_ipaddr string ws服务器地址
---@param headers table 数据头
---@return WSConnWrapper?
function TestWSServerAvali(ws_ipaddr, headers)
    headers = headers or {}
    return coromega:connect_to_websocket(ws_ipaddr, headers)
end

function Connector()
    coromega:sleep(1.0)
    if protocol_str ~= "SuperLink-v4@SuperScript" then
        coromega:print("§7[§cx§7] §r目前只能使用 SuperLink-v4@SuperScript 作为服服互通协议!")
        coromega:print("§7[§cx§7] §r已自动禁用 服服互通[lua]")
        return
    end
    local server_data = coromega:user_info()
    local fmt_server_name = server_name
    if server_name == "[自动生成]" then
        fmt_server_name = "租赁服" .. server_data.HashedServerCode:sub(1, 6)
    end
    local headers = {
        Protocol = protocol_str,
        ServerName = crypto.base64_encode(fmt_server_name),
        ChannelName = crypto.base64_encode(channel_name),
        ChannelToken = crypto.base64_encode(channel_token)
    }
    local retry_time = -5
    coromega:print("§7[§a!§7]§r 将使用 " .. fmt_server_name .. " 作为显示名登录互通中心服务器")
    while true do
        if con_ip == "自动选择线路" then
            WS_Con = GetAvaliLink(headers)
        else
            WS_Con = TestWSServerAvali(con_ip, headers)
        end
        if WS_Con ~= nil then
            break
        end
        if retry_time < 300 then
            retry_time = retry_time + 10
        end
        print(("§c服服互通 无法连接任何中心服务器, %ss后重试"):format(retry_time))
        coromega:sleep(retry_time)
    end
    -- ws handler
    if WS_Con == nil then
        coromega:print("§c服服互通: Error crashed unexpectedly!")
        return
    end
    WS_Con:when_new_msg(handler)
    local first_received = WS_Con:receive_message()
    local fdata = make_data(first_received)
    if fdata.Type == "server.auth_success" then
        coromega:print(("§7[§a!§7] §r连接成功, 当前频道在线 %s 个服务器"):format(fdata.Content.Member_count))
        is_conn = true
    else
        coromega:print("§7[§cx§7] §r服服互通连接被拒绝: ", fdata.Content.Reason)
    end
end

local function main()
    Connector()
end

if need_con then
    coromega:start_new(main)
end

coromega:when_chat_msg():start_new(on_player_message)

coromega:run()
