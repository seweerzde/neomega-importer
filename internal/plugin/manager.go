package plugin

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sync"
)

// Plugin 插件接口
type Plugin interface {
	Name() string
	Version() string
	Description() string
	Enable() error
	Disable() error
	IsEnabled() bool
}

// Manager 插件管理器
type Manager struct {
	mu      sync.RWMutex
	plugins map[string]Plugin
	dir     string
	config  *Config
}

// Config 插件配置
type Config struct {
	Dir       string   `json:"dir"`
	AutoLoad  bool     `json:"auto_load"`
	Whitelist []string `json:"whitelist"`
	Blacklist []string `json:"blacklist"`
}

// DefaultConfig 返回默认配置
func DefaultConfig() *Config {
	return &Config{
		Dir:       "./plugins",
		AutoLoad:  true,
		Whitelist: []string{},
		Blacklist: []string{},
	}
}

// NewManager 创建插件管理器
func NewManager(config *Config) *Manager {
	if config == nil {
		config = DefaultConfig()
	}
	return &Manager{
		plugins: make(map[string]Plugin),
		dir:     config.Dir,
		config:  config,
	}
}

// Load 加载所有插件
func (m *Manager) Load() error {
	if !m.config.AutoLoad {
		return nil
	}

	// 确保插件目录存在
	if err := os.MkdirAll(m.dir, 0755); err != nil {
		return fmt.Errorf("创建插件目录失败: %w", err)
	}

	// 扫描插件
	entries, err := os.ReadDir(m.dir)
	if err != nil {
		return fmt.Errorf("读取插件目录失败: %w", err)
	}

	for _, entry := range entries {
		if entry.IsDir() {
			if err := m.loadPluginDirectory(filepath.Join(m.dir, entry.Name())); err != nil {
				fmt.Printf("加载插件 %s 失败: %v\n", entry.Name(), err)
			}
		}
	}

	return nil
}

// loadPluginDirectory 加载目录中的插件
func (m *Manager) loadPluginDirectory(dir string) error {
	// 查找插件配置文件
	configPath := filepath.Join(dir, "plugin.json")
	data, err := os.ReadFile(configPath)
	if err != nil {
		return err
	}

	var meta struct {
		Name        string `json:"name"`
		Version     string `json:"version"`
		Description string `json:"description"`
		Main        string `json:"main"`
		Enabled     bool   `json:"enabled"`
	}
	if err := json.Unmarshal(data, &meta); err != nil {
		return err
	}

	// 检查白名单/黑名单
	if len(m.config.Whitelist) > 0 {
		found := false
		for _, name := range m.config.Whitelist {
			if name == meta.Name {
				found = true
				break
			}
		}
		if !found {
			fmt.Printf("插件 %s 不在白名单中，跳过\n", meta.Name)
			return nil
		}
	}

	if len(m.config.Blacklist) > 0 {
		for _, name := range m.config.Blacklist {
			if name == meta.Name {
				fmt.Printf("插件 %s 在黑名单中，跳过\n", meta.Name)
				return nil
			}
		}
	}

	fmt.Printf("加载插件: %s v%s\n", meta.Name, meta.Version)
	return nil
}

// Register 注册插件
func (m *Manager) Register(p Plugin) {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.plugins[p.Name()] = p
}

// Unregister 注销插件
func (m *Manager) Unregister(name string) {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.plugins, name)
}

// Get 获取插件
func (m *Manager) Get(name string) (Plugin, bool) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	p, ok := m.plugins[name]
	return p, ok
}

// List 列出所有插件
func (m *Manager) List() []Plugin {
	m.mu.RLock()
	defer m.mu.RUnlock()
	result := make([]Plugin, 0, len(m.plugins))
	for _, p := range m.plugins {
		result = append(result, p)
	}
	return result
}

// Enable 启用插件
func (m *Manager) Enable(name string) error {
	m.mu.Lock()
	p, ok := m.plugins[name]
	m.mu.Unlock()
	if !ok {
		return fmt.Errorf("插件不存在: %s", name)
	}
	return p.Enable()
}

// Disable 禁用插件
func (m *Manager) Disable(name string) error {
	m.mu.Lock()
	p, ok := m.plugins[name]
	m.mu.Unlock()
	if !ok {
		return fmt.Errorf("插件不存在: %s", name)
	}
	return p.Disable()
}
