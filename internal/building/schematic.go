package building

import (
	"fmt"

	"github.com/OmineDev/neomega-core/minecraft/nbt"
)

// ParseSchematic 解析经典的 MCEdit/WorldEdit .schematic 格式（Java NBT 大端）
// 结构: Width(short) Height(short) Length(short) Blocks(byte[]) Data(byte[]) [AddBlocks(byte[])]
// 方块索引规则: index = (y * Length + z) * Width + x
func ParseSchematic(data []byte) (*Building, error) {
	var root map[string]any
	if err := nbt.Unmarshal(data, &root); err != nil {
		return nil, fmt.Errorf("解析 schematic NBT 失败: %v", err)
	}

	width, err := getInt16(root, "Width")
	if err != nil {
		return nil, fmt.Errorf("schematic 缺少有效 Width 字段: %v", err)
	}
	height, err := getInt16(root, "Height")
	if err != nil {
		return nil, fmt.Errorf("schematic 缺少有效 Height 字段: %v", err)
	}
	length, err := getInt16(root, "Length")
	if err != nil {
		return nil, fmt.Errorf("schematic 缺少有效 Length 字段: %v", err)
	}

	blocksData, err := getByteArray(root, "Blocks")
	if err != nil {
		return nil, fmt.Errorf("schematic 缺少 Blocks 数据: %v", err)
	}
	dataArr, err := getByteArray(root, "Data")
	if err != nil {
		return nil, fmt.Errorf("schematic 缺少 Data 数据: %v", err)
	}
	addBlocks, _ := getByteArray(root, "AddBlocks")

	w, h, l := int(width), int(height), int(length)
	expected := w * h * l
	if len(blocksData) < expected || len(dataArr) < expected {
		return nil, fmt.Errorf("schematic 数据长度不匹配: 期望 %d 个方块, 实际 Blocks=%d Data=%d",
			expected, len(blocksData), len(dataArr))
	}

	b := &Building{
		Name:    "schematic",
		SizeX:   w,
		SizeY:   h,
		SizeZ:   l,
		OriginX: 0,
		OriginY: 0,
		OriginZ: 0,
	}

	for y := 0; y < h; y++ {
		for z := 0; z < l; z++ {
			for x := 0; x < w; x++ {
				index := (y*l+z)*w + x
				blockID := int(blocksData[index])
				// AddBlocks 每 2 个字节打包 2 个方块的高 4 位
				if addBlocks != nil && index < len(addBlocks) {
					nibble := int(addBlocks[index/2])
					if index%2 == 0 {
						blockID |= (nibble & 0x0F) << 8
					} else {
						blockID |= (nibble >> 4) << 8
					}
				}
				// neomega 的映射表只支持 0-255 的方块 ID
				if blockID > 255 {
					continue
				}
				rtid := schematicRuntimeID(byte(blockID), dataArr[index])
				if rtid == airRuntimeID() {
					continue
				}
				setBlockString, ok := RuntimeIDToSetBlockString(rtid)
				if !ok {
					b.Skipped++
					continue
				}
				block := NewBlock(x, y, z, shortNameFromSetBlockString(setBlockString), setBlockString, nil)
				b.Blocks = append(b.Blocks, block)
			}
		}
	}
	return b, nil
}

// shortNameFromSetBlockString 从 "name [state]" 字符串中提取方块短名
func shortNameFromSetBlockString(s string) string {
	for i := 0; i < len(s); i++ {
		if s[i] == ' ' || s[i] == '[' {
			return s[:i]
		}
	}
	return s
}
