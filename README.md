# 建筑导入器 (neomega-importer)

基于 [neomega-core](https://github.com/OmineDev/neomega-core) 编写的网易版 Minecraft 建筑导入工具。支持租赁服、联机大厅、本地联机等多种模式，内置验证服务器和插件系统。

## 功能特性

- 支持多种建筑文件格式：`.schematic`、`.litematic`、`.mcstructure`、`.nbt`
- 通过 setblock 命令放置方块，稳定可靠，需要 OP / 管理员权限
- 并发放置（默认 32 并发），支持失败自动重试
- 游戏内聊天命令交互：导入、指定坐标、进度查询、取消
- 内置验证服务器，支持账号管理
- 插件系统，可扩展功能
- 中文安装/启动/控制面板脚本，Windows / Linux / macOS 均可使用

## 环境要求

- Go 1.20 及以上（仅编译时需要，运行只需编译好的二进制）
- 一个网易版租赁服或联机大厅房间
- 网易我的世界游戏账号（账号密码登录，支持短信认证）
- 机器人需要拥有 OP 权限（自动处理）

## 快速开始

### Linux / macOS

```bash
# 1. 执行安装脚本（检查环境、拉取依赖、编译）
bash 安装脚本.sh

# 2. 将建筑文件放入 schematics 目录
#    支持 .schematic / .litematic / .mcstructure / .nbt

# 3. 运行启动脚本，交互式输入账号信息
bash 启动脚本.sh

# 或者直接命令行启动（也可只填账号密码，缺省信息会进入交互向导）
./neomega-importer -server <租赁服代码> -user-name <网易账号> -user-password <密码>

# 4. 使用控制面板管理账号和查看状态
bash 控制面板.sh
```

### Windows

```bat
:: 1. 双击运行 安装脚本.bat
:: 2. 将建筑文件放入 schematics 目录
:: 3. 双击运行 启动脚本.bat
:: 4. 双击运行 控制面板.bat
```

## 验证服务器

程序启动时会自动运行验证服务器（默认地址：`http://localhost:8080`）。

### API 接口

| 接口 | 方法 | 说明 |
|------|------|------|
| `/api/auth` | POST | 验证账号是否允许使用 |
| `/api/status` | GET | 获取服务器状态 |
| `/api/accounts` | GET | 列出所有账号 |
| `/api/accounts/add` | POST | 添加账号（需要管理员令牌） |
| `/api/accounts/remove` | DELETE | 删除账号（需要管理员令牌） |
| `/api/health` | GET | 健康检查 |

### 使用示例

```bash
# 验证账号
curl -X POST -H "Content-Type: application/json" -d '{"username":"djjjjs"}' http://localhost:8080/api/auth

# 查看状态
curl http://localhost:8080/api/status

# 列出账号
curl http://localhost:8080/api/accounts

# 添加账号（需要管理员令牌）
curl -X POST -H "Content-Type: application/json" -H "Authorization: Bearer <token>" -d '{"username":"newuser"}' http://localhost:8080/api/accounts/add
```

### 配置验证服务器

编辑 `auth_config.json`：

```json
{
  "listen_addr": ":8080",
  "allowed_accounts": ["djjjjs"],
  "token": "管理员令牌（用于管理操作）"
}
```

## 插件系统

### 安装插件

1. 将插件目录放入 `plugins/` 目录
2. 确保 `plugin.json` 配置正确
3. 重启程序，插件会自动加载

### 开发插件

参考 [插件开发文档](docs/插件开发文档.md)

## 游戏内命令

登录进游戏后，机器人会发送一条欢迎消息。使用聊天框输入以下命令（前缀默认为 `#`，可通过 `-prefix` 修改）：

| 命令 | 说明 |
|------|------|
| `#帮助` | 查看命令帮助 |
| `#列表` | 列出建筑目录中的建筑文件 |
| `#导入 <文件名>` | 以机器人脚下为原点导入建筑 |
| `#导入 <文件名> <x> <y> <z>` | 指定原点坐标导入 |
| `#导入 <文件名> x,y,z` | 指定原点坐标（逗号分隔） |
| `#进度` | 查询当前导入进度 |
| `#取消` | 取消当前导入 |

## 命令行参数

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `-server` | 租赁服代码（必填，缺省时交互输入） | - |
| `-server-password` | 租赁服密码 | 空 |
| `-user-name` / `-user-password` | 网易账号密码登录（推荐，支持短信认证） | 空 |
| `-user-token` | fastbuilder 账号令牌（有令牌时可用） | 空 |
| `-auth-server` | 认证服务器地址 | `https://api.fastbuilder.pro` |
| `-save-token` | 登录成功后保存令牌 | false |
| `-prefix` | 游戏内命令前缀 | `#` |
| `-schematics-dir` | 建筑文件目录 | `schematics` |
| `-batch` | 并发放置数量 | 32 |
| `-max-retry` | 单个方块最大重试次数 | 2 |
| `-import <文件>` | 启动后自动导入 | 空 |
| `-pos <x,y,z>` | 自动导入的原点（配合 `-import`） | 机器人位置 |
| `-auth-listen` | 验证服务器监听地址 | `:8080` |
| `-auth-config` | 验证服务器配置文件 | `auth_config.json` |

### 自动导入示例

```bash
# 启动后自动将 schematics/城堡.schematic 导入到 (100, 64, 100)
./neomega-importer -server 123456 -user-name 我的网易账号 -user-password 我的密码 \
  -import 城堡.schematic -pos 100,64,100
```

### 交互式登录说明

运行程序时若未提供 `-server` 或未提供账号信息，会进入交互式登录向导：

1. 选择认证服务器（默认官方 `https://api.fastbuilder.pro`，直接回车即可）
2. 输入网易账号（或直接粘贴令牌）
3. 输入密码（回显隐藏）
4. 输入租赁服代码与密码

短信认证由认证服务器自动处理：若账号需要短信验证或登录被风控，认证服务器会返回相应提示，请按提示完成验证后重试。登录成功后令牌会保存到 `~/.config/fastbuilder/fbtoken`，下次启动直接回车即可复用，无需再次输入账号密码。

## 配置文件

### 主程序配置

启动脚本会读取 `config.conf`（参考 `config.conf.example`）。将 `config.conf.example` 复制为 `config.conf` 并填写即可免交互启动：

```
SERVER_CODE=123456
SERVER_PASSWORD=
USER_NAME=我的网易账号
USER_PASSWORD=我的密码
USER_TOKEN=
```

### 验证服务器配置

编辑 `auth_config.json`：

```json
{
  "listen_addr": ":8080",
  "allowed_accounts": ["djjjjs"],
  "token": ""
}
```

## 项目结构

```
├── main.go                    # 主入口：参数解析、登录、调度
├── internal/
│   ├── authserver/            # 验证服务器
│   │   └── server.go          #   服务器实现
│   ├── building/              # 建筑文件解析
│   │   ├── building.go        #   建筑模型与方块转换
│   │   ├── parse.go           #   格式自动识别
│   │   ├── schematic.go       #   .schematic 解析器
│   │   ├── litematic.go       #   .litematic 解析器（位压缩解包）
│   │   ├── mcstructure.go     #   .mcstructure 解析器
│   │   └── structurenbt.go    #   .nbt 结构文件解析器
│   ├── placer/                # setblock 放置器（并发/重试/取消）
│   │   └── placer.go
│   ├── chatcmd/               # 游戏内聊天命令
│   │   └── chatcmd.go
│   └── plugin/                # 插件系统
│       ├── manager.go         #   插件管理器
│       └── example.go         #   示例插件
├── plugins/                   # 插件目录
│   └── example/               #   示例插件
│       └── plugin.json
├── schematics/                # 建筑文件目录
├── docs/                      # 文档目录
│   └── 插件开发文档.md
├── 安装脚本.sh / 安装脚本.bat  # 中文安装脚本
├── 启动脚本.sh / 启动脚本.bat  # 中文启动脚本
├── 控制面板.sh / 控制面板.bat  # 中文控制面板
├── config.conf.example        # 主程序配置示例
└── auth_config.json           # 验证服务器配置
```

## 常见问题

**Q: 提示「连接服务器失败」？**
检查租赁服代码、密码是否正确，确认网易账号有效。若认证服务器返回短信认证/风控提示，请按提示完成验证后重试；若提示账号或密码错误，请确认账号密码正确。

**Q: 放置时部分方块失败？**
失败通常是因为坐标越界（建筑 Y 超出 -64~319）或服务器命令限制。失败方块会在导入完成时统计报告。

**Q: 放置太慢？**
可以增大并发数：`-batch 64`。注意服务器负载，一般 32~64 比较合适。

**Q: 建筑包含无法识别的方块？**
解析时会自动跳过无法映射到基岩版的方块（如某些模组方块），并在解析结果中统计。

**Q: 验证服务器无法启动？**
检查端口 8080 是否被占用，或修改 `auth_config.json` 中的 `listen_addr`。

**Q: 如何添加新账号？**
使用控制面板的"添加账号"功能，或直接调用 `/api/accounts/add` API。

## 免责声明

本项目仅用于个人学习与合法范围内的游戏自动化操作，请遵守服务器规则与相关法律法规。
