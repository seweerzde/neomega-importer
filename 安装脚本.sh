#!/bin/bash
# ============================================================
#  建筑导入器 - 安装脚本 (Linux/macOS)
#  功能：检查 Go 环境、拉取依赖、编译程序
# ============================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  建筑导入器 - 安装脚本${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# 检查 Go 是否安装
if ! command -v go &> /dev/null; then
    echo -e "${RED}[错误] 未检测到 Go 环境，请先安装 Go 1.20 或以上版本${NC}"
    echo "下载地址：https://go.dev/dl/"
    exit 1
fi

GO_VERSION=$(go version | awk '{print $3}')
echo -e "${GREEN}[信息]${NC} Go 版本：${GO_VERSION}"
echo ""

# 检查是否已编译
if [ -f "./neomega-importer" ]; then
    echo -e "${GREEN}[信息]${NC} 程序已存在，跳过编译"
else
    echo -e "${GREEN}[信息]${NC} 正在编译程序..."
    go build -o neomega-importer .
    if [ $? -ne 0 ]; then
        echo -e "${RED}[错误] 编译失败，请检查上方错误信息${NC}"
        exit 1
    fi
    echo -e "${GREEN}[成功]${NC} 编译完成：neomega-importer"
fi

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  安装完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}下一步：${NC}"
echo "  ./启动脚本.sh"
echo ""
