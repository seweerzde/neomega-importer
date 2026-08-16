-- ORIG_VERSION_HASH: 841d8450da0d4cd53a069e0645d5b21e
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)
local print = function (...)
    coromega:info_out(...)
end

local bot_name = coromega:bot_name()
local max_online_count = coromega.config["最大游戏人数限制"]

coromega:when_player_change():start_new(function(player, action)
	local online_count = #coromega:get_all_online_players()
	if action == "online" or action == "exist" then
		-- 当玩家在线或者机器人刚进服务器时
		if player:name() == bot_name then
			-- 不管机器人，别自己踢自己了
			return
		end
		if online_count >= max_online_count then
			-- 人数达到限制
			-- 等待几秒，不然踢出菜单不会显示原因
			coromega:sleep(3.0)
			coromega:send_wo_cmd((coromega.config["踢出时的友好提示"]):format(player:name()))
			print(("因为服务器人数达到上限，%s的加入被阻止了"):format(player:name()))
		end
	end
	print(("现在人数(除机器人): %s/%s"):format(online_count - 1, max_online_count))
end)

coromega:run()
