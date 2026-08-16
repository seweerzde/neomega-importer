#!/bin/bash
# ============================================================
#  建筑导入器 - 控制面板脚本 (Linux/macOS)
#  功能：管理验证服务器、账号、查看状态
# ============================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

AUTH_SERVER_URL="http://localhost:8080"
BINARY="./neomega-importer"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

show_menu() {
    clear
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  建筑导入器 - 控制面板${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "  ${YELLOW}1.${NC} 启动验证服务器"
    echo -e "  ${YELLOW}2.${NC} 查看服务器状态"
    echo -e "  ${YELLOW}3.${NC} 添加账号"
    echo -e "  ${YELLOW}4.${NC} 删除账号"
    echo -e "  ${YELLOW}5.${NC} 列出所有账号"
    echo -e "  ${YELLOW}6.${NC} 启动导入器"
    echo -e "  ${YELLOW}7.${NC} 退出"
    echo ""
}

start_auth() {
    echo ""
    echo -e "${GREEN}[信息]${NC} 启动验证服务器..."
    echo -e "${GREEN}[提示]${NC} 按 Ctrl+C 停止"
    echo ""
    # 使用 Go 内置的 HTTP 服务器或 Python
    if command -v python3 &> /dev/null; then
        python3 -m http.server 8080 &
        AUTH_PID=$!
        echo -e "${GREEN}[成功]${NC} 验证服务器已启动 (PID: $AUTH_PID)"
    else
        echo -e "${RED}[错误]${NC} 未找到 Python3，无法启动验证服务器"
    fi
    sleep 2
}

show_status() {
    echo ""
    echo -e "${GREEN}[信息]${NC} 获取服务器状态..."
    if command -v curl &> /dev/null; then
        curl -s "${AUTH_SERVER_URL}/api/status" 2>/dev/null || echo -e "${RED}[错误]${NC} 无法连接到验证服务器"
    else
        echo -e "${RED}[错误]${NC} 未找到 curl 命令"
    fi
    echo ""
    read -p "按回车继续..."
}

add_account() {
    echo ""
    read -p "请输入要添加的账号名：" username
    if [ -z "$username" ]; then
        echo -e "${RED}[错误]${NC} 账号名不能为空"
        sleep 2
        return
    fi
    
    echo -e "${GREEN}[信息]${NC} 添加账号..."
    if command -v curl &> /dev/null; then
        curl -s -X POST -H "Content-Type: application/json" -d "{\"username\":\"${username}\"}" "${AUTH_SERVER_URL}/api/accounts/add" 2>/dev/null
    else
        echo -e "${RED}[错误]${NC} 未找到 curl 命令"
    fi
    echo ""
    read -p "按回车继续..."
}

remove_account() {
    echo ""
    read -p "请输入要删除的账号名：" username
    if [ -z "$username" ]; then
        echo -e "${RED}[错误]${NC} 账号名不能为空"
        sleep 2
        return
    fi
    
    echo -e "${GREEN}[信息]${NC} 删除账号..."
    if command -v curl &> /dev/null; then
        curl -s -X DELETE "${AUTH_SERVER_URL}/api/accounts/remove?username=${username}" 2>/dev/null
    else
        echo -e "${RED}[错误]${NC} 未找到 curl 命令"
    fi
    echo ""
    read -p "按回车继续..."
}

list_accounts() {
    echo ""
    echo -e "${GREEN}[信息]${NC} 列出所有账号..."
    if command -v curl &> /dev/null; then
        curl -s "${AUTH_SERVER_URL}/api/accounts" 2>/dev/null || echo -e "${RED}[错误]${NC} 无法连接到验证服务器"
    else
        echo -e "${RED}[错误]${NC} 未找到 curl 命令"
    fi
    echo ""
    read -p "按回车继续..."
}

start_importer() {
    echo ""
    echo -e "${GREEN}[信息]${NC} 启动导入器..."
    bash "$SCRIPT_DIR/启动脚本.sh"
}

# 主循环
while true; do
    show_menu
    
    read -p "请选择操作 (1-7): " choice
    
    case $choice in
        1) start_auth ;;
        2) show_status ;;
        3) add_account ;;
        4) remove_account ;;
        5) list_accounts ;;
        6) start_importer ;;
        7) echo -e "${GREEN}[信息]${NC} 退出控制面板"; exit 0 ;;
        *) echo -e "${RED}[错误]${NC} 无效选项"; sleep 2 ;;
    esac
done
