package building

import (
	"fmt"

	"github.com/OmineDev/neomega-core/neomega/blocks"
)

// airRuntimeID 返回空气方块的运行时 ID
func airRuntimeID() uint32 {
	return blocks.AIR_RUNTIMEID
}

// schematicRuntimeID 将 schematic 方块 ID 与数据值转换为运行时 ID
func schematicRuntimeID(blockID, data byte) uint32 {
	rtid := blocks.SchematicToRuntimeID(blockID, data)
	if rtid == airRuntimeID() {
		rtid = blocks.SchematicToRuntimeID(blockID, 0)
	}
	return rtid
}

// getInt16 从 NBT map 中读取 int16 字段
func getInt16(m map[string]any, key string) (int16, error) {
	v, ok := m[key]
	if !ok {
		return 0, fmt.Errorf("字段 %s 不存在", key)
	}
	switch val := v.(type) {
	case int16:
		return val, nil
	case uint8:
		return int16(val), nil
	case int32:
		return int16(val), nil
	case int64:
		return int16(val), nil
	case int:
		return int16(val), nil
	default:
		return 0, fmt.Errorf("字段 %s 类型 %T 不是整数", key, v)
	}
}

// getInt32 从 NBT map 中读取 int32 字段
func getInt32(m map[string]any, key string) (int32, error) {
	v, ok := m[key]
	if !ok {
		return 0, fmt.Errorf("字段 %s 不存在", key)
	}
	switch val := v.(type) {
	case int32:
		return val, nil
	case uint8:
		return int32(val), nil
	case int16:
		return int32(val), nil
	case int64:
		return int32(val), nil
	case int:
		return int32(val), nil
	default:
		return 0, fmt.Errorf("字段 %s 类型 %T 不是整数", key, v)
	}
}

// getByteArray 从 NBT map 中读取 byte 数组
func getByteArray(m map[string]any, key string) ([]byte, error) {
	v, ok := m[key]
	if !ok {
		return nil, fmt.Errorf("字段 %s 不存在", key)
	}
	switch val := v.(type) {
	case []uint8:
		return val, nil
	default:
		return nil, fmt.Errorf("字段 %s 类型 %T 不是字节数组", key, v)
	}
}

// getIntArray 从 NBT map 中读取 int 数组
func getIntArray(m map[string]any, key string) ([]int32, error) {
	v, ok := m[key]
	if !ok {
		return nil, fmt.Errorf("字段 %s 不存在", key)
	}
	switch val := v.(type) {
	case []int32:
		return val, nil
	default:
		return nil, fmt.Errorf("字段 %s 类型 %T 不是整数数组", key, v)
	}
}

// getLongArray 从 NBT map 中读取 long 数组
func getLongArray(m map[string]any, key string) ([]int64, error) {
	v, ok := m[key]
	if !ok {
		return nil, fmt.Errorf("字段 %s 不存在", key)
	}
	switch val := v.(type) {
	case []int64:
		return val, nil
	default:
		return nil, fmt.Errorf("字段 %s 类型 %T 不是长整数数组", key, v)
	}
}

// getString 从 NBT map 中读取字符串字段
func getString(m map[string]any, key string) (string, error) {
	v, ok := m[key]
	if !ok {
		return "", fmt.Errorf("字段 %s 不存在", key)
	}
	s, ok := v.(string)
	if !ok {
		return "", fmt.Errorf("字段 %s 类型 %T 不是字符串", key, v)
	}
	return s, nil
}

// getCompound 从 NBT map 中读取复合字段
func getCompound(m map[string]any, key string) (map[string]any, error) {
	v, ok := m[key]
	if !ok {
		return nil, fmt.Errorf("字段 %s 不存在", key)
	}
	c, ok := v.(map[string]any)
	if !ok {
		return nil, fmt.Errorf("字段 %s 类型 %T 不是复合结构", key, v)
	}
	return c, nil
}
