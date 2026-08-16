-- ORIG_VERSION_HASH: 43466cbc3c4f0f934c741a96d531474a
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
local coromega = require("coromega").from(omega)

print("\27[102m \27[0m 猫七街 \27[102m \27[0m §d加载插件 §b禁新玩家虚转实")

local db = coromega:key_value_db("新玩家权限限制记录数据", "level")

local threshold_time = coromega.config["等待时间（分）"]
local scoreboard = coromega.config["初始计分板"]

if not threshold_time then
	threshold_time = 10
	coromega.config["等待时间（分）"] = 10
end

if not scoreboard then
	scoreboard = "在线时间"
	coromega.config["初始计分板"] = scoreboard
end

coromega:update_config(coromega.config)

threshold_time = math.floor(threshold_time)
print(
	("\27[102m \27[0m 插件 \27[102m \27[0m §d禁新玩家虚转实 §b目前新玩家在加入%d分钟内无法进行扔掉落物虚转实,可自行在配置文件更改"):format(
		threshold_time
	)
)

local hot_online_time = {}

coromega:start_new(function()
	-- 显示提示
	while true do
		coromega:sleep(2.0)
		for player_name, online_time in pairs(hot_online_time) do
			-- print(("玩家 %s 在线时间 %s"):format(player_name, online_time))
			coromega:send_wo_cmd(
				("title %s actionbar %s"):format(
					player_name,
					("为了服务器安全，在 %s 分钟后限制才会被接触"):format(
						threshold_time - online_time
					)
				)
			)
		end
	end
end)

local function enable_player_ability(player)
	player:set_attack_mobs_ability(true)
	player:set_open_container_ability(true)
	player:set_mine_ability(true)
	player:set_build_ability(true)
	player:set_door_and_switches_ability(true)
end

local function disable_player_ability(player)
	if not coromega.config["允许新人放置方块"] then
		player:set_build_ability(false)
	end
	if not coromega.config["允许新人破坏方块"] then
		player:set_mine_ability(false)
	end
	if not coromega.config["允许新人打开容器"] then
		player:set_open_container_ability(false)
	end
	if not coromega.config["允许新人攻击生物"] then
		player:set_attack_mobs_ability(false)
	end
end

coromega:start_new(function()
	-- 更新剩余时间
	while true do
		coromega:sleep(60)
		local players = coromega:get_all_online_players()
		for _, player in pairs(players) do
			if hot_online_time[player:name()] then
				hot_online_time[player:name()] = hot_online_time[player:name()] + 1
				db:set(player:uuid_string(), hot_online_time[player:name()])
				if hot_online_time[player:name()] >= threshold_time then
					enable_player_ability(player)
					hot_online_time[player:name()] = nil
				end
			end
		end
	end
end)

local function read_init_time(player_name, player_uuid)
	local current_record = db:get(player_uuid)
	if not current_record then
		local ret =
			coromega:send_ws_cmd(('scoreboard players add "%s" %s 0'):format(player_name, scoreboard), true, 1.0)
		if ret and ret.SuccessCount > 0 then
			local init_time = tonumber(ret.OutputMessages[1].Parameters[4])
			print(
				("将玩家 %s 禁新玩家虚转实相关能力的初始时间设为 %s 分"):format(
					player_name,
					init_time
				)
			)
			db:set(player_uuid, init_time)
		end
	end
end

local function handle_new_knwon_player(player)
	local player_uuid = player:uuid_string()
	local player_name = player:name()
	read_init_time(player_name, player_uuid)
	local online_time = db:get(player_uuid)
	if not online_time then
		online_time = 0
	end
	if online_time < threshold_time then
		disable_player_ability(player)
		hot_online_time[player:name()] = online_time
	else
		player:say("检测到您当前为老玩家，已为您打开攻击生物和容器使用权限")
		enable_player_ability(player)
		hot_online_time[player:name()] = nil
	end
end

coromega:when_player_change():start_new(function(player, action)
	if action == "online" then
		coromega:sleep(5.0)
		handle_new_knwon_player(player)
	elseif action == "exist" then
		handle_new_knwon_player(player)
	end
end)

coromega:run()
