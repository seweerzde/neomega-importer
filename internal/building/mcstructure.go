package building

import (
	"fmt"

	"github.com/OmineDev/neomega-core/minecraft/nbt"
)

// ParseMCStructure 解析基岩版结构方块导出的 .mcstructure 格式（LittleEndian NBT）
// 结构:
//
//	size: [x, y, z]
//	palette.default.block_palette: [{ name, states }]
//	structure.palette_index: int[]  (每个方块一个调色板下标)
//	structure.block_indices: [低字节数组, 高字节数组] (palette_index 缺失时的后备)
//
// 方块顺序: index = (y * sizeZ + z) * sizeX + x
func ParseMCStructure(data []byte) (*Building, error) {
	var root map[string]any
	if err := nbt.UnmarshalEncoding(data, &root, nbt.LittleEndian); err != nil {
		return nil, fmt.Errorf("解析 mcstructure NBT 失败: %v", err)
	}

	sizeArr, err := getIntArray(root, "size")
	if err != nil {
		return nil, fmt.Errorf("mcstructure 缺少 size 字段: %v", err)
	}
	if len(sizeArr) < 3 {
		return nil, fmt.Errorf("mcstructure size 字段不完整")
	}
	sizeX, sizeY, sizeZ := int(sizeArr[0]), int(sizeArr[1]), int(sizeArr[2])
	total := sizeX * sizeY * sizeZ

	palette, err := getCompound(root, "palette")
	if err != nil {
		return nil, fmt.Errorf("mcstructure 缺少 palette 字段: %v", err)
	}
	blockPalette := loadBlockPalette(palette)
	if len(blockPalette) == 0 {
		return nil, fmt.Errorf("mcstructure 的 block_palette 为空")
	}

	structure, err := getCompound(root, "structure")
	if err != nil {
		return nil, fmt.Errorf("mcstructure 缺少 structure 字段: %v", err)
	}

	// 优先使用 palette_index，其次使用 block_indices 列表的第一个子数组（低字节索引）
	indices := loadStructureIndices(structure, total)
	if len(indices) < total {
		return nil, fmt.Errorf("mcstructure 缺少足够的方块索引数据 (需要 %d, 实际 %d)", total, len(indices))
	}

	b := &Building{
		Name:    "mcstructure",
		SizeX:   sizeX,
		SizeY:   sizeY,
		SizeZ:   sizeZ,
		OriginX: 0,
		OriginY: 0,
		OriginZ: 0,
	}

	for y := 0; y < sizeY; y++ {
		for z := 0; z < sizeZ; z++ {
			for x := 0; x < sizeX; x++ {
				idx := (y*sizeZ+z)*sizeX + x
				stateIndex := int(indices[idx])
				if stateIndex < 0 || stateIndex >= len(blockPalette) {
					continue
				}
				entry := blockPalette[stateIndex]
				name, _ := entry["name"].(string)
				if IsAir(name) {
					continue
				}
				props := map[string]any{}
				if pm, ok := entry["states"].(map[string]any); ok {
					props = pm
				}
				setBlockString, ok := BedrockNameAndStateToSetBlockString(name, props)
				if !ok {
					b.Skipped++
					continue
				}
				block := NewBlock(x, y, z, shortNameFromSetBlockString(setBlockString), setBlockString, props)
				b.Blocks = append(b.Blocks, block)
			}
		}
	}
	return b, nil
}

// loadStructureIndices 从 structure 中加载方块调色板索引
func loadStructureIndices(structure map[string]any, total int) []int32 {
	if idx, err := getIntArray(structure, "palette_index"); err == nil {
		return idx
	}
	if list, err := getList(structure, "block_indices"); err == nil && len(list) > 0 {
		// block_indices 的每个元素是 IntArray（解码为 []int32）
		switch arr := list[0].(type) {
		case []int32:
			return arr
		case []any:
			indices := make([]int32, 0, len(arr))
			for _, e := range arr {
				indices = append(indices, toInt32(e))
			}
			return indices
		}
	}
	return nil
}

// loadBlockPalette 从 palette 复合结构中提取 block_palette 列表
func loadBlockPalette(palette map[string]any) []map[string]any {
	// 尝试常见的子结构名: default / d / 任意第一个子项
	for _, key := range []string{"default", "d"} {
		if sub, err := getCompound(palette, key); err == nil {
			if list, err := getList(sub, "block_palette"); err == nil {
				result := make([]map[string]any, 0, len(list))
				for _, e := range list {
					if em, ok := e.(map[string]any); ok {
						result = append(result, em)
					}
				}
				return result
			}
		}
	}
	// 兜底：遍历第一个子项
	for _, v := range palette {
		if sub, ok := v.(map[string]any); ok {
			if list, err := getList(sub, "block_palette"); err == nil {
				result := make([]map[string]any, 0, len(list))
				for _, e := range list {
					if em, ok := e.(map[string]any); ok {
						result = append(result, em)
					}
				}
				return result
			}
		}
	}
	return nil
}

// toInt32 将任意 NBT 数值转换为 int32
func toInt32(v any) int32 {
	switch val := v.(type) {
	case int32:
		return val
	case int16:
		return int32(val)
	case uint8:
		return int32(val)
	case int64:
		return int32(val)
	case int:
		return int32(val)
	default:
		return -1
	}
}
