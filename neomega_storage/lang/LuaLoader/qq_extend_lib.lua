-- © 2024 Yeah Plugins
-- Authors: Yeah (耶)
-- QQ: 1246517085 (Yeah)
-- QQ Group: 870300327
-- Thank you for your use

-- 这只是前置 lua 并不是插件

-- QQ 与 Omega 间各个部分的关系:
--      QQ
--      |
--      辅助程序[各种支持 OneBot11 协议的，例如启动器自带的 QQBot 或者 LLOneBot等]，你的QQ账号在这里登陆
--      |
-- MC- NeOmega[内置QQBotHelper，根据OneBot11协议从辅助程序接收数据]
--     ｜
--     cqhttp.lua [接口拓展和基础解析的lua模块，例如定义默认的监听目标和输出目标，将消息转换给其他模块]
--     |
--     插件加载器-------------------------------------------------------------------------------------
--     ｜                   |                                                                         |
--     MC_QQ聊天互通.lua   QQExtendCore[前置扩展插件] --soft-api-- QQExtendLib[库文件**这个文件**]-- 其他扩展QQ功能的插件[例如QQ扩展示例]

local json = require("json")
-- 定义Cqhttp类
local Cqhttp = {}
Cqhttp.__index = Cqhttp

-- Cqhttp类的构造函数
function Cqhttp:new(coromega)
    local self = setmetatable({}, Cqhttp)
    self.coromega = coromega
    self.callback = {}
    self.uuids = {}
    self.messages = {}
    self.config = {}
    return self
end

-- 将接收到的消息转换为来源信息（好友或群聊）
function Cqhttp:to_source(data)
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
function Cqhttp:to_sender(data)
    if data.post_type == "message" then
        local name = data.sender.card or data.sender.nickname
        return name.."#"..tostring(data.sender.user_id)
    end
    return ""
end

-- 定义User类
local User = {}
User.__index = User

-- User类的构造函数
function User:new(cqhttp, sender, source, user_id, nickname)
    local self = setmetatable({}, User)
    self.cqhttp = cqhttp
    self.sender = sender
    self.source = source
    self.id = sender .. "@" .. source
    self.user_id = user_id
    self.nickname = nickname
    return self
end

-- 返回用户的UUID字符串
function User:uuid_string()
    return tostring(self.user_id)
end

-- 返回用户的昵称
function User:name()
    return self.nickname
end

-- 发送消息给用户
function User:say(text)
    self.cqhttp.coromega:call_other_plugin_api_no_result("/cqhttp/player/say", { id = self.id, source = self.source, text = text, user_id = self.user_id })
    self.cqhttp.coromega:sleep(0.1)
end

-- 向用户提问并等待回答
function User:ask(hint, timeout)
    self:say(hint)
    return self.cqhttp.coromega:call_other_plugin_api("/cqhttp/player/ask", { id = self.id })
end

-- 检查消息是否匹配前缀规则
function Cqhttp:perfix_match(msg, perfix_rule)
    for _, v in pairs(perfix_rule) do
        if v == "" or msg:sub(1, v:len()) == v then
            return true, v
        end
    end
    return false, nil
end

function Cqhttp:remove_prefix(str, prefix)
    if str:sub(1, #prefix) == prefix then
        return str:sub(#prefix + 1)
    else
        return str
    end
end

-- 获取用户实例
function Cqhttp:get_user(sender, source, user_id, nickname)
    return User:new(self, sender, source, user_id, nickname)
end

-- 添加CQHTTP菜单项
function Cqhttp:add_cqhttp_menu(info, func)
    local uuid = self.coromega:uuid()
    self.coromega:start_new(function()
        self.coromega:call_other_plugin_api_no_result("/cqhttp/menu/add", { info = info, uuid = uuid })
        self.coromega:when_called_by_api_named("/cqhttp/menu/run/"..uuid):start_new(function(args)
            local user_data = args.user
            local user = self:get_user(user_data.sender, user_data.source, user_data.user_id, user_data.nickname)
            func(user, args.chat or {msg = {}, raw_msg = "", cqhttp = true})
        end)
    end)
end

function Cqhttp:new(coromega)
    self.coromega = coromega
    while not self.config do
        self.config = json.decode(self.coromega:soft_get("/cqhttp/config"))
        self.coromega:sleep(0.05)
    end
    return self
end
-- 运行CQHTTP插件
function Cqhttp.run(coromega)
    return Cqhttp:new(coromega)
end
-- 导出Cqhttp模块
return Cqhttp