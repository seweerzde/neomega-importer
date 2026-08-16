package building

import (
	"math"
	"testing"

	"github.com/OmineDev/neomega-core/minecraft/nbt"
)

func TestLitematicBits(t *testing.T) {
	cases := []struct {
		paletteSize int
		want        int
	}{
		{1, 2},
		{2, 2},
		{3, 2},
		{4, 2},
		{8, 3},
		{100, 7},
		{256, 8},
		{300, 15},
		{4096, 15},
	}
	for _, c := range cases {
		got := litematicBits(c.paletteSize)
		if got != c.want {
			t.Fatalf("litematicBits(%d) = %d, want %d", c.paletteSize, got, c.want)
		}
	}
}

func TestUnpackBitIndex(t *testing.T) {
	// bits=2，4 个值: [0,1,0,0] 打包为 long 值 0b00000100 = 4
	states := []int64{4}
	values := []int{0, 1, 0, 0}
	for i, want := range values {
		got := unpackBitIndex(states, 2, i)
		if got != want {
			t.Fatalf("unpackBitIndex 第 %d 个值 = %d, want %d", i, got, want)
		}
	}
}

func TestUnpackBitIndexCrossBoundary(t *testing.T) {
	// 构造跨 64 位边界的数据
	// bits=2, 第 31 个值占 long[0] 的 bit 62-63，第 32 个值占 long[1] 的 bit 0-1
	states := []int64{1 << 62, 2}
	if got := unpackBitIndex(states, 2, 31); got != 1 {
		t.Fatalf("第 31 个值 = %d, want 1", got)
	}
	if got := unpackBitIndex(states, 2, 32); got != 2 {
		t.Fatalf("第 32 个值 = %d, want 2", got)
	}
	if got := unpackBitIndex(states, 2, 0); got != 0 {
		t.Fatalf("第 0 个值 = %d, want 0", got)
	}
}

func TestParseLitematic(t *testing.T) {
	root := map[string]any{
		"Version": int32(6),
		"Metadata": map[string]any{
			"Name":          "test",
			"EnclosingSize": []int32{2, 1, 2},
		},
		"Regions": map[string]any{
			"main": map[string]any{
				"Position": []int32{0, 0, 0},
				"Size":     []int32{2, 1, 2},
				"BlockStatePalette": []any{
					map[string]any{"Name": "minecraft:stone"},
					map[string]any{"Name": "minecraft:dirt"},
					map[string]any{"Name": "minecraft:air"},
				},
				// bits=2, values [0,1,2,2] (air=palette index 2)
				// packed = 0 | 1<<2 | 2<<4 | 2<<6 = 0b10100100 = 164
				"BlockStates":     []int64{164},
				"BlockEntityList": []any{},
				"Entities":        []any{},
			},
		},
	}
	data, err := nbt.Marshal(root)
	if err != nil {
		t.Fatalf("构造 litematic 失败: %v", err)
	}
	b, err := ParseLitematic(data)
	if err != nil {
		t.Fatalf("解析 litematic 失败: %v", err)
	}
	if len(b.Blocks) != 2 {
		t.Fatalf("期望 2 个非空气方块，实际 %d", len(b.Blocks))
	}
	// 索引顺序 x 最快: index0=(0,0,0) stone, index1=(1,0,0) dirt
	if b.Blocks[0].X != 0 || b.Blocks[0].Name != "stone" {
		t.Fatalf("第 1 个方块错误: %+v", b.Blocks[0])
	}
	if b.Blocks[1].X != 1 || b.Blocks[1].Name != "dirt" {
		t.Fatalf("第 2 个方块错误: %+v", b.Blocks[1])
	}
}

func TestLitematicBitsBoundary(t *testing.T) {
	// 验证 bits 计算不会因 paletteSize=0 崩溃
	got := litematicBits(0)
	if got < 2 {
		t.Fatalf("litematicBits(0) = %d, 应至少为 2", got)
	}
	// 验证 15 位掩码可表示
	mask := (int64(1) << 15) - 1
	if mask <= 0 {
		t.Fatalf("15 位掩码计算错误: %d", mask)
	}
	_ = math.Ceil
}
