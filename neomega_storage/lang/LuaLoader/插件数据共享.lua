-- ORIG_VERSION_HASH: ecc8e0c16dc07af8512b3419c0019b8b
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
package.path = ("%s;%s"):format(
    package.path,
    omega.storage_path.get_code_path("LuaLoader", "?.lua")
)
--- @type Coromega
local coromega = require("coromega").from(omega)

--[[-----------------------------------数据库共享---------------------------------------

    你可以通过跨插件api:"database/access"访问一个被多插件访问的数据库，当你使用该api
    来读写你的数据库时，请勿再在其他地方再读写同一个数据库（特别是写）
    用法：
    向跨插件通信api:"database/access"发送如下格式的操作数据：

    1、获取指定数据
    {type = "get", db_name = [数据库名], key = [键名]}

    2、获取某个数据库全部数据
    {type = "get/all", db_name = [数据库名]}

    3、写入指定数据并将操作数据原路返回
    {type = "set", db_name = [数据库名], key = [键名], value = [要存储的值]}

    4、删除指定数据并返回删除的值
    {type = "delete", db_name = [数据库名], key = [键名]}

5、检查数据，如果存在则返回，不存在则保存，
    返回值中value表示返回的值，loaded表示是否已存在，
    执行途中不会挂起
    {type = "load_or_store", db_name = [数据库名], key = [键名], value = [要存储的值]}

--------------------------------------------------------------------------------------]]

--- 数据库Cache
--- @class DataBaseCache
local DataBaseCache = {}

--- 初始化DataBaseCache类的新实例
--- @return DataBaseCache @DataBaseCache类实例
function newDataBaseCache()
    --- @class DataBaseCache
    local instance = {
        db_list = {},
        cache = {}
    }
    setmetatable(instance, { __index = DataBaseCache })
    return instance
end

--- 从数据库加载数据并缓存
--- @param db_name string 数据库名
function DataBaseCache:load_db(db_name)
    if db_name and not self.cache[db_name] then
        self.db_list[db_name] = coromega:key_value_db(db_name)
        self.cache[db_name] = {}
        self.db_list[db_name]:iter(function(key, value)
            self.cache[db_name][key] = value
            return true
        end)
    end
end

--- 从缓存中获取数据，如果数据不存在则从数据库获取
--- @param db_name string 数据库名
--- @param key any 缓存键
--- @return any @缓存值
function DataBaseCache:get_data(db_name, key)
    self:load_db(db_name)
    return self.cache[db_name][key]
end

--- 将数据写入数据库，并更新缓存
--- @param db_name string 数据库名
--- @param key any 缓存键
--- @param value any 缓存值
function DataBaseCache:write_data(db_name, key, value)
    self:load_db(db_name)
    self.cache[db_name][key] = value
    self.db_list[db_name]:set(key, value)
end

--- 删除数据库指定数据，并更新缓存
--- @param db_name string 数据库名
--- @param key string 缓存键
--- @return any @删除的值，相当于弹出
function DataBaseCache:delete_data(db_name, key)
    self:load_db(db_name)
    local old_val = self.cache[db_name][key]
    self.cache[db_name][key] = nil
    self.db_list[db_name]:delete(key)
    return old_val
end

--- 获取指定数据库所有数据
--- @param db_name string 数据库名
--- @return table @指定数据库数据
function DataBaseCache:get_all_data(db_name)
    self:load_db(db_name)
    return self.cache[db_name]
end

--- 如果数据存在则返回，不存在则保存
--- @param db_name string 数据库名
--- @return table @返回数据与是否存在，否则代表保存
function DataBaseCache:load_or_store(db_name, key, value)
    self:load_db(db_name)
    if self.cache[db_name][key] then
        return {value = self.cache[db_name][key],loaded = true}
    elseif db_name then
        self.cache[db_name][key] = value
        self.db_list[db_name]:set(key, value)
    end
    return {value = value,loaded = false}
end

--- 实例
local db_cache = newDataBaseCache()

--- 开放的跨插件通信
coromega:when_called_by_api_named("database/access"):start_new(function(data, set_result)
    -- data = {type = "", db_name = "", key = any, value = any }
    if data.type then
        if data.type == "get" then
            if data.db_name and data.key then
                local result = db_cache:get_data(data.db_name, data.key)
                set_result(result)
                return
            end
        elseif data.type == "get/all" then
            if data.db_name then
                local result = db_cache:get_all_data(data.db_name)
                set_result(result)
                return
            end
        elseif data.type == "set" then
            if data.db_name and data.key then
                db_cache:write_data(data.db_name, data.key, data.value)
                set_result(data)
                return
            end
        elseif data.type == "delete" then
            if data.db_name and data.key then
                local result = db_cache:delete_data(data.db_name, data.key)
                set_result(result)
                return
            end
elseif data.type == "load_or_store" then
            if data.db_name and data.key then
                set_result(db_cache:load_or_store(data.db_name, data.key, data.value))
                return
            end
        end
    end
    set_result(nil)
end)

--[[-----------------------------------临时数据共享--------------------------------------

    你可以通过跨插件api:"temp_data/access"访问一个被多插件访问的临时数据，
    临时数据每次启动都会清空，其读取不经过数据库
    用法：
    向跨插件通信api:"temp_data/access"发送如下格式的操作数据：

    1、获取指定临时数据
    {type = "get", table_name = [临时数据表名], key = [键名]}

    2、获取某个临时数据全部数据
    {type = "get/all", table_name = [临时数据表名]}

    3、写入指定数据并将操作数据原路返回
    {type = "set", table_name = [临时数据表名], key = [键名], value = [要存储的值]}

    4、删除指定数据并返回删除的值
    {type = "delete", table_name = [临时数据表名], key = [键名]}

    5、检查数据，如果存在则返回，不存在则保存，
    返回值中value表示返回的值，loaded表示是否已存在，
    执行途中不会挂起
    {type = "load_or_store", table_name = [临时数据表名], key = [键名], value = [要存储的值]}

--------------------------------------------------------------------------------------]]

--- 数据库Cache
--- @class TempDataCache
local TempDataCache = {}

--- 初始化TempDataCache类的新实例
--- @return TempDataCache @TempDataCache类实例
function newTempDataCache()
    --- @class TempDataCache
    local instance = {
        cache = {}
    }
    setmetatable(instance, { __index = TempDataCache })
    return instance
end

--- 从缓存中获取数据
--- @param table_name string 数据表名
--- @param key any 缓存键
--- @return any @缓存值
function TempDataCache:get_data(table_name, key)
    if self.cache[table_name] then
        return self.cache[table_name][key]
    end
    return nil
end

--- 将数据写入临时数据表，并更新缓存
--- @param table_name string 数据表名
--- @param key any 缓存键
--- @param value any 缓存值
function TempDataCache:write_data(table_name, key, value)
    self.cache[table_name] = self.cache[table_name] or {}
    self.cache[table_name][key] = value
end

--- 删除数据库指定数据，并更新缓存
--- @param table_name string 数据表名
--- @param key string 缓存键
--- @return any @删除的值，相当于弹出
function TempDataCache:delete_data(table_name, key)
    if not self.cache[table_name] then
        return nil
    end
    local old_val = self.cache[table_name][key]
    self.cache[table_name][key] = nil
    return old_val
end

--- 获取指定数据表所有数据
--- @param table_name string 数据表名
--- @return any @指定数据表数据
function TempDataCache:get_all_data(table_name)
    if not self.cache[table_name] then
        return nil
    end
    return self.cache[table_name]
end

--- 如果数据存在则返回，不存在则保存
--- @param table_name string 数据库名
--- @return table @返回数据与是否存在，否则代表保存
function TempDataCache:load_or_store(table_name, key, value)
    if table_name and self.cache[table_name] and self.cache[table_name][key] then
        return {value = self.cache[table_name][key],loaded = true}
    elseif table_name then
        self.cache[table_name] = self.cache[table_name] or {}
        self.cache[table_name][key] = value
    end
    return {value = value,loaded = false}
end

--- 实例
local temp_data_cache = newTempDataCache()

--- 开放的跨插件通信
coromega:when_called_by_api_named("temp_data/access"):start_new(function(data, set_result)
    -- data = {type = "", table_name = "", key = any, value = any }
    if data.type then
        if data.type == "get" then
            if data.table_name and data.key then
                local result = temp_data_cache:get_data(data.table_name, data.key)
                set_result(result)
                return
            end
        elseif data.type == "get/all" then
            if data.table_name then
                local result = temp_data_cache:get_all_data(data.table_name)
                set_result(result)
                return
            end
        elseif data.type == "set" then
            if data.table_name and data.key then
                temp_data_cache:write_data(data.table_name, data.key, data.value)
                set_result(data)
                return
            end
        elseif data.type == "delete" then
            if data.table_name and data.key then
                local result = temp_data_cache:delete_data(data.table_name, data.key)
                set_result(result)
                return
            end
        elseif data.type == "load_or_store" then
            if data.table_name and data.key then
                set_result(temp_data_cache:load_or_store(data.table_name, data.key, data.value))
                return
            end
        end
    end
    set_result(nil)
end)

coromega:run()
