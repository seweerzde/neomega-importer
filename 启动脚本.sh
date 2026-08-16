#!/usr/bin/env bash
# ============================================================
#  建筑导入器 - 启动脚本
#  功能: 检查程序、读取配置、登录并启动导入器
#  配置文件: config.conf（可选），缺省时交互式输入
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

CONFIG_FILE="config.conf"
BINARY="./neomega-importer"

# ---------- 检查程序 ----------
if [ ! -f "$BINARY" ]; then
    echo -e "${YELLOW}未检测到程序文件，先执行安装...${NC}"
    bash "$SCRIPT_DIR/安装脚本.sh"
    if [ ! -f "$BINARY" ]; then
        echo -e "${RED}安装失败，请检查上方错误信息${NC}"
        exit 1
    fi
fi

# ---------- 读取配置文件 ----------
SERVER_CODE=""
USER_NAME=""
USER_PASSWORD=""
USER_TOKEN=""
SERVER_PASSWORD=""
AUTH_SERVER=""

if [ -f "$CONFIG_FILE" ]; then
    echo -e "${GREEN}读取配置文件 $CONFIG_FILE ...${NC}"
    # 载入配置（忽略注释和空行）
    set -a
    source <(grep -E '^[A-Z_]+=' "$CONFIG_FILE" | sed 's/^/CONF_/')
    set +a
    SERVER_CODE="${CONF_SERVER_CODE:-$SERVER_CODE}"
    USER_NAME="${CONF_USER_NAME:-$USER_NAME}"
    USER_PASSWORD="${CONF_USER_PASSWORD:-$USER_PASSWORD}"
    USER_TOKEN="${CONF_USER_TOKEN:-$USER_TOKEN}"
    SERVER_PASSWORD="${CONF_SERVER_PASSWORD:-$SERVER_PASSWORD}"
    AUTH_SERVER="${CONF_AUTH_SERVER:-$AUTH_SERVER}"
fi

# 默认使用 Liliya 认证服务器
if [ -z "$AUTH_SERVER" ]; then
    AUTH_SERVER="https://api.liliya233.uk"
fi

# ---------- 交互式配置 ----------
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  建筑导入器启动向导${NC}"
echo -e "${GREEN}========================================${NC}"

if [ -z "$SERVER_CODE" ]; then
    echo ""
    read -p "请输入租赁服代码（数字，在租赁服面板可查看）: " SERVER_CODE
    if [ -z "$SERVER_CODE" ]; then
        echo -e "${RED}错误: 租赁服代码不能为空${NC}"
        exit 1
    fi
fi

if [ -z "$SERVER_PASSWORD" ]; then
    echo ""
    read -p "请输入租赁服密码（无密码直接回车）: " SERVER_PASSWORD
fi

if [ -z "$USER_TOKEN" ] && [ -z "$USER_NAME" ]; then
    echo ""
    echo "请选择登录方式:"
    echo "  1) 网易账号密码登录（推荐，使用网易我的世界游戏账号）"
    echo "  2) 账号令牌登录（有令牌时使用）"
    read -p "请选择 (1/2，回车默认 1): " LOGIN_TYPE
    if [ "$LOGIN_TYPE" = "2" ]; then
        read -p "请输入账号令牌: " USER_TOKEN
    else
        read -p "请输入网易账号（游戏账号）: " USER_NAME
        read -s -p "请输入密码: " USER_PASSWORD
        echo ""
        echo "说明: 若账号需要短信认证，认证服务器会返回提示，请按提示完成后再重试"
    fi
fi

# ---------- 组装启动参数 ----------
echo ""
echo -e "${GREEN}启动参数确认:${NC}"
echo "  认证服务器: $AUTH_SERVER"
echo "  租赁服代码: $SERVER_CODE"
if [ -n "$SERVER_PASSWORD" ]; then
    echo "  租赁服密码: (已设置)"
else
    echo "  租赁服密码: (无)"
fi
if [ -n "$USER_TOKEN" ]; then
    echo "  登录方式: 令牌登录"
elif [ -n "$USER_NAME" ]; then
    echo "  登录方式: 账号密码（账号: $USER_NAME）"
fi
echo ""
echo -e "${YELLOW}正在启动，首次连接可能需要数十秒...${NC}"
echo ""

ARGS=(-auth-server "$AUTH_SERVER" -server "$SERVER_CODE")
if [ -n "$SERVER_PASSWORD" ]; then
    ARGS+=(-server-password "$SERVER_PASSWORD")
fi
if [ -n "$USER_TOKEN" ]; then
    ARGS+=(-user-token "$USER_TOKEN" -save-token)
elif [ -n "$USER_NAME" ]; then
    # 密码登录成功后自动保存令牌，下次启动无需再输密码
    ARGS+=(-user-name "$USER_NAME" -user-password "$USER_PASSWORD" -save-token)
fi

# 透传额外参数（如 -prefix、-schematics-dir、-import、-pos 等）
ARGS+=("$@")

exec "$BINARY" "${ARGS[@]}"
