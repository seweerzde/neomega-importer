package building

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

// ParseFile 根据文件扩展名自动选择解析器解析建筑文件
// 支持 .schematic / .litematic / .mcstructure / .nbt
func ParseFile(path string) (*Building, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("读取建筑文件失败: %v", err)
	}
	ext := strings.ToLower(filepath.Ext(path))
	switch ext {
	case ".schematic":
		return ParseSchematic(data)
	case ".litematic":
		return ParseLitematic(data)
	case ".mcstructure":
		return ParseMCStructure(data)
	case ".nbt", ".nbtfile":
		return ParseStructureNBT(data)
	default:
		return nil, fmt.Errorf("不支持的文件格式: %s（仅支持 .schematic / .litematic / .mcstructure / .nbt）", ext)
	}
}

// ParseFileByName 解析并记录文件名
func ParseFileByName(path string) (*Building, error) {
	b, err := ParseFile(path)
	if err != nil {
		return nil, err
	}
	if b.Name == "" {
		b.Name = strings.TrimSuffix(filepath.Base(path), filepath.Ext(path))
	}
	return b, nil
}
