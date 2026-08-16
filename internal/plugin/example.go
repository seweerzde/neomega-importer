package plugin

import "fmt"

// ExamplePlugin 示例插件
type ExamplePlugin struct {
	enabled bool
}

// Name 返回插件名称
func (p *ExamplePlugin) Name() string {
	return "example"
}

// Version 返回插件版本
func (p *ExamplePlugin) Version() string {
	return "1.0.0"
}

// Description 返回插件描述
func (p *ExamplePlugin) Description() string {
	return "示例插件"
}

// Enable 启用插件
func (p *ExamplePlugin) Enable() error {
	p.enabled = true
	fmt.Println("[ExamplePlugin] 已启用")
	return nil
}

// Disable 禁用插件
func (p *ExamplePlugin) Disable() error {
	p.enabled = false
	fmt.Println("[ExamplePlugin] 已禁用")
	return nil
}

// IsEnabled 返回是否启用
func (p *ExamplePlugin) IsEnabled() bool {
	return p.enabled
}

// NewExamplePlugin 创建示例插件
func NewExamplePlugin() Plugin {
	return &ExamplePlugin{}
}
