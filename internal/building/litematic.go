package building

import (
	"fmt"
	"math"

	"github.com/OmineDev/neomega-core/minecraft/nbt"
)

// litematicRegion 表示 litematic 中的一个区域
type litematicRegion struct {
	Name         string
	PositionX    int32
	PositionY    int32
	PositionZ    int32
	SizeX        int32
	SizeY        int32
	SizeZ        int32
	BlockPalette []map[string]any
	BlockStates  []int64
}

// ParseLitematic 解析 Litematica mod 导出的 .litematic 格式（Java NBT 大端）
// 结构: Version / Metadata / Regions{ name: { Position, Size, BlockStatePalette, BlockStates(long[] 位压缩) } }
func ParseLitematic(data []byte) (*Building, error) {
	var root map[string]any
	if err := nbt.Unmarshal(data, &root); err != nil {
		return nil, fmt.Errorf("解析 litematic NBT 失败: %v", err)
	}

	regions, err := getCompound(root, "Regions")
	if err != nil {
		return nil, fmt.Errorf("litematic 缺少 Regions 字段: %v", err)
	}
	if len(regions) == 0 {
		return nil, fmt.Errorf("litematic 中没有区域数据")
	}

	b := &Building{Name: "litematic"}
	for regionName, v := range regions {
		regionMap, ok := v.(map[string]any)
		if !ok {
			continue
		}
		region := parseLitematicRegion(regionName, regionMap)
		if region == nil {
			continue
		}
		b.appendRegion(region)
	}

	if len(b.Blocks) == 0 {
		return nil, fmt.Errorf("litematic 中未解析到任何方块")
	}
	return b, nil
}

func parseLitematicRegion(name string, m map[string]any) *litematicRegion {
	region := &litematicRegion{Name: name}
	var err error

	posArr, err := getIntArray(m, "Position")
	if err != nil {
		return nil
	}
	if len(posArr) >= 3 {
		region.PositionX, region.PositionY, region.PositionZ = posArr[0], posArr[1], posArr[2]
	}

	sizeArr, err := getIntArray(m, "Size")
	if err != nil {
		return nil
	}
	if len(sizeArr) >= 3 {
		region.SizeX, region.SizeY, region.SizeZ = sizeArr[0], sizeArr[1], sizeArr[2]
	}

	paletteList, err := getList(m, "BlockStatePalette")
	if err != nil {
		return nil
	}
	for _, p := range paletteList {
		if pm, ok := p.(map[string]any); ok {
			region.BlockPalette = append(region.BlockPalette, pm)
		}
	}

	states, err := getLongArray(m, "BlockStates")
	if err != nil {
		return nil
	}
	region.BlockStates = states
	return region
}

// getList 从 NBT map 中读取列表
func getList(m map[string]any, key string) ([]any, error) {
	v, ok := m[key]
	if !ok {
		return nil, fmt.Errorf("字段 %s 不存在", key)
	}
	l, ok := v.([]any)
	if !ok {
		return nil, fmt.Errorf("字段 %s 类型 %T 不是列表", key, v)
	}
	return l, nil
}

// appendRegion 将 litematic 区域追加到建筑中
func (b *Building) appendRegion(r *litematicRegion) {
	sizeX, sizeY, sizeZ := int(r.SizeX), int(r.SizeY), int(r.SizeZ)
	if sizeX <= 0 || sizeY <= 0 || sizeZ <= 0 {
		return
	}
	paletteSize := len(r.BlockPalette)
	if paletteSize == 0 {
		return
	}
	bits := litematicBits(paletteSize)

	for y := 0; y < sizeY; y++ {
		for z := 0; z < sizeZ; z++ {
			for x := 0; x < sizeX; x++ {
				idx := (y*sizeZ+z)*sizeX + x
				stateIndex := unpackBitIndex(r.BlockStates, bits, idx)
				if stateIndex < 0 || stateIndex >= paletteSize {
					continue
				}
				palette := r.BlockPalette[stateIndex]
				name, _ := getString(palette, "Name")
				if IsAir(name) {
					continue
				}
				props := map[string]any{}
				if pm, err := getCompound(palette, "Properties"); err == nil {
					props = pm
				}
				setBlockString, ok := JavaNameAndStateToSetBlockString(name, props)
				if !ok {
					b.Skipped++
					continue
				}
				block := NewBlock(
					x+int(r.PositionX), y+int(r.PositionY), z+int(r.PositionZ),
					shortNameFromSetBlockString(setBlockString), setBlockString, props)
				b.Blocks = append(b.Blocks, block)
			}
		}
	}
}

// litematicBits 根据调色板大小计算每个方块所需的位数（Litematica 约定）
func litematicBits(paletteSize int) int {
	bits := int(math.Ceil(math.Log2(float64(paletteSize))))
	if bits < 2 {
		bits = 2
	}
	// Litematica: 当位数超过 8 时固定使用 15 位
	if bits > 8 {
		bits = 15
	}
	return bits
}

// unpackBitIndex 从位压缩的 BlockStates 数组中解包第 index 个值
func unpackBitIndex(states []int64, bits, index int) int {
	if bits == 0 || len(states) == 0 {
		return -1
	}
	startBit := index * bits
	startLong := startBit / 64
	startOffset := startBit % 64
	if startLong >= len(states) {
		return -1
	}
	mask := (int64(1) << bits) - 1
	if startOffset+bits <= 64 {
		return int((states[startLong] >> startOffset) & mask)
	}
	// 跨 64 位边界
	low := states[startLong] >> startOffset
	var high int64
	if startLong+1 < len(states) {
		high = states[startLong+1] << (64 - startOffset)
	}
	return int((low | high) & mask)
}

// isLitematic 检查 NBT 根结构是否属于 litematic
func isLitematic(root map[string]any) bool {
	if _, hasVersion := root["Version"]; !hasVersion {
		return false
	}
	if _, hasMetadata := root["Metadata"]; !hasMetadata {
		return false
	}
	_, hasRegions := root["Regions"]
	return hasRegions
}
