@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

:: ============================================================
::  建筑导入器 - 安装脚本 (Windows)
::  功能：检查 Go 环境、拉取依赖、编译程序
:: ============================================================

echo.
echo ========================================
echo   建筑导入器 - Windows 安装脚本
echo ========================================
echo.

:: 检查 Go 是否安装
where go >nul 2>&1
if %errorlevel% neq 0 (
    echo [错误] 未检测到 Go 环境，请先安装 Go 1.20 或以上版本
    echo 下载地址：https://go.dev/dl/
    pause
    exit /b 1
)

for /f "tokens=2" %%i in ('go version') do set GO_VERSION=%%i
echo [信息] Go 版本：!GO_VERSION!
echo.

:: 检查是否已编译
if exist "neomega-importer.exe" (
    echo [信息] 程序已存在，跳过编译
) else (
    echo [信息] 正在编译程序...
    go build -o neomega-importer.exe .
    if %errorlevel% neq 0 (
        echo [错误] 编译失败，请检查上方错误信息
        pause
        exit /b 1
    )
    echo [成功] 编译完成：neomega-importer.exe
)

echo.
echo ========================================
echo   安装完成！
echo ========================================
echo.
echo 下一步：
echo   双击运行 启动脚本.bat 启动程序
echo.
pause
