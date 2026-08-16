-- ORIG_VERSION_HASH: 9d625a31598fc24b4f43f3ed59bcd611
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

local structures = omega.structures
local blocks = structures.blocks
local files_dir = omega.storage_path.get_data_file_path()
global_info = {
    build_option = nil,
    target_structure_dir = nil,
    target_structure = nil,
}
local progress_poller = nil
local record_file = omega.storage_path.get_data_file_path("导入进度.json")
local mux_poller = omega.listen.make_mux_poller()

local function add_pos(pos_1, pos_2)
    return {
        x = pos_1.x + pos_2.x,
        y = pos_1.y + pos_2.y,
        z = pos_1.z + pos_2.z
    }
end

local function alter_structure(source_structure, alter_option)
    omega.storage_path.remove(alter_option.operation_structure_dir)
    global_info.target_structure_dir = alter_option.operation_structure_dir
    local target_structure = structures.open_or_create_structure(alter_option.operation_structure_dir)
    print("正在从源建筑中裁剪出指定范围, 请稍等...\n")
    structures.copy_structure(source_structure, target_structure,
        alter_option.source_start, alter_option.source_end, alter_option.offset)
    local target_start_pos = add_pos(alter_option.source_start, alter_option.offset)
    target_structure:set_start_pos(target_start_pos)
    local target_end_pos = add_pos(alter_option.source_end, alter_option.offset)
    target_structure:set_end_pos(target_end_pos)
    target_structure:set_structure_name(source_structure:get_structure_name())
    target_structure:set_must_block_state(source_structure:get_must_block_state())
    source_structure:close()
    -- if alter_option.mask_command_block then
    --     print("开始修改目标建筑(无效化命令块), 请稍等...\n")
    --     local alter_fn = function(x, y, z, block_rtid, nbt)
    --         local nbt_type = nbt:get_id()
    --         -- 只需修改命令块的命令
    --         if nbt_type == "CommandBlock" then
    --             local key_name = nbt:get_string("Command")
    --             -- 将命令块的命令前加一个"#",这样命令块就不会执行命令了,你也可以做其他修改
    --             nbt:set_string("Command", "#" .. key_name)
    --         end
    --         return block_rtid, nbt
    --     end
    --     -- 忽略范围内的空气方块
    --     local option_ignore_air_block = true
    --     -- 修改范围内的nbt方块
    --     local option_ignore_nbt_block = false
    --     -- 忽略范围内的非nbt方块
    --     local option_ignore_normal_block = true
    --     target_structure:apply_alter_to_blocks(
    --         target_start_pos, target_end_pos,                                            -- 范围
    --         alter_fn,                                                                    -- 修改函数
    --         option_ignore_air_block, option_ignore_nbt_block, option_ignore_normal_block -- 选项
    --     )
    -- end
    target_structure:close()
    target_structure = structures.open_or_create_structure(alter_option.operation_structure_dir)
    return target_structure
end

local function build_structure(structure, build_option, start_from)
    omega.cmds.send_wo_cmd("gamerule commandblocksenabled false")
    print("为了提高导入成功率,命令块已关闭")
    global_info.target_structure = structure
    return omega.builder.build(
        structure,                      -- 需要被导入的建筑
        structure:get_start_pos(),      --被导入的建筑的起始位置
        structure:get_end_pos(),        --被导入建筑的结束位置
        build_option.build_pos,         --导入到的位置(租赁服中)
        build_option.build_speed,       -- 导入速度
        build_option.delta_build,       -- 增量构建(false)
        build_option.force_block_state, -- 强制使用block state(false),注：即时这里设置false，如果struceture中use_block_state为true，也会使用block state
        build_option.ignore_nbt,        -- 是否忽略nbt方块(false)
        build_option.air_preplace,      --导入时清除目标位置的方块(false)
        build_option.clean_item_drop,   --导入时清理掉落物(false)，注: 清理范围为整个租赁服，不止是导入的建筑范围
        build_option.auto_reverse,      --导入时回退跃点(false)
        start_from                      --起始跃点
    )
end

local function list_all_files(files_dir)
    local all_files = omega.storage_path.list_dir(files_dir)
    local all_structure_files = {}
    for _, file in ipairs(all_files) do
        if not file.is_dir then
            local file_name = file.name
            -- ends with .bdx/.schem/.schematic/.mcworld
            if file_name:match("%.bdx$") or file_name:match("%.schem$") or file_name:match("%.schematic$") or file_name:match("%.mcworld$") or file_name:match("%.mcstructure$") then
                all_structure_files[#all_structure_files + 1] = file_name
            end
        end
    end
    if #all_structure_files > 0 then
        print(("在文件夹: %s 下, 有这些建筑文件"):format(files_dir))
        for i, file_name in ipairs(all_structure_files) do
            print(("%s: %s"):format(i, file_name))
        end
    else
        print(("在文件夹: %s 下, 没有找到建筑文件, 请尝试先将建筑文件放入此文件夹中")
            :format(files_dir))
    end
    return all_structure_files
end

local function get_converted_source_file(source_file_full_path, source_file)
    local source_file_path = source_file_full_path
    local source_file_name = source_file:match("(.+)%..+")
    local convert_dir = omega.storage_path.get_data_file_path("converted_structures", source_file_name)
    if omega.storage_path.exist(convert_dir) then
        print(("已存在转换后的文件: %s"):format(convert_dir))
        return convert_dir
    end
    local tmp_convert_dir = omega.storage_path.new_temp_dir()
    local source_structure = structures.convert_file_to_structure(tmp_convert_dir, source_file_path)
    source_structure:close()
    omega.storage_path.move(tmp_convert_dir, convert_dir)
    print(("%s 已被转换为 MC 基岩版存档并被保存于 %s"):format(source_file, convert_dir))
    return convert_dir
end

local function resume(on_proceeding_info)
    print(("resume: %s"):format(json.encode(on_proceeding_info)))
    local progress = on_proceeding_info.progress
    local structure_path = on_proceeding_info.structure_path
    global_info.target_structure_dir = structure_path
    global_info.build_option = on_proceeding_info.build_option
    local structure = structures.open_or_create_structure(structure_path)
    print("structure: " .. structure:get_file_name())
    local start_from = progress.current
    return build_structure(structure, global_info.build_option, start_from)
end

local on_proceeding_info = omega.storage.read(record_file)


if on_proceeding_info and on_proceeding_info.progress and on_proceeding_info.progress.total and on_proceeding_info.progress.total > 0 then
    progress_poller = resume(on_proceeding_info)
    mux_poller:poll(progress_poller)
end

local hint_count = 0
local function on_progress(progress)
    hint_count = hint_count + 1
    if hint_count % 10 == 0 then
        print("若需停止导入，请输入: 停止导入")
    end
    print(("progress: %s/%s"):format(progress.current, progress.total))
    if progress.total == progress.current then
        omega.cmds.send_wo_cmd("gamerule commandblocksenabled true")
        print("导入完成,已尝试启用命令块,请进行检查")
        global_info.target_structure:remove()
        omega.storage.save(record_file, nil)
    else
        omega.storage.save(record_file, {
            progress = {
                total = progress.total,
                current = progress.current
            },
            structure_path = global_info.target_structure_dir,
            build_option = global_info.build_option,
        })
    end
end

local backend_build_poller = omega.menu.add_backend_menu_entry({
    triggers = { "build", "load", "导入" },
    argument_hint = "",
    usage = "导入建筑文件",
})
mux_poller:poll(backend_build_poller)

local stop_build_poller = omega.menu.add_backend_menu_entry({
    triggers = { "停止导入", "stopbuild" },
    argument_hint = "",
    usage = "停止导入建筑文件",
})
mux_poller:poll(stop_build_poller)

local function get_new_pos_or_accept(current, hint)
    print(("%s: 默认: %s,%s,%s 输入回车接受, 否则以 100,100,-100 的形式修改坐标"):format(hint,
        current.x, current.y, current.z))
    local input = omega.system.block_input()
    if input == "\n" then
        print(("使用默认坐标: %s,%s,%s"):format(current.x, current.y, current.z))
        return current
    end
    local x, y, z = input:match("(%-?%d+),(%-?%d+),(%-?%d+)")
    if not x or not y or not z then
        print("输入的坐标不合法")
        return get_new_pos_or_accept(current, hint)
    end
    print(("使用坐标: %s,%s,%s"):format(x, y, z))
    return { x = tonumber(x), y = tonumber(y), z = tonumber(z) }
end


local function get_new_num_or_accept(current, hint)
    print(("%s: 默认: %s 输入回车接受, 否则请输入新的值"):format(hint, current))
    local input = omega.system.block_input()
    if input == "\n" then
        print(("使用默认: %s"):format(current))
        return current
    end
    local num = input:match("(%d+)")
    if not num then
        print("输入的数字不合法")
        return get_new_num_or_accept(current, hint)
    end
    print(("设定为: %s"):format(num))
    return tonumber(num)
end

local function get_pos_or_accept(hint)
    print(("%s: 请以类似 100,100,-100 的格式输入坐标"):format(hint))
    local input = omega.system.block_input()
    local x, y, z = input:match("(%-?%d+),(%-?%d+),(%-?%d+)")
    if not x or not y or not z then
        print("输入的坐标不合法")
        return get_pos_or_accept(hint)
    end
    print(("使用坐标: %s,%s,%s"):format(x, y, z))
    return { x = tonumber(x), y = tonumber(y), z = tonumber(z) }
end


local function get_yn(default_yn, hint)
    print(("%s: 输入 y/n 或回车以使用默认选项: %s"):format(hint, default_yn))
    local input = omega.system.block_input()
    if input == "\n" then
        print(("使用默认选项: %s"):format(default_yn))
        return default_yn
    end
    -- if input contains "y" or "Y"
    if input:match("[yY]") then
        print("使用选项: y")
        return true
    end
    -- if input contains "n" or "N"
    if input:match("[nN]") then
        print("使用选项: n")
        return false
    end
    print("输入的选项不合法")
    return get_yn(default_yn, hint)
end

local function on_build(terminal_cmds)
    local all_files = list_all_files(files_dir)
    if #all_files == 0 then return end
    print("较大的程序建议使用另一个专门的导入器导入")
    local file_index = get_new_num_or_accept(1, "请输入要导入的建筑文件序号")
    local source_file = all_files[file_index]
    if not source_file then
        print("输入的序号不合法")
        return on_build(terminal_cmds)
    end
    print(("你选择了: %s"):format(source_file))
    local full_source_file_path = omega.storage_path.join(files_dir, source_file)
    local convert_dir = get_converted_source_file(full_source_file_path, source_file)
    print(("转换后的基岩版MC存档位于: %s"):format(convert_dir))
    source_structure = structures.open_or_create_structure(convert_dir)
    -- print(source_structure:get_file_name())
    -- print(json.encode(source_structure:get_start_pos()))
    -- print(json.encode(source_structure:get_end_pos()))
    -- print(source_structure:get_structure_name())
    -- print(json.encode(source_structure:get_must_block_state()))
    local alter_option = {
        source_start = source_structure:get_start_pos(),
        source_end = source_structure:get_end_pos(),
        offset = { x = 0, y = 0, z = 0 },
        -- mask_command_block = false,
        operation_structure_dir = omega.storage_path.get_data_file_path("structure_under_construction"),
    }
    global_info.build_option = {
        build_pos = { x = 40000, y = 100, z = 10000 },
        build_speed = 2000,
        delta_build = false,
        force_block_state = false,
        ignore_nbt = false,
        air_preplace = false,
        clean_item_drop = true,
        auto_reverse = true,
    }
    alter_option.source_start = get_new_pos_or_accept(alter_option.source_start, "设定源建筑的起始坐标")
    alter_option.source_end = get_new_pos_or_accept(alter_option.source_end, "设定源建筑的结束坐标")
    -- alter_option.mask_command_block = get_yn(alter_option.mask_command_block, "是否无效化命令块")
    global_info.build_option.build_pos = get_pos_or_accept("设定导入的坐标")
    global_info.build_option.build_speed = get_new_num_or_accept(global_info.build_option.build_speed, "设定导入速度")
    global_info.build_option.delta_build = get_yn(global_info.build_option.delta_build, "是否增量导入")
    global_info.build_option.force_block_state = get_yn(global_info.build_option.force_block_state, "是否强制使用block state")
    global_info.build_option.ignore_nbt = get_yn(global_info.build_option.ignore_nbt, "是否忽略nbt方块")
    global_info.build_option.air_preplace = get_yn(global_info.build_option.air_preplace, "是否导入时清除目标位置的方块(重导时建议关闭)")
    global_info.build_option.clean_item_drop = get_yn(global_info.build_option.clean_item_drop, "是否导入时清理掉落物")
    global_info.build_option.auto_reverse = get_yn(global_info.build_option.auto_reverse, "是否导入时回退跃点")
    global_info.target_structure = alter_structure(source_structure, alter_option)
    progress_poller = build_structure(global_info.target_structure, global_info.build_option, 0)
    mux_poller:poll(progress_poller)
end

local function on_stop(terminal_cmds)
    os.remove(record_file)
    os.remove(omega.storage_path.get_data_file_path("structure_under_construction"))
    os.exit(3)
end

while mux_poller:block_has_next() do
    local event = mux_poller:block_get_next()
    if event.type == progress_poller then
        on_progress(event.data)
    elseif event.type == backend_build_poller then
        on_build(event.data)
    elseif event.type == stop_build_poller then
        on_stop(event.data)
    end
end
