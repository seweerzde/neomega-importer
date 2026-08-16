package building

import (
	"testing"

	"github.com/OmineDev/neomega-core/minecraft/nbt"
)

// buildSchematic 构造一个简单的 schematic NBT 数据
func buildSchematic(t *testing.T) []byte {
	root := map[string]any{
		"Width":  int16(2),
		"Height": int16(1),
		"Length": int16(2),
		// 4 个方块: stone(1), air(0), dirt(3), air(0)
		"Blocks": []uint8{1, 0, 3, 0},
		"Data":   []uint8{0, 0, 0, 0},
	}
	data, err := nbt.Marshal(root)
	if err != nil {
		t.Fatalf("构造 schematic 失败: %v", err)
	}
	return data
}

func TestParseSchematic(t *testing.T) {
	b, err := ParseSchematic(buildSchematic(t))
	if err != nil {
		t.Fatalf("解析 schematic 失败: %v", err)
	}
	if b.SizeX != 2 || b.SizeY != 1 || b.SizeZ != 2 {
		t.Fatalf("尺寸错误: %dx%dx%d", b.SizeX, b.SizeY, b.SizeZ)
	}
	if len(b.Blocks) != 2 {
		t.Fatalf("期望 2 个非空气方块，实际 %d", len(b.Blocks))
	}
	// 验证第一个方块是 stone 且坐标为 (0,0,0)
	first := b.Blocks[0]
	if first.X != 0 || first.Y != 0 || first.Z != 0 {
		t.Fatalf("第一个方块坐标错误: (%d,%d,%d)", first.X, first.Y, first.Z)
	}
	if first.Name != "stone" {
		t.Fatalf("第一个方块名字错误: %s", first.Name)
	}
	// 验证第二个方块是 dirt 且坐标为 (0,0,1)
	// schematic 索引规则: index = (y * Length + z) * Width + x，x 变化最快
	second := b.Blocks[1]
	if second.X != 0 || second.Y != 0 || second.Z != 1 {
		t.Fatalf("第二个方块坐标错误: (%d,%d,%d)", second.X, second.Y, second.Z)
	}
}

func TestSchematicRuntimeMapping(t *testing.T) {
	// 经典 ID 1 (stone) + data 0 应该能映射到 stone
	s, ok := SchematicIDToSetBlockString(1, 0)
	if !ok {
		t.Fatalf("stone 映射失败")
	}
	if len(s) == 0 {
		t.Fatalf("stone 映射为空字符串")
	}
	// 空气 (ID 0) 应该返回失败（或映射为空）
	_, ok = SchematicIDToSetBlockString(0, 0)
	if ok {
		t.Fatalf("空气方块不应成功映射")
	}
}

func TestJavaBlockConversion(t *testing.T) {
	s, ok := JavaNameAndStateToSetBlockString("minecraft:stone", nil)
	if !ok {
		t.Fatalf("java stone 转换失败")
	}
	if len(s) == 0 {
		t.Fatalf("java stone 转换结果为空")
	}
	// 带属性转换
	s2, ok := JavaNameAndStateToSetBlockString("minecraft:oak_log", map[string]any{"axis": "x"})
	if !ok {
		t.Fatalf("oak_log 转换失败")
	}
	if len(s2) == 0 {
		t.Fatalf("oak_log 转换结果为空")
	}
}
