package chatcmd

import (
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/OmineDev/neomega-core/neomega"
	"github.com/OmineDev/neomega-core/neomega/chunks/define"

	"neomega-importer/internal/building"
	"neomega-importer/internal/placer"
)

// ChatCmd 处理游戏内聊天命令
type ChatCmd struct {
	omega  neomega.MicroOmega
	placer *placer.Placer

	prefix        string
	schematicsDir string

	mu      sync.Mutex
	current *currentImport
}

type currentImport struct {
	name      string
	building  *building.Building
	origin    define.CubePos
	startTime time.Time
	done      bool
	result    *placer.Result
	lastDone  int
	lastTotal int
	lastFail  int
}

// New 创建聊天命令处理器
func New(omega neomega.MicroOmega, p *placer.Placer) *ChatCmd {
	return &ChatCmd{
		omega:         omega,
		placer:        p,
		prefix:        "#",
		schematicsDir: "schematics",
	}
}

// SetPrefix 设置命令前缀
func (c *ChatCmd) SetPrefix(prefix string) {
	if prefix != "" {
		c.prefix = prefix
	}
}

// SetSchematicsDir 设置建筑文件目录
func (c *ChatCmd) SetSchematicsDir(dir string) {
	if dir != "" {
		c.schematicsDir = dir
	}
}

// Start 注册聊天监听并打印帮助
func (c *ChatCmd) Start() {
	info := c.omega.GetGameControl()
	info.BotSay(fmt.Sprintf("建筑导入器已就绪，输入 %s帮助 查看命令", c.prefix))
	c.omega.GetPlayerInteract().SetOnChatCallBack(c.handleChat)
}

// handleChat 处理玩家聊天消息
func (c *ChatCmd) handleChat(chat *neomega.GameChat) {
	if len(chat.Msg) == 0 {
		return
	}
	first := chat.Msg[0]
	// 支持前缀 + 命令，如 "#导入"、"#import"
	var cmd string
	if strings.HasPrefix(first, c.prefix) {
		cmd = strings.TrimPrefix(first, c.prefix)
	} else if strings.HasPrefix(first, "/"+c.prefix) {
		cmd = strings.TrimPrefix(first, "/"+c.prefix)
	} else {
		return
	}
	cmd = strings.ToLower(cmd)
	args := chat.Msg[1:]

	switch cmd {
	case "help", "帮助", "?", "帮助?":
		c.help(chat.Name)
	case "list", "列表":
		c.list(chat.Name)
	case "import", "导入":
		c.doImport(chat.Name, args)
	case "cancel", "取消":
		c.doCancel(chat.Name)
	case "progress", "进度":
		c.doProgress(chat.Name)
	default:
		c.reply(chat.Name, "未知命令：%s，输入 %s帮助 查看用法", first, c.prefix)
	}
}

// help 显示帮助信息
func (c *ChatCmd) help(target string) {
	c.reply(target, "建筑导入器命令：")
	c.reply(target, "%s导入 <文件名>           以机器人脚下为原点导入", c.prefix)
	c.reply(target, "%s导入 <文件名> <x> <y> <z> 指定原点导入", c.prefix)
	c.reply(target, "%s导入 <文件名> <x>,<y>,<z> 指定原点导入（逗号分隔）", c.prefix)
	c.reply(target, "%s列表                       列出可导入的建筑文件", c.prefix)
	c.reply(target, "%s进度                       查询当前导入进度", c.prefix)
	c.reply(target, "%s取消                       取消当前导入", c.prefix)
}

// list 列出建筑文件
func (c *ChatCmd) list(target string) {
	files, err := c.listSchematicFiles()
	if err != nil {
		c.reply(target, "读取建筑目录失败: %v", err)
		return
	}
	if len(files) == 0 {
		c.reply(target, "建筑目录 %s 中没有建筑文件", c.schematicsDir)
		return
	}
	c.reply(target, "建筑目录 %s 中共有 %d 个文件:", c.schematicsDir, len(files))
	for _, f := range files {
		c.reply(target, "  - %s", f)
	}
}

// doImport 处理导入命令
func (c *ChatCmd) doImport(target string, args []string) {
	c.mu.Lock()
	if c.current != nil && !c.current.done {
		c.mu.Unlock()
		c.reply(target, "正在导入 %s，请先输入 %s取消 或等待完成", c.current.name, c.prefix)
		return
	}
	c.mu.Unlock()

	if len(args) == 0 {
		c.reply(target, "用法: %s导入 <文件名> [x y z]", c.prefix)
		return
	}

	fileName := args[0]
	filePath := filepath.Join(c.schematicsDir, fileName)
	if !fileExists(filePath) {
		c.reply(target, "找不到建筑文件: %s（请在 %s 目录中放置）", filePath, c.schematicsDir)
		return
	}

	origin := c.getBotFeetPos()
	rest := args[1:]
	if len(rest) >= 3 {
		x, errX := strconv.Atoi(rest[0])
		y, errY := strconv.Atoi(rest[1])
		z, errZ := strconv.Atoi(rest[2])
		if errX == nil && errY == nil && errZ == nil {
			origin = define.CubePos{x, y, z}
		} else {
			c.reply(target, "坐标格式错误，示例: %s导入 房子.schematic 100 64 100", c.prefix)
			return
		}
	} else if len(rest) == 1 && strings.Contains(rest[0], ",") {
		parts := strings.Split(rest[0], ",")
		if len(parts) == 3 {
			x, errX := strconv.Atoi(strings.TrimSpace(parts[0]))
			y, errY := strconv.Atoi(strings.TrimSpace(parts[1]))
			z, errZ := strconv.Atoi(strings.TrimSpace(parts[2]))
			if errX == nil && errY == nil && errZ == nil {
				origin = define.CubePos{x, y, z}
			} else {
				c.reply(target, "坐标格式错误，示例: %s导入 房子.schematic 100,64,100", c.prefix)
				return
			}
		}
	}

	c.reply(target, "正在解析建筑文件 %s ...", filePath)
	b, err := building.ParseFileByName(filePath)
	if err != nil {
		c.reply(target, "解析建筑文件失败: %v", err)
		return
	}

	if len(b.Blocks) == 0 {
		c.reply(target, "建筑 %s 中没有可导入的方块", b.Name)
		return
	}

	c.mu.Lock()
	c.current = &currentImport{
		name:      b.Name,
		building:  b,
		origin:    origin,
		startTime: time.Now(),
	}
	c.mu.Unlock()

	c.reply(target, "开始导入 %s：%d 个方块，原点 (%d,%d,%d)",
		b.Name, len(b.Blocks), origin[0], origin[1], origin[2])

	go c.runImport()
}

// runImport 在后台执行导入
func (c *ChatCmd) runImport() {
	c.mu.Lock()
	cur := c.current
	c.mu.Unlock()
	if cur == nil {
		return
	}

	result := c.placer.Place(cur.building, cur.origin, func(done, total, failed int) {
		c.mu.Lock()
		cur.lastDone = done
		cur.lastTotal = total
		cur.lastFail = failed
		c.mu.Unlock()
	})

	c.mu.Lock()
	cur.result = result
	cur.done = true
	c.mu.Unlock()

	info := c.omega.GetGameControl()
	if c.placer.IsCancelled() {
		info.BotSay(fmt.Sprintf("[建筑导入] %s 已取消：已完成 %d/%d 个方块（失败 %d）",
			cur.name, result.Done, result.Total, result.Failed))
		return
	}
	if result.Failed > 0 {
		info.BotSay(fmt.Sprintf("[建筑导入] %s 导入完成：成功 %d/%d，失败 %d 个（可能因方块越界或权限不足）",
			cur.name, result.Done, result.Total, result.Failed))
	} else {
		info.BotSay(fmt.Sprintf("[建筑导入] %s 导入完成：共 %d 个方块全部放置成功",
			cur.name, result.Done))
	}
}

// doCancel 取消当前导入
func (c *ChatCmd) doCancel(target string) {
	c.mu.Lock()
	cur := c.current
	c.mu.Unlock()
	if cur == nil || cur.done {
		c.reply(target, "当前没有正在进行的导入")
		return
	}
	c.placer.Cancel()
	c.reply(target, "正在取消导入 %s ...", cur.name)
}

// doProgress 查询进度
func (c *ChatCmd) doProgress(target string) {
	c.mu.Lock()
	cur := c.current
	c.mu.Unlock()
	if cur == nil {
		c.reply(target, "当前没有导入任务")
		return
	}
	if cur.done {
		if cur.result != nil {
			c.reply(target, "导入 %s 已完成：成功 %d，失败 %d", cur.name, cur.result.Done, cur.result.Failed)
		} else {
			c.reply(target, "导入 %s 已完成", cur.name)
		}
		return
	}
	percent := 0
	if cur.lastTotal > 0 {
		percent = cur.lastDone * 100 / cur.lastTotal
	}
	elapsed := time.Since(cur.startTime).Round(time.Second)
	c.reply(target, "导入 %s 中：%d/%d（%d%%），失败 %d，用时 %s",
		cur.name, cur.lastDone, cur.lastTotal, percent, cur.lastFail, elapsed)
}

// getBotFeetPos 获取机器人脚下位置
func (c *ChatCmd) getBotFeetPos() define.CubePos {
	pos, _ := c.omega.GetMicroUQHolder().GetExtendInfo().GetBotPosition()
	return define.CubePos{int(pos[0]), int(pos[1]), int(pos[2])}
}

// reply 向指定玩家发送消息
func (c *ChatCmd) reply(target, format string, args ...any) {
	msg := fmt.Sprintf(format, args...)
	c.omega.GetGameControl().SayTo(target, msg)
}

// listSchematicFiles 列出建筑目录中的文件
func (c *ChatCmd) listSchematicFiles() ([]string, error) {
	entries, err := os.ReadDir(c.schematicsDir)
	if err != nil {
		return nil, err
	}
	var files []string
	for _, e := range entries {
		if e.IsDir() {
			continue
		}
		ext := strings.ToLower(filepath.Ext(e.Name()))
		switch ext {
		case ".schematic", ".litematic", ".mcstructure", ".nbt":
			files = append(files, e.Name())
		}
	}
	sort.Strings(files)
	return files, nil
}

// fileExists 检查文件是否存在
func fileExists(path string) bool {
	info, err := os.Stat(path)
	return err == nil && !info.IsDir()
}
