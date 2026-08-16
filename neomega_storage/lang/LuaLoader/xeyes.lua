-- ORIG_VERSION_HASH: 5d28178eae990f09684fb6cc37b3c107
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

print("config of xeyes:  ",json.encode(coromega.config))

-- 如果你需要调试请将下面一段解除注释，关于调试的方法请参考文档
-- local dbg = require('emmy_core')
-- dbg.tcpConnect('localhost', 9966)
-- print("waiting...")
-- for i=1,1000 do -- 调试器需要一些时间来建立连接并交换所有信息
--     -- 如果始终无法命中断点，你可以尝试将 1000 改的更大
--     print(".")
-- end
-- print("end")



local slots_angle=15
local h_slots=7
local h_right_limit=(slots_angle/2)+((h_slots-1)/2)*slots_angle
local h_left_limit=-h_right_limit
local last_y={}
local last_horizental={}
local xeye_on={}

coromega:start_new(function ()
    coromega:call_other_plugin_api("brain/enable",{
        name="player_eye",
        config={
            ["每秒请求次数"]=4,
        }
    },1)
end)

coromega:when_called_by_game_menu({
    triggers = { "xeye" },
    argument_hint = "",
    usage = "启用/关闭 xeye",
}):start_new(function(chat)
    local caller_name = chat.name
    if xeye_on[caller_name] then 
        xeye_on[caller_name]=false
    else 
        xeye_on[caller_name]=true
        last_y[caller_name]=nil 
        last_horizental[caller_name]=nil
    end 
end)


coromega:start_new(function ()
    coromega:when_new_data_in_subscribed_topic_named("brain/player_eye/update"):start_new(function (eye_poses)
        for player_name,eye_pos in pairs(eye_poses) do
            if xeye_on[player_name] then
                if last_horizental[player_name]==nil then
                    last_horizental[player_name]=eye_pos["水平角度"]
                end 
                if last_y[player_name]==nil then
                    last_y[player_name]=eye_pos["Y"]
                end 
                local jump=(eye_pos["Y"]-last_y[player_name])>0
                local down=(eye_pos["Y"]-last_y[player_name])<0
                last_y[player_name]=eye_pos["Y"]
                local now_h=eye_pos["水平角度"]
                local last_h=last_horizental[player_name]
                local h_offset=math.abs(now_h-last_h)
                if math.abs(now_h-(last_h+360))<h_offset then 
                    last_h=last_h+360
                end 
                if math.abs(now_h-(last_h-360))<h_offset then 
                    last_h=last_h-360
                end 
                h_offset=now_h-last_h

                if h_offset<= h_left_limit then 
                    h_offset=h_left_limit+1
                end 
                if h_offset> h_right_limit then 
                    h_offset=h_right_limit
                end 
                local h_i=math.floor((h_offset+slots_angle/2)/slots_angle)
                local v_i =eye_pos["垂直视线"]

                local m ="|"
                for row = -2, 2 do
                    for col=-((h_slots-1)/2),((h_slots+1)/2) do 
                        if row==-v_i and col==h_i then
                            m=m.."#"
                        else 
                            m=m.."_"
                        end 
                        
                    end 
                    if row~=2 then
                        m=m.."|\n|"
                    else 
                        m=m.."|"
                    end
                end
                if jump then
                    m=m.."\n > 跳起!\n|"
                end 
                if down then
                    m=m.."\n > 落下!\n|"
                end 
                m=m..("\n xeye\n[%s,%s,%s]\n[维度%s]"):format(
                    math.ceil(eye_pos["X"]),
                    math.ceil(eye_pos["Y"]),
                    math.ceil(eye_pos["Z"]),
                    eye_pos["维度"])
                coromega:send_wo_cmd(("title %s actionbar %s"):format(player_name,m))
            end
        end 
    end)
end)

coromega:run()
