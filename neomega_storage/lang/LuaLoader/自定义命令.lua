-- ORIG_VERSION_HASH: 84ee552fd54dd810f791ecb6b4f36a3e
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
local config = ud2lua(omega.config:user_data())
local json = require("json")
--默认alias
local triggers = config["触发词语"]
--默认定义快捷命令
local usage = config["描述"]
--默认 [cmd] [toCmd]
local argument_hint = config["参数"]
--数据库 文件 config是配置文件
local db = omega.storage.get_kv_db(config["存储文件名字"])
--输出cmd并且带有回应
local send_ws_cmd_with_resp = omega.cmds.send_ws_cmd_with_resp
--单纯输出cmd
local send_ws_cmd = omega.cmds.send_ws_cmd
--数据存储的前缀
local data_head = "alias@"
--获取在数据库中存储的值
local function get_db_name(msg)
    local re_msg = msg
    return data_head .. re_msg
end
--开始定义后台菜单与游戏菜单指令
local cbs = {}
local game_menu_poller = omega.menu.add_game_menu_entry({
    triggers = triggers,
    argument_hint = "[cmd] [toCmd]...",
    usage = usage,
})
--获取需要替换的指令
local function get_to_cmd(msg)
    msg[1]= ""
    local retrun_msg = ""
    for index, value in ipairs(msg) do
        if not value then
            return retrun_msg
        end
       retrun_msg = retrun_msg .. " "..value
    end
    return retrun_msg
end
--处理函数
local function game_handle_function(chat)
    --查看该玩家是否有playerkit 否则为危险玩家 不进行处理
    local player, found = omega.players.get_player_by_name(chat.name)
    local menu_msg = chat.msg
    local player_name = chat.name
    --定义一个返回消息的函数
    local function on_result(result_msg)
        print(result_msg)
        omega.players.say_to(player_name,result_msg)
    end
    if not menu_msg[1] then
        on_result("请输入替代后的指令")
        return
    end
    if not menu_msg[2] then
        on_result("请输入要替代的指令")
        return
    end
    local cmd = menu_msg[1]
    local to_cmd = get_to_cmd(menu_msg)
    local db_cmd = get_db_name(cmd)
    local value = db:get(db_cmd)
    --判断是否以前含有该指令
    if (not value) or (value == "")then
        db:set(db_cmd,to_cmd)
        on_result("设置成功")
        return
    end
    --设置第二次回复的话语
    local function second_handle(chat)
        if chat.msg[1] ~= "y" and chat.msg[1] ~= "yes" and chat.msg[1] ~= "是"  then
            on_result("已关闭")
            return
        end
        db:set(db_cmd,to_cmd)
        on_result("设置成功")
        return
    end
    on_result(("这个指令符号已经代表有意思:%s\n如果需要继续修改则输入y"):format(value))
    --如果不是则肯定以及存在 需要二次肯定
    omega.players.intercept_just_next_input(chat.name, second_handle)
    return
end
cbs[game_menu_poller] =game_handle_function
--更好看的展示出来
--将指令返回结果美化
local TERM_BLUE = "\27[38;5;12m"
local TERM_GREEN = "\27[38;5;10m"
local TERM_RED = "\27[38;5;9m"
local TERM_CLEAR = "\27[0m"
local function display_cmd_output(cmd_to_send, output)
    local data = output:user_data()
    local success_count = data.SuccessCount
    local TERM_C = TERM_GREEN
    if success_count == 0 then
        TERM_C = TERM_RED
        print((TERM_RED .. "指令 " .. TERM_BLUE .. "%s" .. TERM_RED .. " 执行失败"):format(cmd_to_send))
    else
        print((TERM_GREEN .. "指令 " .. TERM_BLUE .. "%s" .. TERM_GREEN .. " 执行成功: %s 次"):format(
            cmd_to_send, success_count)
        )
    end
    local output_messages = ud2lua(data.OutputMessages)
    for _, msg in ipairs(output_messages) do
        -- check Message and Parameters if exists
        if msg.Message and msg.Parameters then
            print(("%s%s"):format(TERM_C, coromega:lang_format(0, msg.Message, unpack(msg.Parameters))))
        else
            print(("%s%s"):format(TERM_C, json.encode(msg)))
        end
    end
    -- print(TERM_BLUE .. "[full]: " .. json.encode(data))
end

--监听玩家说话
cbs[omega.players.make_chat_poller()] = function(game_chat)
    local name = game_chat.name
    local game_msg = game_chat.msg
    --判断是否存在 然后判断是否在存储文件中
    if not game_msg[1] then
        return
    end
    local value = db:get(get_db_name(game_msg[1]))
    --检测是否为空
    if (not value)or (value  == "") then
        return
    end
    --不为空则发送指令 并且返回其结果
    send_ws_cmd_with_resp(value, function(output)
        display_cmd_output(value, output)
    end)
end

local mux_poller = omega.listen.make_mux_poller()
for event_poller, _ in pairs(cbs) do
    mux_poller:poll(event_poller)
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
