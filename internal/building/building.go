package building

import (
	"fmt"

	"github.com/OmineDev/neomega-core/neomega/blocks"
)

// Block 表示建筑中的一个方块
type Block struct {
	X, Y, Z int
	// Name 是方块的短名（去掉 minecraft: 前缀），如 stone
	Name string
	// Properties 是方块状态属性
	Properties map[string]any
	// SetBlockString 是用于 setblock 命令的字符串，如 stone ["stone_type"=0]
	SetBlockString string
}

// Building 表示一个完整的建筑
type Building struct {
	// Name 是建筑名称（通常来自文件名）
	Name string
	// SizeX/SizeY/SizeZ 是建筑的包围盒尺寸
	SizeX, SizeY, SizeZ int
	// OriginX/OriginY/OriginZ 是建筑文件内的原点坐标（最小角）
	OriginX, OriginY, OriginZ int
	// Blocks 是建筑中所有非空气方块（坐标为相对原点坐标）
	Blocks []Block
	// Skipped 记录无法转换的方块数量
	Skipped int
}

// Size 返回尺寸
func (b *Building) Size() (x, y, z int) {
	return b.SizeX, b.SizeY, b.SizeZ
}

// BlockCount 返回需要放置的方块数量
func (b *Building) BlockCount() int {
	return len(b.Blocks)
}

// RuntimeIDToSetBlockString 将运行时 ID 转换为可用于 setblock 命令的字符串
func RuntimeIDToSetBlockString(rtid uint32) (string, bool) {
	block, found := blocks.RuntimeIDToBlock(rtid)
	if !found {
		return "", false
	}
	return block.BedrockString(), true
}

// JavaNameAndStateToSetBlockString 将 Java 风格的方块名与属性转换为 setblock 字符串
// name 形如 minecraft:oak_planks，props 为 Java 方块状态
func JavaNameAndStateToSetBlockString(name string, props map[string]any) (string, bool) {
	rtid, found := blocks.BlockNameAndStateToRuntimeID(name, props)
	if !found {
		return "", false
	}
	return RuntimeIDToSetBlockString(rtid)
}

// BedrockNameAndStateToSetBlockString 将基岩版风格的方块名与属性转换为 setblock 字符串
func BedrockNameAndStateToSetBlockString(name string, props map[string]any) (string, bool) {
	return JavaNameAndStateToSetBlockString(name, props)
}

// SchematicIDToSetBlockString 将经典 schematic 方块 ID 与数据值转换为 setblock 字符串
func SchematicIDToSetBlockString(blockID, data byte) (string, bool) {
	rtid := blocks.SchematicToRuntimeID(blockID, data)
	// 当映射为空气时尝试用低数据值兜底
	if rtid == blocks.AIR_RUNTIMEID {
		rtid = blocks.SchematicToRuntimeID(blockID, 0)
	}
	if rtid == blocks.AIR_RUNTIMEID {
		return "", false
	}
	return RuntimeIDToSetBlockString(rtid)
}

// NewBlock 构造一个方块对象
func NewBlock(x, y, z int, name string, setBlockString string, props map[string]any) Block {
	return Block{
		X:              x,
		Y:              y,
		Z:              z,
		Name:           name,
		Properties:     props,
		SetBlockString: setBlockString,
	}
}

// IsAir 判断一个方块名是否为空气
func IsAir(name string) bool {
	switch name {
	case "air", "minecraft:air", "structure_void", "minecraft:structure_void":
		return true
	}
	return false
}

// String 返回建筑的简要描述
func (b *Building) String() string {
	return fmt.Sprintf("%s (尺寸 %dx%dx%d, 方块 %d 个, 跳过 %d 个)",
		b.Name, b.SizeX, b.SizeY, b.SizeZ, len(b.Blocks), b.Skipped)
}
