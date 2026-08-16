-- ORIG_VERSION_HASH: 91d354569510f497778a76dc5a567fa5
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
-- 活力API保活插件 - 自动刷新G79 Token
-- 作者: kebai
-- 版本: 0.1.0

local omega = require("omega")
package.path = ("%s;%s"):format(
    package.path,
    omega.storage_path.get_code_path("LuaLoader", "?.lua")
)
local coromega = require("coromega").from(omega)
local json = require("json")

-- ANSI颜色代码
local colors = {
    reset = "\27[0m",
    red = "\27[31m",      -- 错误
    green = "\27[32m",    -- 成功
    yellow = "\27[33m",   -- 警告
    blue = "\27[34m",     -- 信息
    cyan = "\27[36m",     -- 提示
}

-- 彩色打印函数
local function print_info(msg)
    print(colors.blue .. msg .. colors.reset)
end

local function print_success(msg)
    print(colors.green .. msg .. colors.reset)
end

local function print_error(msg)
    print(colors.red .. msg .. colors.reset)
end

local function print_warning(msg)
    print(colors.yellow .. msg .. colors.reset)
end

-- 获取配置
-- 使用omega.config API读取配置
local config = ud2lua(omega.config:user_data())

-- 读取配置项
local openapi_url = config["OpenAPI地址"] or "https://nv1.nethard.pro/api/open-api"
local api_key = config["API密钥"] or "open-api"
local caller = config["调用方"] or "helperbot"
local refresh_interval = (config["自动刷新间隔(分钟)"] or 25) * 60
local enable_keepalive = config["启用自动保活"]
if enable_keepalive == nil then
    enable_keepalive = true
end
local refresh_on_start = config["启动时立即刷新"]
if refresh_on_start == nil then
    refresh_on_start = true
end

print_info("[活力保活] 插件已加载")
print_info(string.format("[活力保活] API地址: %s", openapi_url))
print_info(string.format("[活力保活] 调用方: %s", caller))
print_info(string.format("[活力保活] 刷新间隔: %d 分钟", refresh_interval / 60))
print_info(string.format("[活力保活] API密钥: %s", api_key:sub(1, 8) .. "..."))

-- 获取基础URL
local function get_base_url()
    local url = openapi_url:gsub("/$", "")
    if url:match("/open%-api$") then
        return url:sub(1, -10)
    elseif url:match("/api/") then
        local pos = url:find("/api/")
        return url:sub(1, pos + 3)
    end
    return url
end

-- 启动协程处理保活任务
coromega:start_new(function()
    -- 获取sdkuid
    local function fetch_sdkuid()
        local url = openapi_url:gsub("/$", "") .. "/user/getLoginUserSAuth"
        local response, err = coromega:http_get(url, {
            headers = {
                authorization = api_key,
                ["X-Caller"] = caller
            },
            timeout = "30s"
        })

        if err then
            print_error("[活力保活] 获取 sauth 失败: " .. tostring(err))
            return nil
        end

        if not response or not response.body then
            print_error("[活力保活] 获取 sauth 失败: 无响应数据")
            return nil
        end

        local success, data = pcall(json.decode, response.body)
        if not success or not data then
            print_error("[活力保活] 解析 sauth 响应失败")
            return nil
        end

        if data.data and data.data.sauth and data.data.sauth.sdkuid then
            return data.data.sauth.sdkuid
        end

        return nil
    end

    -- 刷新Token
    local function refresh_token(sdkuid)
        local base_url = get_base_url()
        local url = base_url .. "/vitalityApi/refresh"
        local request_body = json.encode({sdkuid = sdkuid})

        local response, err = coromega:http_post(url, {
            headers = {
                authorization = api_key,
                ["X-Caller"] = caller,
                ["Content-Type"] = "application/json"
            },
            body = request_body,
            timeout = "30s"
        })

        if err then
            print_error("[活力保活] 刷新 Token 失败: " .. tostring(err))
            return false
        end

        if not response or not response.body then
            print_error("[活力保活] 刷新 Token 失败: 无响应数据")
            return false
        end

        local success, data = pcall(json.decode, response.body)
        if not success or not data then
            print_error("[活力保活] 解析刷新响应失败")
            return false
        end

        -- 检查响应中的success字段
        if data.success then
            local result_data = data.data or {}
            if type(result_data) == "table" then
                local ttl = result_data.ttl or "N/A"
                local expiry = result_data.expiry or "N/A"
                print_success(string.format("[活力保活] 刷新成功 | TTL: %s | 过期: %s", ttl, expiry))
            else
                print_success("[活力保活] Token 刷新成功")
            end
            return true
        else
            print_error(string.format("[活力保活] Token 刷新失败: %s", data.error or "未知错误"))
            return false
        end
    end

    -- 执行保活操作
    local function do_keepalive()
        print_info("[活力保活] 开始执行保活操作...")
        local sdkuid = fetch_sdkuid()

        if not sdkuid then
            print_warning("[活力保活] 无法获取 sdkuid，保活失败")
            return false
        end

        print_info(string.format("[活力保活] 获取到 sdkuid: %s", sdkuid))
        return refresh_token(sdkuid)
    end

    -- 检查是否启用保活
    if not enable_keepalive then
        print_warning("[活力保活] 自动保活已禁用")
        return
    end

    -- 启动时立即刷新
    if refresh_on_start then
        do_keepalive()
    end

    -- 创建定时循环
    print_info(string.format("[活力保活] 开始定时保活循环，间隔 %d 分钟", refresh_interval / 60))
    local mux_poller = omega.listen.new_mux_poller()

    while true do
        -- 等待指定时间
        local event = mux_poller:event_after(refresh_interval, "refresh")
        event = mux_poller:block_get_next()

        if event.type == mux_poller.event_after then
            do_keepalive()
        end
    end
end)

-- 启动协程系统
coromega:run()
