package building

import (
	"fmt"

	"github.com/OmineDev/neomega-core/minecraft/nbt"
)

// ParseStructureNBT 解析 Java 版结构文件（.nbt, Java NBT 大端）
// 结构:
//
//	size: [x, y, z]
//	palette: [{ Name, Properties }]
//	blocks: [{ pos: [x, y, z], state: int }]
func ParseStructureNBT(data []byte) (*Building, error) {
	var root map[string]any
	if err := nbt.Unmarshal(data, &root); err != nil {
		return nil, fmt.Errorf("解析结构 NBT 失败: %v", err)
	}

	sizeArr, err := getIntArray(root, "size")
	if err != nil {
		return nil, fmt.Errorf("结构文件缺少 size 字段: %v", err)
	}
	if len(sizeArr) < 3 {
		return nil, fmt.Errorf("结构文件 size 字段不完整")
	}

	paletteList, err := getList(root, "palette")
	if err != nil {
		return nil, fmt.Errorf("结构文件缺少 palette 字段: %v", err)
	}
	palette := make([]map[string]any, 0, len(paletteList))
	for _, p := range paletteList {
		if pm, ok := p.(map[string]any); ok {
			palette = append(palette, pm)
		}
	}
	if len(palette) == 0 {
		return nil, fmt.Errorf("结构文件的 palette 为空")
	}

	blocksList, err := getList(root, "blocks")
	if err != nil {
		return nil, fmt.Errorf("结构文件缺少 blocks 字段: %v", err)
	}

	b := &Building{
		Name:    "structure",
		SizeX:   int(sizeArr[0]),
		SizeY:   int(sizeArr[1]),
		SizeZ:   int(sizeArr[2]),
		OriginX: 0,
		OriginY: 0,
		OriginZ: 0,
	}

	for _, e := range blocksList {
		bm, ok := e.(map[string]any)
		if !ok {
			continue
		}
		posArr, err := getIntArray(bm, "pos")
		if err != nil || len(posArr) < 3 {
			continue
		}
		stateIdx, err := getInt32(bm, "state")
		if err != nil {
			continue
		}
		if int(stateIdx) < 0 || int(stateIdx) >= len(palette) {
			continue
		}
		paletteEntry := palette[stateIdx]
		name, _ := getString(paletteEntry, "Name")
		if IsAir(name) {
			continue
		}
		props := map[string]any{}
		if pm, err := getCompound(paletteEntry, "Properties"); err == nil {
			props = pm
		}
		setBlockString, ok := JavaNameAndStateToSetBlockString(name, props)
		if !ok {
			b.Skipped++
			continue
		}
		block := NewBlock(
			int(posArr[0]), int(posArr[1]), int(posArr[2]),
			shortNameFromSetBlockString(setBlockString), setBlockString, props)
		b.Blocks = append(b.Blocks, block)
	}
	return b, nil
}
