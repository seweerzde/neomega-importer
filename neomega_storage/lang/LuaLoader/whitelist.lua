-- ORIG_VERSION_HASH: a74fbe8f9174d1cf37d2df1ba02b08f7
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)

local server_whitelist_path = coromega:data_path_of("whitelist.json")
local raw_text = coromega:load_text(server_whitelist_path)
if (not raw_text) or raw_text == "" then
  coromega:save_data(server_whitelist_path, {})
end

coromega:when_player_change():start_new(function(player, action)
  if action == "online" then
    coromega:sleep(7.5)
    local players
    local player
    local player_name
    local player_uuid
    local server_whitelist_path
    local server_whitelist
    local addwhitelist_path
    local addwhitelist
    local judge
    local judge1
    local how_e = ""
    local e_number = ""
    local kick_end = ""
    local config = coromega.config

    server_whitelist_path = coromega:data_path_of("whitelist.json")
    server_whitelist = coromega:load_data(server_whitelist_path)

    addwhitelist_path = coromega:data_path_of("addwhitelist.txt")
    addwhitelist = coromega:load_data(addwhitelist_path)
    if addwhitelist then
      for word in string.gmatch(addwhitelist, "%S+") do
        player = coromega:get_player(word)
        if player then
          player_uuid = player:uuid_string()
          server_whitelist[player_uuid] = word
          coromega:save_data(server_whitelist_path, server_whitelist)
          addwhitelist = string.gsub(addwhitelist, " " .. word, "")
        end
      end
      coromega:save_data(addwhitelist_path, addwhitelist)
      if #addwhitelist == 0 then
        coromega:path_remove(addwhitelist_path)
      end
    end
    how_e = config["通讯工具"]
    e_number = config["联系方式"]
    kick_end = config["其他后缀（换行输出）"]
    players = coromega:get_all_online_players()
    server_whitelist = coromega:load_data(server_whitelist_path)
    for i = 1, #players do
      player = players[i]
      player_name = player:name()
      player_uuid = player:uuid_string()
      for key, value in pairs(server_whitelist) do
        judge = player:check({ "tag=omega_bot" })
        if player_uuid == key then
          judge = true
          break
        end
      end
      if not judge then
        coromega:send_wo_cmd("/kick " .. player_name .. " 您不在服务器白名单内，请通过" .. how_e .. "联系" ..
          e_number .. "获取白名单\n" .. kick_end)
      end
      judge = nil
    end
  end
end)

coromega:when_called_by_terminal_menu({
  triggers = { "addwhitelist" },
  argument_hint = "[玩家昵称]",
  usage = "添加白名单玩家",
}):start_new(function(input)
  local player_name
  local addwhitelist_path
  local addwhitelist

  player_name = input[1]
  while not player_name do
    player_name = coromega:input("请输入需要添加至白名单的玩家昵称")
  end
  addwhitelist_path = coromega:data_path_of("addwhitelist.txt")
  addwhitelist = coromega:load_data(addwhitelist_path)
  if not addwhitelist then
    addwhitelist = ""
    coromega:save_data(addwhitelist_path, addwhitelist)
  end
  addwhitelist = addwhitelist .. " " .. player_name
  coromega:save_data(addwhitelist_path, addwhitelist)
  coromega:info_out("已将 " .. player_name .. " 添加至服务器白名单")
end)

coromega:run()
