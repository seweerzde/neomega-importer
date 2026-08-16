package building

import (
	"testing"

	"github.com/OmineDev/neomega-core/minecraft/nbt"
)

func TestParseMCStructure(t *testing.T) {
	root := map[string]any{
		"format_version": int32(1),
		"size":           []int32{2, 1, 1},
		"palette": map[string]any{
			"default": map[string]any{
				"block_palette": []any{
					map[string]any{"name": "minecraft:stone", "states": map[string]any{}},
					map[string]any{"name": "minecraft:air", "states": map[string]any{}},
				},
			},
		},
		"structure": map[string]any{
			"palette_index": []int32{0, 1},
			"entities":      []any{},
		},
	}
	data, err := nbt.MarshalEncoding(root, nbt.LittleEndian)
	if err != nil {
		t.Fatalf("构造 mcstructure 失败: %v", err)
	}
	b, err := ParseMCStructure(data)
	if err != nil {
		t.Fatalf("解析 mcstructure 失败: %v", err)
	}
	if len(b.Blocks) != 1 {
		t.Fatalf("期望 1 个非空气方块，实际 %d", len(b.Blocks))
	}
	// palette_index[0]=stone 在 (0,0,0)，palette_index[1]=air 跳过
	if b.Blocks[0].X != 0 || b.Blocks[0].Y != 0 || b.Blocks[0].Z != 0 {
		t.Fatalf("方块坐标错误: (%d,%d,%d)", b.Blocks[0].X, b.Blocks[0].Y, b.Blocks[0].Z)
	}
	if b.Blocks[0].Name != "stone" {
		t.Fatalf("方块名错误: %s", b.Blocks[0].Name)
	}
}

func TestParseMCStructureBlockIndices(t *testing.T) {
	// 使用 block_indices 后备方案（无 palette_index）
	root := map[string]any{
		"format_version": int32(1),
		"size":           []int32{1, 1, 2},
		"palette": map[string]any{
			"default": map[string]any{
				"block_palette": []any{
					map[string]any{"name": "minecraft:air", "states": map[string]any{}},
					map[string]any{"name": "minecraft:dirt", "states": map[string]any{}},
				},
			},
		},
		"structure": map[string]any{
			"block_indices": []any{[]int32{0, 1}, []int32{0, 0}},
		},
	}
	data, err := nbt.MarshalEncoding(root, nbt.LittleEndian)
	if err != nil {
		t.Fatalf("构造 mcstructure 失败: %v", err)
	}
	b, err := ParseMCStructure(data)
	if err != nil {
		t.Fatalf("解析 mcstructure 失败: %v", err)
	}
	if len(b.Blocks) != 1 {
		t.Fatalf("期望 1 个非空气方块，实际 %d", len(b.Blocks))
	}
	if b.Blocks[0].Name != "dirt" {
		t.Fatalf("方块名错误: %s", b.Blocks[0].Name)
	}
	if b.Blocks[0].Z != 1 {
		t.Fatalf("方块 Z 坐标错误: %d（应为 1）", b.Blocks[0].Z)
	}
}
