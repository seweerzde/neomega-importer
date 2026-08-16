-- ORIG_VERSION_HASH: fcfc7940fefb4b857f18385790892551
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)

coromega:start_new(function()
	local actual_config, err = coromega:call_other_plugin_api("brain/enable", {
		name = "scoreboard",
		config = {
			["每次请求周期_秒"] = 4,
		},
	}, 1)
end)

coromega
	:when_called_by_game_menu({
		triggers = coromega.config["触发词"],
		argument_hint = "",
		usage = coromega.config["功能提示"],
	})
	:start_new(function(chat)
		local result, err = coromega:call_other_plugin_api("brain/scoreboard/rank_by_socreboard", {
			["计分板名"] = coromega.config["计分板名"],
			["降序排列"] = coromega.config["降序排列"],
			["最大查询数量"] = coromega.config["渲染选项"]["最大显示的人数"],
		}, 1)
		-- coromega:info_out(result)
		local caller_name = chat.name
		local caller = coromega:get_player_by_name(caller_name)
		local this_player = 0
		caller:say(coromega.config["渲染选项"]["开头"])
		for rank, record in pairs(result.Results) do
			local style = coromega.config["渲染选项"]["特定排名渲染样式"][("%s"):format(rank)]
			if not style then
				style = coromega.config["渲染选项"]["普通渲染样式"]
			end
			local text = style
				:gsub("%[i%]", ("%s"):format(rank))
				:gsub("%[player%]", record.PlayerName)
				:gsub("%[score%]", ("%s"):format(record.Score))
			if record.PlayerName == caller_name then
				this_player = record.Score
			end
			caller:say(text)
		end
		local score_text = ("%s"):format(this_player)
		caller:say((coromega.config["渲染选项"]["自己的分数"]):gsub("%[score%]", score_text))
	end)

coromega:run()
