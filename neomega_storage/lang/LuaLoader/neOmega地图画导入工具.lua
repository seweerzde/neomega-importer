-- ORIG_VERSION_HASH: e2a1f13a7a2f3dae03c7109feb0a498b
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
global_info = {
    build_option = nil,
}
local progress_poller = nil
local record_file = omega.storage_path.get_data_file_path("地图画导入进度.json")
local mux_poller = omega.listen.make_mux_poller()
local on_proceeding_info = omega.storage.read(record_file)

local function list_all_files(files_dir)
    local all_files = omega.storage_path.list_dir(files_dir)
    local all_image_files = {}
    for _, file in ipairs(all_files) do
        if not file.is_dir then
            local file_name = file.name
            -- ends with .jpg/.jpeg/.png
            if file_name:match("%.jpg$") or file_name:match("%.jpeg$") or file_name:match("%.png$") or file_name:match("%.JPG$") or file_name:match("%.JPEG$") or file_name:match("%.PNG$") then
                all_image_files[#all_image_files + 1] = file_name
            end
        end
    end
    if #all_image_files > 0 then
        print(("在文件夹: %s 下, 有这些图片文件"):format(files_dir))
        for i, file_name in ipairs(all_image_files) do
            print(("%s: %s"):format(i, file_name))
        end
    else
        print(("在文件夹: %s 下, 没有找到图片文件, 请尝试先将图片文件放入此文件夹中")
            :format(files_dir))
    end
    return all_image_files
end

local function do_mapart(build_option, start_from)
    local canvas = omega.structures.new_canvas()
    omega.canvas_artists.map_art(canvas, build_option.imega_file, build_option.apply_dither, build_option.xsize,
        build_option.zsize)
    omega.cmds.send_wo_cmd("gamerule commandblocksenabled false")
    print("为了提高导入成功率,命令块已关闭")
    return omega.builder.build(
        canvas,                         -- 需要被导入的建筑
        canvas:get_start_pos(),         --被导入的建筑的起始位置
        canvas:get_end_pos(),           --被导入建筑的结束位置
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

local function resume(on_proceeding_info)
    print(("resume: %s"):format(json.encode(on_proceeding_info)))
    local progress = on_proceeding_info.progress
    global_info.build_option = on_proceeding_info.build_option
    local start_from = progress.current
    return do_mapart(global_info.build_option, start_from)
end


if on_proceeding_info and on_proceeding_info.progress and on_proceeding_info.progress.total and on_proceeding_info.progress.total > 0 then
    progress_poller = resume(on_proceeding_info)
    mux_poller:poll(progress_poller)
end

local function on_progress(progress)
    print(("progress: %s/%s"):format(progress.current, progress.total))
    if progress.total == progress.current then
        omega.cmds.send_wo_cmd("gamerule commandblocksenabled true")
        print("导入完成,已尝试启用命令块,请进行检查")
        omega.storage.save(record_file, nil)
    else
        omega.storage.save(record_file, {
            progress = {
                total = progress.total,
                current = progress.current
            },
            build_option = global_info.build_option,
        })
    end
end

local backend_cmd_poller = omega.menu.add_backend_menu_entry({
    triggers = { "mapart", "map_art", "地图画" },
    argument_hint = "",
    usage = "导入地图画文件",
})
mux_poller:poll(backend_cmd_poller)


local function get_new_pos(hint)
    print(("%s: 以 100,100,-100 的形式输入坐标"):format(hint))
    local input = omega.system.block_input()
    local x, y, z = input:match("(%-?%d+),(%-?%d+),(%-?%d+)")
    if not x or not y or not z then
        print("输入的坐标不合法")
        return get_new_pos(hint)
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
        return get_new_pos(hint)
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
    local all_files = list_all_files(omega.storage_path.get_data_file_path())
    if #all_files == 0 then return end
    local file_index = get_new_num_or_accept(1, "请输入要导入的图片序号")
    local source_file = all_files[file_index]
    if not source_file then
        print("输入的序号不合法")
        return on_build(terminal_cmds)
    end
    local source_file = omega.storage_path.join(omega.storage_path.get_data_file_path(), source_file)
    print(("你选择了: %s"):format(source_file))
    global_info.build_option = {
        imega_file = "",
        build_pos = { x = 40000, y = 100, z = 10000 },
        apply_dither = true,
        xsize = 3,
        zsize = 3,
        build_speed = 2000,
        delta_build = false,
        force_block_state = false,
        ignore_nbt = false,
        air_preplace = false,
        clean_item_drop = true,
        auto_reverse = true,
    }
    global_info.build_option.imega_file = source_file
    local pos = get_pos_or_accept("设定导入的坐标")
    local suggest_pos = {
        x = (math.ceil(pos.x / 128) * 128) - 64,
        y = pos.y,
        z = (math.ceil(pos.z / 128) * 128) - 64,
    }
    if suggest_pos.x ~= pos.x or suggest_pos.z ~= pos.z then
        if get_yn(true, ("是否将坐标修正为 %s,%s,%s 以便对齐地图边缘?"):format(suggest_pos.x, suggest_pos.y, suggest_pos.z)) then
            pos = suggest_pos
        end
    end
    global_info.build_option.build_pos = pos
    print(("导入坐标为: %s,%s,%s"):format(pos.x, pos.y, pos.z))
    global_info.build_option.apply_dither = get_yn(global_info.build_option.apply_dither, "是否使用色彩量化算法(较大面积时效果好，较小面积时效果差)")
    global_info.build_option.xsize = get_new_num_or_accept(global_info.build_option.xsize, "横向地图数")
    global_info.build_option.zsize = get_new_num_or_accept(global_info.build_option.zsize, "纵向地图数")
    global_info.build_option.build_speed = get_new_num_or_accept(global_info.build_option.build_speed, "设定导入速度")
    global_info.build_option.delta_build = get_yn(global_info.build_option.delta_build, "是否增量导入")
    global_info.build_option.force_block_state = get_yn(global_info.build_option.force_block_state, "是否强制使用block state")
    global_info.build_option.clean_item_drop = get_yn(global_info.build_option.clean_item_drop, "是否导入时清理掉落物")
    global_info.build_option.auto_reverse = get_yn(global_info.build_option.auto_reverse, "是否导入时回退跃点")
    progress_poller = do_mapart(global_info.build_option, 0)
    mux_poller:poll(progress_poller)
end

while mux_poller:block_has_next() do
    local event = mux_poller:block_get_next()
    if event.type == progress_poller then
        on_progress(event.data)
    elseif event.type == backend_cmd_poller then
        on_build(event.data)
    end
end
