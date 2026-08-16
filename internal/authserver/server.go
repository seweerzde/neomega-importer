package authserver

import (
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"sync"
	"time"
)

// Config 验证服务器配置
type Config struct {
	ListenAddr      string   `json:"listen_addr"`
	AllowedAccounts []string `json:"allowed_accounts"`
	Token           string   `json:"token"`
}

// Server 验证服务器
type Server struct {
	config   *Config
	accounts map[string]*Account
	mu       sync.RWMutex
}

// Account 账号信息
type Account struct {
	Username  string    `json:"username"`
	Enabled   bool      `json:"enabled"`
	AddedAt   time.Time `json:"added_at"`
	LastLogin time.Time `json:"last_login"`
}

// PlayerState 玩家状态
type PlayerState struct {
	Username     string    `json:"username"`
	ServerCode   string    `json:"server_code"`
	Connected    bool      `json:"connected"`
	Position     [3]int    `json:"position"`
	GameMode     string    `json:"game_mode"`
	LastUpdate   time.Time `json:"last_update"`
}

// LoadConfig 加载配置
func LoadConfig(path string) (*Config, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	var config Config
	if err := json.Unmarshal(data, &config); err != nil {
		return nil, err
	}
	return &config, nil
}

// New 创建验证服务器
func New(config *Config) (*Server, error) {
	if config.ListenAddr == "" {
		config.ListenAddr = ":8080"
	}
	if config.Token == "" {
		config.Token = generateToken()
	}

	srv := &Server{
		config:   config,
		accounts: make(map[string]*Account),
	}

	// 初始化允许的账号
	for _, name := range config.AllowedAccounts {
		srv.accounts[name] = &Account{
			Username: name,
			Enabled:  true,
			AddedAt:  time.Now(),
		}
	}

	return srv, nil
}

// Start 启动验证服务器
func (s *Server) Start() error {
	http.HandleFunc("/api/health", s.handleHealth)
	http.HandleFunc("/api/status", s.handleStatus)
	http.HandleFunc("/api/accounts", s.handleAccounts)
	http.HandleFunc("/api/accounts/add", s.handleAccountAdd)
	http.HandleFunc("/api/accounts/remove", s.handleAccountRemove)
	http.HandleFunc("/api/accounts/login", s.handleAccountLogin)
	http.HandleFunc("/api/player", s.handlePlayer)
	http.HandleFunc("/api/player/say", s.handlePlayerSay)
	http.HandleFunc("/api/player/tp", s.handlePlayerTP)
	http.HandleFunc("/api/player/setblock", s.handlePlayerSetBlock)

	fmt.Printf("验证服务器启动在 %s\n", s.config.ListenAddr)
	fmt.Printf("管理令牌: %s\n", s.config.Token)
	fmt.Printf("允许账号: %v\n", s.config.AllowedAccounts)

	return http.ListenAndServe(s.config.ListenAddr, nil)
}

// handleHealth 健康检查
func (s *Server) handleHealth(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]string{"status": "ok"})
}

// handleStatus 获取服务器状态
func (s *Server) handleStatus(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	s.mu.RLock()
	accountCount := len(s.accounts)
	enabledCount := 0
	for _, acc := range s.accounts {
		if acc.Enabled {
			enabledCount++
		}
	}
	s.mu.RUnlock()

	json.NewEncoder(w).Encode(map[string]interface{}{
		"total_accounts":   accountCount,
		"enabled_accounts": enabledCount,
		"token":            s.config.Token,
	})
}

// handleAccounts 列出所有账号
func (s *Server) handleAccounts(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	s.mu.RLock()
	accounts := make([]map[string]interface{}, 0, len(s.accounts))
	for _, acc := range s.accounts {
		accounts = append(accounts, map[string]interface{}{
			"username": acc.Username,
			"enabled":  acc.Enabled,
			"added_at": acc.AddedAt.Format(time.RFC3339),
			"last_login": acc.LastLogin.Format(time.RFC3339),
		})
	}
	s.mu.RUnlock()

	json.NewEncoder(w).Encode(accounts)
}

// handleAccountAdd 添加账号
func (s *Server) handleAccountAdd(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, `{"error":"方法不允许"}`, http.StatusMethodNotAllowed)
		return
	}

	if !s.authenticate(w, r) {
		return
	}

	var req struct {
		Username string `json:"username"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, `{"error":"请求格式错误"}`, http.StatusBadRequest)
		return
	}

	if req.Username == "" {
		http.Error(w, `{"error":"账号名不能为空"}`, http.StatusBadRequest)
		return
	}

	s.mu.Lock()
	if _, exists := s.accounts[req.Username]; exists {
		s.mu.Unlock()
		w.WriteHeader(http.StatusConflict)
		json.NewEncoder(w).Encode(map[string]string{"error": "账号已存在"})
		return
	}
	s.accounts[req.Username] = &Account{
		Username: req.Username,
		Enabled:  true,
		AddedAt:  time.Now(),
	}
	s.mu.Unlock()

	w.WriteHeader(http.StatusCreated)
	json.NewEncoder(w).Encode(map[string]string{"success": "账号添加成功"})
}

// handleAccountRemove 删除账号
func (s *Server) handleAccountRemove(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodDelete {
		http.Error(w, `{"error":"方法不允许"}`, http.StatusMethodNotAllowed)
		return
	}

	if !s.authenticate(w, r) {
		return
	}

	username := r.URL.Query().Get("username")
	if username == "" {
		http.Error(w, `{"error":"账号名不能为空"}`, http.StatusBadRequest)
		return
	}

	s.mu.Lock()
	if _, exists := s.accounts[username]; !exists {
		s.mu.Unlock()
		w.WriteHeader(http.StatusNotFound)
		json.NewEncoder(w).Encode(map[string]string{"error": "账号不存在"})
		return
	}
	delete(s.accounts, username)
	s.mu.Unlock()

	json.NewEncoder(w).Encode(map[string]string{"success": "账号已删除"})
}

// handleAccountLogin 账号登录
func (s *Server) handleAccountLogin(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, `{"error":"方法不允许"}`, http.StatusMethodNotAllowed)
		return
	}

	var req struct {
		Username string `json:"username"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, `{"error":"请求格式错误"}`, http.StatusBadRequest)
		return
	}

	s.mu.RLock()
	account, exists := s.accounts[req.Username]
	s.mu.RUnlock()

	if !exists {
		w.WriteHeader(http.StatusUnauthorized)
		json.NewEncoder(w).Encode(map[string]string{"error": "账号不存在"})
		return
	}

	if !account.Enabled {
		w.WriteHeader(http.StatusForbidden)
		json.NewEncoder(w).Encode(map[string]string{"error": "账号已禁用"})
		return
	}

	// 更新最后登录时间
	s.mu.Lock()
	account.LastLogin = time.Now()
	s.mu.Unlock()

	json.NewEncoder(w).Encode(map[string]interface{}{
		"success":  true,
		"username": req.Username,
	})
}

// handlePlayer 获取玩家信息
func (s *Server) handlePlayer(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	
	username := r.URL.Query().Get("username")
	if username == "" {
		http.Error(w, `{"error":"缺少 username 参数"}`, http.StatusBadRequest)
		return
	}

	// 这里应该从实际的游戏连接中获取玩家状态
	// 暂时返回示例数据
	json.NewEncoder(w).Encode(PlayerState{
		Username:   username,
		ServerCode: "6851557",
		Connected:  true,
		Position:   [3]int{100, 64, 100},
		GameMode:   "creative",
		LastUpdate: time.Now(),
	})
}

// handlePlayerSay 让指定账号的玩家发送聊天消息
func (s *Server) handlePlayerSay(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, `{"error":"方法不允许"}`, http.StatusMethodNotAllowed)
		return
	}

	var req struct {
		Username string `json:"username"`
		Message  string `json:"message"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, `{"error":"请求格式错误"}`, http.StatusBadRequest)
		return
	}

	// 这里应该通过游戏连接发送消息
	// 暂时返回成功
	json.NewEncoder(w).Encode(map[string]interface{}{
		"success":  true,
		"username": req.Username,
		"message":  req.Message,
	})
}

// handlePlayerTP 传送玩家到指定坐标
func (s *Server) handlePlayerTP(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, `{"error":"方法不允许"}`, http.StatusMethodNotAllowed)
		return
	}

	var req struct {
		Username string `json:"username"`
		X        int `json:"x"`
		Y        int `json:"y"`
		Z        int `json:"z"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, `{"error":"请求格式错误"}`, http.StatusBadRequest)
		return
	}

	// 这里应该通过游戏连接传送玩家
	// 暂时返回成功
	json.NewEncoder(w).Encode(map[string]interface{}{
		"success":  true,
		"username": req.Username,
		"position": [3]int{req.X, req.Y, req.Z},
	})
}

// handlePlayerSetBlock 在指定位置放置方块
func (s *Server) handlePlayerSetBlock(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, `{"error":"方法不允许"}`, http.StatusMethodNotAllowed)
		return
	}

	var req struct {
		Username  string `json:"username"`
		X         int    `json:"x"`
		Y         int    `json:"y"`
		Z         int    `json:"z"`
		BlockType string `json:"block_type"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, `{"error":"请求格式错误"}`, http.StatusBadRequest)
		return
	}

	// 这里应该通过游戏连接放置方块
	// 暂时返回成功
	json.NewEncoder(w).Encode(map[string]interface{}{
		"success":   true,
		"username":  req.Username,
		"position":  [3]int{req.X, req.Y, req.Z},
		"block":     req.BlockType,
	})
}

// authenticate 验证管理员令牌
func (s *Server) authenticate(w http.ResponseWriter, r *http.Request) bool {
	token := r.Header.Get("Authorization")
	if token != "Bearer "+s.config.Token {
		w.WriteHeader(http.StatusUnauthorized)
		json.NewEncoder(w).Encode(map[string]string{"error": "认证失败"})
		return false
	}
	return true
}

// generateToken 生成随机令牌
func generateToken() string {
	buf := make([]byte, 32)
	for i := range buf {
		buf[i] = byte('a' + int(time.Now().UnixNano()+int64(i))%26)
	}
	return string(buf)
}
