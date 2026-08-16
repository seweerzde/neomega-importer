-- ORIG_VERSION_HASH: 4db15cf5dc23197251b93855bad43e5d
-- ORIG_VERSION_HASH 可以帮助 neOmega 判断此 lua 文件中的代码是否被用户修改过
-- 如果此 lua 文件中的代码被用户修改过，那么 neOmega 将不会再修改它以避免错误的覆盖用户修改
-- 如果此 lua 文件中的代码没有被用户修改过，那么 neOmega 将在此插件有更新时自动应用更新
-- 当前状态: 代码未被用户修改，neOmega 将自动应用更新
-- ORIG_VERSION_HASH: END
local omega = require("omega")
local json = require("json")
--- @type Coromega
local coromega = require("coromega").from(omega)

-- 此插件还没做完，别急

local function dump_region_snbt(start_pos, region_size)
    local move_bot = true
    local canvas = coromega:request_structure(start_pos, region_size, move_bot)
    local start_pos = canvas:get_start_pos()
    -- coromega:info_out(start_pos)
    local end_pos = canvas:get_end_pos() -- 注意， end pos 的方块是包括在内的
    -- coromega:info_out(end_pos)
    -- 忽略范围内的空气方块
    local option_ignore_air_block = true
    -- 读取范围内的nbt方块
    local option_ignore_nbt_block = false
    -- 忽略范围内的非nbt方块
    local option_ignore_normal_block = true

    -- 如果只是读取一个方块的方块信息
    -- local block_rtid, found = structure:block({ x = 10001, y = 101, z = 10000 })

    local read_data = ("start: (%s,%s,%s) \nsize: (%s,%s,%s)\n"):format(
        start_pos.x, start_pos.y, start_pos.z, region_size.x, region_size.y, region_size.z
    )

    local reader_fn = function(x, y, z, block_rtid, nbt)
        -- coromega:info_out(x, y, z)
        -- block_rtid:
        -- 方块的 runtime id 随版本变化
        -- 不能用于储存，但是用来运算效率最高, 红石灯在这个版本的值为 265
        -- coromega:info_out(block_rtid)

        -- 方块的 名-值 表示，是玩家最熟悉的形式，但是值的含义是模糊的
        -- 而且，mc 正在逐步弃用这种表示，许多新方块也不再支持这种表示
        -- 所以也不推荐，此版本中 红石灯的表示为 redstone_lamp 0
        -- local block_name, block_value = omega.blocks.rtid_to_legacy_block(block_rtid)
        -- coromega:info_out(("方块名=%s 方块值=%s"):format(block_name, block_value))

        -- -- 方块的 名-状态值 表示，最适合存储的模式，但是相对用起来最困难
        -- -- 但是，我们仍建议使用此种方式，因为这种方式兼容性最好，同时对方块的描述最准确
        -- -- 虽然 lua 现在对 block state 的支持不如 go 那么完善，但是后续会逐步改善这个问题
        local block_name, block_state = omega.blocks.rtid_to_block_name_and_state(block_rtid)
        -- coromega:info_out(("方块名=%s 方块属性=%s"):format(block_name, block_state))

        -- -- nbt 相比 lua 的 table 具有更细致的类型信息，因此它不是一个 table
        -- -- 但是我们可以使用 snbt 表示这个 nbt
        local snbt = nbt:to_str() -- snbt 表示
        -- coromega:info_out(snbt)
        -- -- 我们也可以转换为 lua table， 但是注意，转换会导致类型信息丢失
        -- coromega:info_out(json.encode(nbt:to_table()))

        read_data = read_data .. ("\n@(%s,%s,%s) %s %s\n%s\n"):format(x, y, z, block_name, block_state, snbt)
    end

    canvas:apply_reader_to_blocks(
        start_pos, end_pos,                                                          -- 范围
        reader_fn,                                                                   -- 读取函数
        option_ignore_air_block, option_ignore_nbt_block, option_ignore_normal_block -- 选项
    )
    -- coromega:info_out(read_data)
    -- 考虑实际使用的场景 (读取到文件-应用修改函数修改文件-根据修改后的文件修改对应的方块)把这个路径写死
    local file_name = "区域方块NBT信息"
    local save_path = coromega:data_path_of(("%s.txt"):format(file_name))
    coromega:save_text(save_path, read_data)
    coromega:info_out("数据已经保存到: " .. save_path)
end

-- coromega:start_new(function()
--     coromega:sleep(1)
--     dump_region_snbt({ x = 10001, y = 100, z = 10000 }, { x = 14, y = 3, z = 4 })
-- end)

coromega:run()
