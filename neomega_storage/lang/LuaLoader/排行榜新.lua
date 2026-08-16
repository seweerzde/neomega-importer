-- ORIG_VERSION_HASH: eb3ab52a8a05bbbdb188d31bb600da76
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)

local target_scoreboard_name = coromega.config["目标计分板"]
local max_count = coromega.config["最大计分数量"]
if max_count<1 or max_count>15 then
    max_count=10
end 
local position="sidebar" --"sidebar" 或者 "listbar" (暂停菜单)
if coromega.config["置于暂停界面而不是侧边栏"] then 
    position="listbar"
end 
local scoreboard_name="排行" -- 只是为了标记使用，其实并不是真正的名字
local title = coromega.config["标题"] -- "§9§l排行榜"
local persist_time=coromega.config["轮播时持续时间"] -- 如果存在多个计分板切换，这个计分板每次会持续 persist_time 秒
local add_api_name=("brain/%s/scoreboard_add"):format(position)
local update_api_name=("brain/%s/scoreboard_update"):format(position)

coromega:start_new(function ()
    local _,err=coromega:call_other_plugin_api("brain/enable",{
        name=position
    },1)
    local _,err=coromega:call_other_plugin_api(add_api_name,{
        ["计分板名"]=scoreboard_name,
        ["计分板显示名"]=title,
        ["计分板轮播时间"]=persist_time,
    },1)
end)

coromega:start_new(function ()
    local actual_config,err=coromega:call_other_plugin_api("brain/enable",{
        name="scoreboard",
        config={
            ["每次请求周期_秒"]=4,
        }
    },1)
    if err~=nil then
        error(err)
    else 
        coromega:debug_out("actual config: ",actual_config)
    end
    coromega:when_new_data_in_subscribed_topic_named("brain/scoreboard/score_update"):start_new(function (data)
        -- -- 显示这次获取到的在线的所有人的所有计分板
        -- coromega:info_out("score_update",data)
        -- local players = coromega:get_all_online_players()
        -- for _,player in pairs(players) do
        --     coromega:info_out(player:uuid_string())
        --     -- 查询每个在线人的所有计分板
        --     -- 这个 api 即使玩家不在线也可查询，只要知道 uid 即可
        --     local player_scores,err=coromega:call_other_plugin_api("brain/scoreboard/player_score_by_uid",{
        --         uid=player:uuid_string(),
        --     },1)
        --     -- 显示查询结果
        --     coromega:info_out(player:name(),"scores:",player_scores)
        -- end

        -- 实际上我们不需要自己处理，因为已经提供查询排行数据的服务了

        local rank,err=coromega:call_other_plugin_api("brain/scoreboard/rank_by_socreboard",{
            ["计分板名"]=target_scoreboard_name,
            ["降序排列"]=true,
            ["最大查询数量"]=max_count,
        },1)
        local msg={}
        for _,record in pairs(rank.Results) do 
            msg[record.PlayerName]=record.Score
        end 
        local _,err=coromega:call_other_plugin_api(update_api_name,{
            ["计分板名"]=scoreboard_name,
            ["组名"]="排行",
            ["信息"]=msg
        },1)
    end)
end)

coromega:run()
