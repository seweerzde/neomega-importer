package main

import (
	"context"
	"flag"
	"fmt"
	"os"
	"os/signal"
	"strconv"
	"strings"
	"syscall"

	"github.com/OmineDev/neomega-core/neomega"
	"github.com/OmineDev/neomega-core/neomega/chunks/define"
	"github.com/OmineDev/neomega-core/neomega/rental_server_impact/access_helper"
	"github.com/OmineDev/neomega-core/neomega/rental_server_impact/info_collect_utils"
	"github.com/OmineDev/neomega-core/nodes"

	"golang.org/x/term"

	"neomega-importer/internal/authserver"
	"neomega-importer/internal/building"
	"neomega-importer/internal/chatcmd"
	"neomega-importer/internal/placer"
	"neomega-importer/internal/plugin"
)

var (
	authServer   = flag.String("auth-server", access_helper.DefaultAuthServer, "认证服务器地址")
	userName     = flag.String("user-name", "", "网易账号用户名（使用密码登录时填写）")
	userPassword = flag.String("user-password", "", "网易账号密码")
	userToken    = flag.String("user-token", "", "账号令牌（推荐使用令牌登录）")
	serverCode   = flag.String("server", "", "租赁服代码")
	serverPwd    = flag.String("server-password", "", "租赁服密码（无密码可留空）")
	saveToken    = flag.Bool("save-token", false, "登录成功后保存令牌到本地")

	prefix        = flag.String("prefix", "#", "游戏内命令前缀")
	schematicsDir = flag.String("schematics-dir", "schematics", "建筑文件目录")
	batch         = flag.Int("batch", 32, "并发放置数量")
	maxRetry      = flag.Int("max-retry", 2, "单个方块最大重试次数")

	autoImport = flag.String("import", "", "启动后自动导入的建筑文件名（位于建筑目录中）")
	autoPos    = flag.String("pos", "", "自动导入的原点坐标 x,y,z（不填则使用机器人位置）")

	// 验证服务器相关
	authServAddr = flag.String("auth-listen", ":8080", "验证服务器监听地址")
	authConfig   = flag.String("auth-config", "auth_config.json", "验证服务器配置文件")
)

func main() {
	flag.Parse()

	// 启动验证服务器
	go func() {
		if err := runAuthServer(); err != nil {
			fmt.Printf("验证服务器错误: %v\n", err)
		}
	}()

	args := &access_helper.ImpactOption{
		AuthServer:     *authServer,
		UserName:       *userName,
		UserPassword:   *userPassword,
		UserToken:      *userToken,
		ServerCode:     *serverCode,
		ServerPassword: *serverPwd,
	}

	fmt.Println("=== 建筑导入器 (基于 neomega-core) ===")
	fmt.Printf("认证服务器: %s\n", args.AuthServer)
	fmt.Printf("建筑目录: %s\n", *schematicsDir)
	fmt.Printf("命令前缀: %s\n", *prefix)
	fmt.Println()

	// 缺少登录信息或房间号时，进入交互式登录向导
	if args.ServerCode == "" || (args.UserName == "" && args.UserToken == "") {
		if !term.IsTerminal(int(os.Stdin.Fd())) {
			fmt.Println("错误: 缺少登录信息或租赁服代码，且当前不是交互式终端（无法输入）")
			fmt.Println("请使用命令行参数指定: -server <租赁服代码> 以及 -user-name/-user-password 或 -user-token")
			os.Exit(1)
		}
		fmt.Println("未提供完整的登录信息，进入交互式登录向导...")
		fmt.Println("提示: 密码登录使用网易游戏账号（含短信认证）；也可直接粘贴令牌 (token)")
		fmt.Println()
		if err := info_collect_utils.ReadUserInfoAndUpdateImpactOptions(args); err != nil {
			fmt.Printf("输入信息失败: %v\n", err)
			os.Exit(1)
		}
		*saveToken = true
	}

	if args.ServerCode == "" {
		fmt.Println("错误: 必须指定租赁服代码")
		os.Exit(1)
	}
	if args.UserName == "" && args.UserToken == "" {
		fmt.Println("错误: 必须提供登录信息（网易账号密码或令牌）")
		os.Exit(1)
	}

	fmt.Println("=== 登录信息确认 ===")
	fmt.Printf("认证服务器: %s\n", args.AuthServer)
	if args.UserName != "" {
		fmt.Printf("账号: %s\n", args.UserName)
	} else {
		fmt.Printf("账号: (令牌登录)\n")
	}
	fmt.Printf("租赁服: %s\n", args.ServerCode)
	fmt.Printf("建筑目录: %s\n", *schematicsDir)
	fmt.Printf("命令前缀: %s\n", *prefix)
	fmt.Println()

	fmt.Println("正在连接服务器...")
	ctx := context.Background()
	node := nodes.NewLocalNode(ctx)
	node = nodes.NewGroup("neomega-core", node, false)

	accessOption := access_helper.DefaultOptions()
	accessOption.ImpactOption = args
	accessOption.MakeBotCreative = true
	accessOption.DisableCommandBlock = false
	accessOption.ReasonWithPrivilegeStuff = true
	accessOption.WriteBackToken = *saveToken

	omegaCore, err := access_helper.ImpactServer(context.Background(), node, accessOption)
	if err != nil {
		fmt.Printf("连接服务器失败: %v\n", err)
		os.Exit(1)
	}
	fmt.Println("=== 连接成功，机器人已进入服务器 ===")

	// 加载插件
	pm := plugin.NewManager(nil)
	if err := pm.Load(); err != nil {
		fmt.Printf("加载插件失败: %v\n", err)
	}

	// 初始化放置器
	p := placer.New(omegaCore.GetBotAction())
	p.SetBatch(*batch)
	p.SetMaxRetry(*maxRetry)

	// 初始化聊天命令
	cmd := chatcmd.New(omegaCore, p)
	cmd.SetPrefix(*prefix)
	cmd.SetSchematicsDir(*schematicsDir)
	cmd.Start()

	// 处理自动导入
	if *autoImport != "" {
		go autoImportNow(omegaCore, p, *autoImport, *autoPos)
	}

	// 等待退出信号或机器人死亡
	sigChan := make(chan os.Signal, 1)
	signal.Notify(sigChan, syscall.SIGINT, syscall.SIGTERM)

	select {
	case err := <-omegaCore.Dead():
		fmt.Printf("机器人连接断开: %v\n", err)
		os.Exit(1)
	case sig := <-sigChan:
		fmt.Printf("收到信号 %v，正在退出...\n", sig)
		p.Cancel()
	}
}

// runAuthServer 运行验证服务器
func runAuthServer() error {
	config, err := authserver.LoadConfig(*authConfig)
	if err != nil {
		fmt.Printf("加载验证服务器配置失败: %v\n", err)
		config = &authserver.Config{
			ListenAddr:      *authServAddr,
			AllowedAccounts: []string{"djjjjs"},
		}
	}

	srv, err := authserver.New(config)
	if err != nil {
		return err
	}

	return srv.Start()
}

// autoImportNow 启动时自动导入
func autoImportNow(omega neomega.MicroOmega, p *placer.Placer, fileName, posStr string) {
	origin := getBotPos(omega)
	if posStr != "" {
		parts := strings.Split(posStr, ",")
		if len(parts) == 3 {
			x, errX := strconv.Atoi(strings.TrimSpace(parts[0]))
			y, errY := strconv.Atoi(strings.TrimSpace(parts[1]))
			z, errZ := strconv.Atoi(strings.TrimSpace(parts[2]))
			if errX == nil && errY == nil && errZ == nil {
				origin = define.CubePos{x, y, z}
			} else {
				fmt.Printf("警告: 坐标格式错误 %s，使用机器人位置\n", posStr)
			}
		} else {
			fmt.Printf("警告: 坐标格式错误 %s，使用机器人位置\n", posStr)
		}
	}

	b, err := building.ParseFileByName(fileName)
	if err != nil {
		fmt.Printf("解析建筑文件失败: %v\n", err)
		return
	}
	fmt.Printf("开始导入 %s：%d 个方块，原点 (%d,%d,%d)\n",
		b.Name, len(b.Blocks), origin[0], origin[1], origin[2])

	result := p.Place(b, origin, func(done, total, failed int) {
		fmt.Printf("导入进度: %d/%d (%d%%)\n", done, total, done*100/total)
	})
	fmt.Printf("导入完成: 成功 %d/%d，失败 %d\n", result.Done, result.Total, result.Failed)
}

// getBotPos 获取机器人位置
func getBotPos(omega neomega.MicroOmega) define.CubePos {
	pos, _ := omega.GetMicroUQHolder().GetExtendInfo().GetBotPosition()
	return define.CubePos{int(pos[0]), int(pos[1]), int(pos[2])}
}
