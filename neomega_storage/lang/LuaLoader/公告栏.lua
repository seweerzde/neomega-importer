-- ORIG_VERSION_HASH: 59fa2daf837740810eadc9388f868436
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)
local default_config = {
    -- Upgrade by Yeah
    -- QQ: 1246517085
    -- QQ Group: 870300327
    -- Thank you for your use
    ["Version"] = "0.0.4",
    ["一言刷新时间"] = 5,
    ["默认变量刷新时间"] = 1,
    ["系统变量"] = {
        ["一言"] = {
            ["操作"] = "获取网址",
            ["参数"] = {
                ["请求网址"] = "https://api.lolimi.cn/API/yiyan/api.php",
                ["滚动长度"] = 10
            },
            ["刷新时间"] = 0.5
        },
        ["段子"] = {
            ["操作"] = "获取网址",
            ["参数"] = {
                ["请求网址"] = "https://api.lolimi.cn/API/yiyan/dz.php",
                ["滚动长度"] = 6
            },
            ["刷新时间"] = 0.5
        },
        ["日期"] = {
            ["操作"] = "获取日期",
            ["参数"] = {
                ["星期名字列表"] = {"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"},
                ["格式化文本"] = "[年]/[月]/[日] [星期]"
            },
            ["刷新时间"] = 10
        },
        ["时间"] = {
            ["操作"] = "获取时间",
            ["参数"] = {
                ["中文时间列表"] = {"清晨", "早晨", "午时", "下午", "夜晚", "深夜"},
                ["时间颜色列表"] = {"9", "a", "c", "g", "b", "3"},
                ["格式化文本"] = "[中文时间] §[时间颜色][时]:[分]:[秒]"
            },
            ["刷新时间"] = 1
        },
        ["延迟"] = {
            ["操作"] = "获取延迟",
            ["参数"] = {
                ["颜色列表"] = {"f", "c", "d", "e", "a"},
                ["格式化文本"] = "§[颜色][延迟]"
            },
            ["刷新时间"] = 5
        }
    },
    ["命令变量"] = {
        ["初始化数据计分板"] = {
            ["命令"] = "scoreboard objectives add 数据 dummy",
            ["命令返回信息索引"] = {},
            ["刷新时间"] = 2147483647
        },
        ["初始化扫地机对象"] = {
            ["命令"] = "scoreboard players add 扫地剩余时长 数据 0",
            ["命令返回信息索引"] = {},
            ["刷新时间"] = 2147483647
        },
        ["扫地剩余时长"] = {
            ["命令"] = "scoreboard players remove 扫地剩余时长 数据 1",
            ["命令返回信息索引"] = {"OutputMessages", 1, "Parameters", 4},
            ["对应值"] = {
                ["-*~0"] = {
                    ["替换值"] = "§f[值]",
                    ["执行命令"] = {
                        "tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§a > §a掉落物清理完成\"}]}", 
                        "tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§a > §b共清理(物品数量)§r§b个物品\"}]}", 
                        "kill @e[type=item]", 
                        "scoreboard players set 扫地剩余时长 数据 300"
                    }
                },
                ["1~10"] = {
                    ["执行命令"] = {
                        "tellraw @a {\"rawtext\":[{\"text\":\"§e > §b将于 §a[值]§r§b秒 后清理掉落物\"}]}"
                    },
                    ["替换值"] = "§l§4[值]"
                },
                ["11"] = {
                    ["执行命令"] = {
                        "tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§e > §b即将开始清理掉落物\"}]}"
                    }
                },
                ["12~60"] = {
                    ["替换值"] = "§l§c[值]"
                },
                ["60"] = {
                    ["执行命令"] = {
                        "tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§b > §b将于 §a[值]§r§b秒 后清理掉落物\"}]}"
                    }
                },
                ["59~120"] = {
                    ["替换值"] = "§c[值]"
                },
                ["120"] = {
                    ["执行命令"] = {
                        "tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§b > §b将于 §a[值]§r§b秒 后清理掉落物\"}]}"
                    }
                },
                ["119~180"] = {
                    ["替换值"] = "§d[值]"
                },
                ["180"] = {
                    ["执行命令"] = {
                        "tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§b > §b将于 §a[值]§r§b秒 后清理掉落物\"}]}"
                    }
                },
                ["179~240"] = {
                    ["替换值"] = "§e[值]"
                },
                ["239~+*"] = {
                    ["替换值"] = "§a[值]"
                }
            },
            ["刷新时间"] = 1,
            ["必须是数字"] = true
        },
        ["实体数量"] = {
            ["命令"] = "testfor @e",
            ["命令返回信息索引"] = {"SuccessCount"},
            ["默认值"] = 0,
            ["对应值"] = {
                ["0~199"] = {
                    ["替换值"] = "§a[值]"
                },
                ["200~299"] = {
                    ["替换值"] = "§e[值]"
                },
                ["300~399"] = {
                    ["替换值"] = "§d[值]"
                },
                ["400~499"] = {
                    ["替换值"] = "§c[值]"
                },
                ["500~+*"] = {
                    ["替换值"] = "§l§o§c[值]"
                }
            },
            ["刷新时间"] = 1
        },
        ["物品数量"] = {
            ["命令"] = "testfor @e[type=item]",
            ["命令返回信息索引"] = {"SuccessCount"},
            ["默认值"] = 0,
            ["对应值"] = {
                ["0~24"] = {
                    ["替换值"] = "§a[值]"
                },
                ["25~49"] = {
                    ["替换值"] = "§e[值]"
                },
                ["50~74"] = {
                    ["替换值"] = "§d[值]"
                },
                ["75~99"] = {
                    ["替换值"] = "§c[值]"
                },
                ["100~199"] = {
                    ["替换值"] = "§l§o§c[值]",
                    ["执行命令"] = {
                        "execute unless score 扫地剩余时长 数据 matches ..10 run tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§4 > §c掉落物数量超过100（[值]§r§c）即将开始清理\"}]}",
                        "execute unless score 扫地剩余时长 数据 matches ..10 run scoreboard players set 扫地剩余时长 数据 11"
                    }
                },
                ["200~+*"] = {
                    ["替换值"] = "§l§o§c[值]",
                    ["执行命令"] = {
                        "execute unless score 扫地剩余时长 数据 matches ..1 run tellraw @a {\"rawtext\":[{\"text\":\"§r§b〣§bSweeper\n§4 > §c掉落物数量超过200（[值]§r§c）立即开始清理\"}]}",
                        "execute unless score 扫地剩余时长 数据 matches ..1 run scoreboard players set 扫地剩余时长 数据 1"
                    }
                }
            },
            ["刷新时间"] = 1
        },
        ["在线人数"] = {
            ["命令"] = "testfor @a",
            ["命令返回信息索引"] = {"SuccessCount"}
        },
        ["积分"] = {
            ["命令"] = "scoreboard players test 测试 数据 0 0",
            ["命令返回信息索引"] = {"OutputMessages", 1, "Parameters", 1},
            ["默认值"] = 0,
            ["必须是数字"] = true
        },
        ["在线玩家"] = {
            ["命令"] = "testfor @a",
            ["命令返回信息索引"] = {"OutputMessages", 1, "Parameters", 1}
        }
    },
    ["渐变颜色列表"] = {"4", "c", "6", "e", "g", "p", "n", "q", "a", "2", "s", "b", "1", "t", "9", "u", "d"},
    ["显示项目"] = {
        ["[<|>] `@服务器里面的 {在线玩家} 你们好！@`"] = {
            ["记分"] = 13,
            ["刷新时间"] = 0.5
        },
        ["[<|>] `@欢迎来到本服务器！祝你在这里玩得开心！@`"] = {
            ["记分"] = 12
        },
        ["§7§7§7`***************`"] = {
            ["记分"] = 11,
            ["刷新时间"] = 0.1
        },
        ["[<|>] §b小段子 : {段子}"] = {
            ["记分"] = 10,
            ["刷新时间"] = 0.5
        },
        ["[<|>] `{一言}`"] = {
            ["记分"] = 9,
            ["刷新时间"] = 0.5
        },
        ["[<|>] `测试分数`：<{积分}>"] = {
            ["记分"] = 8
        },
        ["[<|>] §7{日期}"] = {
            ["记分"] = 7
        },
        ["[<|>] §7{时间}"] = {
            ["记分"] = 6
        },
        ["[<|>] <聊天框发>`dev`<获取菜单>"] = {
            ["记分"] = 5
        },
        ["[<|>] [`当前延迟`]§b : {延迟} §bTPS"] = {
            ["记分"] = 4
        },
        ["[<|>] [`在线人数`]§b : {在线人数}"] = {
            ["记分"] = 3
        },
        ["[<|>] [`实体数量`]§b : {实体数量}"] = {
            ["记分"] = 2
        },
        ["[<|>] [`物品数量`]§b : {物品数量}"] = {
            ["记分"] = 1
        },
        ["[<|>] [`扫地剩余`]§b : {扫地剩余时长}§r§b秒"] = {
            ["记分"] = 0
        },
        ["§7`***************`§7"] = {
            ["记分"] = -1,
            ["刷新时间"] = 0.1
        },
        ["[<|>] <@请大家和谐游玩，不要破坏他人游戏体验，共同在服务器中和谐发展（ '▿ ' ）@>§b |"] = {
            ["记分"] = -2,
            ["刷新时间"] = 0.5
        }
    },
    ["全局显示刷新时间"] = 0.5,
    ["全局[xxx]刷新时间"] = 1,
    ["如果存在多个计分板切换，这个计分板每次会持续 轮播时持续时间 秒"] = false,
    ["标题"] = "§6§l公告栏",
    ["置于暂停界面而不是侧边栏"] = false,
    ["轮播时持续时间"] = 20,
    ["范围滚动的长度"] = 10,
    ["使用actionbar而不使用计分板"] = false,
    ["actionbar显示选择器"] = "@a",
    ["actionbar显示间隔"] = 0.2,
    ["actionbar显示后缀"] = "\n"
}
if coromega.config.Version == "0.0.2" or coromega.config.Version == "0.0.3" then
    default_config["aA您的旧配置，请手动更新，谢谢"] = json.decode(json.encode(coromega.config))
    coromega.config = default_config
    coromega:update_config(coromega.config)
end
local position = "sidebar" --"sidebar" 或者 "listbar" (暂停菜单)
if coromega.config["置于暂停界面而不是侧边栏"] then
    position = "listbar"
end
local scoreboard_name = "公告" -- 只是为了标记使用，其实并不是真正的名字
local title = coromega.config["标题"] -- "§6§l公告栏"
local persist_time = coromega.config["轮播时持续时间"] -- 如果存在多个计分板切换，这个计分板每次会持续 persist_time 秒
local add_api_name = ("brain/%s/scoreboard_add"):format(position)
local update_api_name = ("brain/%s/scoreboard_update"):format(position)
local links = {}
local global_progress = 0

local variables = {}
-- 如果你需要调试请将下面一段解除注释，关于调试的方法请参考文档
-- local dbg = require('emmy_core')
-- dbg.tcpConnect('localhost', 9966)
-- print("waiting...")
-- for i=1,1000 do -- 调试器需要一些时间来建立连接并交换所有信息
--     -- 如果始终无法命中断点，你可以尝试将 1000 改的更大
--     print(".")
-- end
-- print("end")
local gradient_table = coromega.config["渐变颜色列表"]
-- 滚动文本函数
local function scroll_text(text, progress)
    local length = #text
    progress = progress % length  -- 确保进度在有效范围内
    return text:sub(progress + 1) .. text:sub(1, progress)  -- 返回滚动后的文本
end

-- 渐变文本函数
local function gradient_text(text, progress)
    local length = #text
    local gradient_length = #gradient_table
    local result = {}  -- 存储最终结果的表
    local non_space_index = 0  -- 统计非空格字符的索引

    progress = progress % gradient_length  -- 确保进度在渐变表的有效范围内

    for i = 1, length do
        local char = text:sub(i, i)
        if char ~= " " then
            non_space_index = non_space_index + 1
            local gradient_char = gradient_table[(non_space_index + progress - 1) % gradient_length + 1]
            result[i] = "§" .. gradient_char .. char  -- 添加渐变字符
        else
            result[i] = " "  -- 保持空格
        end
    end

    return table.concat(result)  -- 返回连接后的结果
end

-- 添加渐变到文本的函数
local function add_gradient_to_text(text, progress)
    local gradient_length = #gradient_table
    progress = progress % gradient_length  -- 确保进度在有效范围内
    local gradient_char = gradient_table[progress + 1]  -- 获取对应的渐变字符
    return "§" .. gradient_char .. text  -- 返回添加渐变后的文本
end

-- 限定长度滚动函数
local function limited_scroll_text(text, progress, max_length)
    local text_length = #text
    local effective_length = math.min(max_length, text_length)  -- 计算有效长度
    local need_progress = progress
    progress = progress % text_length  -- 确保进度在有效范围内

    local start_pos = progress < text_length and progress or text_length - (progress - text_length)
    local result_text = text:sub(start_pos + 1) .. text:sub(1, start_pos)  -- 生成滚动结果
    result_text = result_text:sub(1, effective_length)  -- 截取到最大长度

    local is_complete = need_progress + max_length >= text_length  -- 判断是否已完成滚动
    return result_text, is_complete  -- 返回结果和状态
end

function is_in_range(A, B)
    -- 使用模式匹配提取范围的起始和结束值
    local startNum, endNum = B:match("(%S+)%s*~%s*(%S+)")

    if not startNum or not endNum then
        return false
    end
    -- 将提取的值转换为数字或处理特殊情况
    if startNum == "-*" then
        startNum = -math.huge  -- 表示负无穷
    else
        startNum = tonumber(startNum) or -math.huge  -- 如果不是数字，则设为负无穷
    end

    if endNum == "+*" then
        endNum = math.huge  -- 表示正无穷
    else
        endNum = tonumber(endNum) or math.huge  -- 如果不是数字，则设为正无穷
    end

    -- 处理范围表示，确保startNum是较小的数
    if startNum > endNum then
        startNum, endNum = endNum, startNum
    end

    -- 判断A是否在范围内
    return A >= startNum and A <= endNum
end

-- 变量赋值
coromega:start_new(function()
    -- 一言变量的协程
    local function http(args)
        -- 发送HTTP请求获取一言
        if not links[args["请求网址"]] then
            local response, err = coromega:http_request("get", args["请求网址"])
            if err ~= nil then
                -- 如果请求出错，输出警告信息
                coromega:warning_out(err)
                return ""
            else
                links[args["请求网址"]] = { ["内容"] = response.body, ["显示"] = limited_scroll_text(response.body, 0, args["滚动长度"] ), ["进度"] = 0 }
            end
        end
        local finish = false
        links[args["请求网址"]]["显示"], finish  = limited_scroll_text(links[args["请求网址"]]["内容"], links[args["请求网址"]]["进度"], args["滚动长度"] )
        links[args["请求网址"]]["进度"] = links[args["请求网址"]]["进度"] + 1
        local display = links[args["请求网址"]]["显示"]
        if finish then
            links[args["请求网址"]] = nil
        end
        return display  -- 返回内容
    end

    -- 时间变量的协程
    local function get_time(args)
        -- 获取当前时间
        local now_time = coromega:now()
        local cn_hint = ""  -- 中文提示
        local color_code = "."  -- 默认颜色代码

        -- 获取小时、分钟、秒钟
        local hour = tonumber(os.date("%H", now_time))
        local minute = tonumber(os.date("%M", now_time))
        local second = tonumber(os.date("%S", now_time))
        local hints = args["中文时间列表"]
        
        local color_codes = args["时间颜色列表"]
        
        local cn_hint, color_code
        
        if hour >= 4 and hour < 7 then
            cn_hint = hints[1]
            color_code = color_codes[1]
        elseif hour >= 7 and hour < 11 then
            cn_hint = hints[2]
            color_code = color_codes[2]
        elseif hour >= 11 and hour < 13 then
            cn_hint = hints[3]
            color_code = color_codes[3]
        elseif hour >= 13 and hour < 17 then
            cn_hint = hints[4]
            color_code = color_codes[4]
        elseif hour >= 17 and hour < 22 then
            cn_hint = hints[5]
            color_code = color_codes[5]
        elseif (hour >= 22 and hour <= 23) or (hour >= 0 and hour < 4) then
            cn_hint = hints[6]
            color_code = color_codes[6]
        end

        -- 格式化时间
        return args["格式化文本"]
            :gsub("%[中文时间%]", cn_hint)
            :gsub("%[时间颜色%]", color_code)
            :gsub("%[时%]", tostring(hour))
            :gsub("%[分%]", tostring(minute))
            :gsub("%[秒%]", tostring(second))
    end

    -- 日期变量的协程
    local function get_date(args)
        -- 获取当前时间
        local now_time = coromega:now()

        -- 获取当前年份、月份和日期
        local year = tonumber(os.date("%Y", now_time))
        local month = tonumber(os.date("%m", now_time))
        local day = tonumber(os.date("%d", now_time))
        local day_index = tonumber(os.date("%w", now_time))  -- 获取星期几 (0=Sunday, 6=Saturday)

        -- 列表定义每一天的英文名称
        local days = args["星期名字列表"]
        local day_name = days[day_index + 1]  -- 获取当前星期的英文名称

        -- 格式化日期并赋值给变量
        return args["格式化文本"]
            :gsub("%[年%]", tostring(year))
            :gsub("%[月%]", tostring(month))
            :gsub("%[日%]", tostring(day))
            :gsub("%[星期%]", day_name)
    end

    -- 延迟监测的协程
    local function get_tps(args)
        -- 计算当前同步比率的延迟值
        local tps = math.floor((coromega:sync_ratio() * 20) * 10 + 0.5) / 10
        
        -- 初始化颜色代码为 '.'
        local color_code = "."

        -- 根据延迟值设置颜色代码
        local color_codes = args["颜色列表"]

        if tps > 18 then
            color_code = color_codes[5]  -- 优良延迟
        elseif tps <= 18 and tps > 12 then
            color_code = color_codes[4]  -- 良好延迟
        elseif tps <= 12 and tps > 7 then
            color_code = color_codes[3]  -- 一般延迟
        elseif tps <= 7 and tps > 0 then
            color_code = color_codes[2]  -- 较差延迟
        else
            color_code = color_codes[1]  -- 极差延迟
        end
        
        return args["格式化文本"]
            :gsub("%[颜色%]", color_code)
            :gsub("%[延迟%]", tostring(tps))
    end

    -- 系统变量的协程
    coromega:start_new(function()
        -- 遍历配置中的所有系统变量
        for variable_name, content in pairs(coromega.config["系统变量"]) do
            coromega:start_new(function()
                while true do
                    if content["操作"] == "获取网址" then
                        variables[variable_name] = http(content["参数"])
                    elseif content["操作"] == "获取时间" then
                        variables[variable_name] = get_time(content["参数"])
                    elseif content["操作"] == "获取日期" then
                        variables[variable_name] = get_date(content["参数"])
                    elseif content["操作"] == "获取延迟" then
                        variables[variable_name] = get_tps(content["参数"])
                    end
                    coromega:sleep(content["刷新时间"])
                end
            end)
        end
    end)
    -- 命令执行的协程
    coromega:start_new(function()
        -- 遍历配置中的所有命令变量
        for variable_name, command_content in pairs(coromega.config["命令变量"]) do
            local command_result = ""  -- 初始化命令结果变量
            coromega:start_new(function()
                while true do
                    -- 检查命令内容是否存在
                    if command_content["命令"] then
                        -- 发送WebSocket命令并获取结果
                        command_result = coromega:send_ws_cmd(command_content["命令"], true)

                        -- 如果启用测试模式，输出命令结果到日志
                        if command_content["Test"] then
                            coromega:info_out(variable_name .. "的命令JSON输出：" .. json.encode(command_result))
                        end

                        -- 根据返回信息索引提取结果
                        for _, key in ipairs(command_content["命令返回信息索引"]) do
                            if command_result then
                                command_result = command_result[key]  -- 提取指定键的值
                            else
                                -- 如果没有返回结果，则使用默认值
                                command_result = command_content["默认值"] or ""
                                break  -- 跳出循环，避免继续处理
                            end
                        end
                        if command_content["必须是数字"] and not tonumber(command_result) then
                            command_result = command_content["默认值"] or 0
                        end
                        local result = command_result
                        local entry = { pattern = "%((.-)%)", func = function(variable_name) return tostring(variables[variable_name]) end }

                        -- 处理对应值
                        if command_content["对应值"] then
                            for range, value in pairs(command_content["对应值"]) do
                                -- 精确匹配替换
                                if tostring(command_result) == range then
                                    if value["执行命令"] then
                                        for i, command in ipairs(value["执行命令"]) do
                                            coromega:send_wo_cmd(command:gsub("%[值%]", tostring(result)):gsub(entry.pattern, entry.func))
                                        end
                                    end
                                    if value["替换值"] then
                                        command_result = value["替换值"]:gsub("%[值%]", tostring(result)):gsub(entry.pattern, entry.func)
                                        break
                                    end
                                -- 数值范围替换
                                elseif tonumber(command_result) and is_in_range(tonumber(command_result), range) then
                                    if value["替换值"] then
                                        command_result = value["替换值"]:gsub("%[值%]", tostring(result)):gsub(entry.pattern, entry.func)  -- 用实际值替换占位符
                                    end
                                    if value["执行命令"] then
                                        for i, command in ipairs(value["执行命令"]) do
                                            coromega:send_wo_cmd(command:gsub("%[值%]", tostring(result)):gsub(entry.pattern, entry.func))
                                        end
                                    end
                                end
                            end
                        end

                        -- 确保命令结果转换为字符串类型
                        command_result = tostring(command_result)  
                    end

                    -- 更新相应的变量
                    variables[variable_name] = command_result
                    -- 按照配置的刷新时间更新变量，默认为全局默认刷新时间
                    coromega:sleep(command_content["刷新时间"] or coromega.config["默认变量刷新时间"])
                end
            end)
        end
    end)
end)

-- 公告栏显示
coromega:start_new(function()
    if not coromega.config["使用actionbar而不使用计分板"] then
        -- 启用Omega Brain功能
        local _, err = coromega:call_other_plugin_api("brain/enable", { name = position }, 1)
    
        -- 设置计分板的基本信息，包括名称、显示名和轮播时间
        local _, err = coromega:call_other_plugin_api(add_api_name, {
            ["计分板名"] = scoreboard_name,
            ["计分板显示名"] = title,
            ["计分板轮播时间"] = persist_time,
        }, 1)
    end

    local function generate_display_item(handled_display_item, progress)
        local patterns = {
            { pattern = "%[%((.-)%)%]", func = function(handle) return tostring(scroll_text(handle, global_progress)) end },
            { pattern = "%[@(.-)@%]", func = function(handle)
                local text, t = limited_scroll_text(handle, global_progress, coromega.config["范围滚动的长度"])
                return tostring(text)
            end },
            { pattern = "%[<(.-)>%]", func = function(handle) return tostring(add_gradient_to_text(handle, global_progress)) end },
            { pattern = "%[`(.-)`%]", func = function(handle) return tostring(gradient_text(handle, global_progress)) end },

            { pattern = "{(.-)}", func = function(variable_name) return tostring(variables[variable_name]) end },
            { pattern = "%((.-)%)", func = function(handle) return tostring(scroll_text(handle, progress)) end },
            { pattern = "@(.-)@", func = function(handle)
                local text, t = limited_scroll_text(handle, progress, coromega.config["范围滚动的长度"])
                return tostring(text)
            end },
            { pattern = "<(.-)>", func = function(handle) return tostring(add_gradient_to_text(handle, progress)) end },
            { pattern = "`(.-)`", func = function(handle) return tostring(gradient_text(handle, progress)) end }
        }

        for _, entry in ipairs(patterns) do
            handled_display_item = handled_display_item:gsub(entry.pattern, entry.func)
        end

        return handled_display_item
    end

    coromega:start_new(function()
        while true do
            global_progress = global_progress + 1
            coromega:sleep(coromega.config["全局[xxx]刷新时间"])
        end
    end)

    local index = 1
    local display_items = {}
    for item, value in pairs(coromega.config["显示项目"]) do
        local previous_display_item = ""
        local id = index
        local display_item = item
        local score = value["记分"]

        coromega:start_new(function()
            while coromega.config["使用actionbar而不使用计分板"] do
                local actionbar = {
                    rawtext = {}
                }
                -- 将键值对提取到一个数组中
                local sorted_items = {}
                for sorted_item in pairs(display_items) do
                    table.insert(sorted_items, sorted_item)
                end
                
                -- 使用 table.sort 进行逆排序
                table.sort(sorted_items, function(a, b)
                    return display_items[a] > display_items[b]  -- 根据值进行比较
                end)
                for _, key in ipairs(sorted_items) do
                    table.insert(actionbar.rawtext, { text = ("%s\n"):format(key)})
                end
                table.insert(actionbar.rawtext, { text = coromega.config["actionbar显示后缀"] })
                coromega:send_wo_cmd(("titleraw %s actionbar %s"):format(coromega.config["actionbar显示选择器"], json.encode(actionbar)))
                coromega:sleep(coromega.config["actionbar显示间隔"])
            end
        end)
        
        coromega:start_new(function()
            coromega:sleep(math.random(10, 100) / 10)
            local progress = 0

            while true do
                coromega:sleep(value["刷新时间"] or coromega.config["全局显示刷新时间"])
                local handled_display_item = generate_display_item(display_item, progress)

                if handled_display_item ~= previous_display_item then
                    display_items[previous_display_item] = nil
                    display_items[handled_display_item] = value["记分"]
                    if not coromega.config["使用actionbar而不使用计分板"] then
                        local _, err = coromega:call_other_plugin_api(update_api_name, {
                            ["计分板名"] = scoreboard_name,
                            ["组名"] = tostring(id),  -- 使用ID作为组名
                            ["信息"] = {[handled_display_item] = score},  -- 显示的新内容
                        }, 1)
                    end
                    previous_display_item = handled_display_item
                end

                progress = progress + 1
            end
        end)

        index = index + 1
    end
end)

coromega:run()
