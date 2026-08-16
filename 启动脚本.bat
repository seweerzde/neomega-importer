@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

:: ============================================================
::  建筑导入器 - 启动脚本 (Windows)
::  功能：检查程序、读取配置、启动导入器
:: ============================================================

set SCRIPT_DIR=%~dp0
cd /d "%SCRIPT_DIR%"

set CONFIG_FILE=config.conf
set BINARY=neomega-importer.exe

:: 检查程序是否存在
if not exist "%BINARY%" (
    echo [提示] 未检测到程序文件，先执行安装...
    call "%SCRIPT_DIR%安装脚本.bat"
    if not exist "%BINARY%" (
        echo [错误] 安装失败，请检查上方错误信息
        pause
        exit /b 1
    )
)

:: 读取配置文件
set SERVER_CODE=
set USER_NAME=
set USER_PASSWORD=
set USER_TOKEN=
set SERVER_PASSWORD=
set AUTH_SERVER=https://api.fastbuilder.pro

if exist "%CONFIG_FILE%" (
    echo [信息] 读取配置文件 %CONFIG_FILE% ...
    for /f "tokens=1,* delims==" %%a in ('findstr /v "^#" "%CONFIG_FILE%" 2^>nul ^| findstr /v "^$"') do (
        set "KEY=%%a"
        set "VAL=%%b"
        if "!KEY!"=="SERVER_CODE" set "SERVER_CODE=!VAL!"
        if "!KEY!"=="USER_NAME" set "USER_NAME=!VAL!"
        if "!KEY!"=="USER_PASSWORD" set "USER_PASSWORD=!VAL!"
        if "!KEY!"=="USER_TOKEN" set "USER_TOKEN=!VAL!"
        if "!KEY!"=="SERVER_PASSWORD" set "SERVER_PASSWORD=!VAL!"
        if "!KEY!"=="AUTH_SERVER" set "AUTH_SERVER=!VAL!"
    )
)

:: 显示启动信息
echo.
echo ========================================
echo   建筑导入器启动向导
echo ========================================
echo.

if "%SERVER_CODE%"=="" (
    set /p SERVER_CODE="请输入租赁服代码（数字，在租赁服面板可查看）: "
    if "%SERVER_CODE%"=="" (
        echo [错误] 租赁服代码不能为空
        pause
        exit /b 1
    )
)

if "%SERVER_PASSWORD%"=="" (
    set /p SERVER_PASSWORD="请输入租赁服密码（无密码直接回车）: "
)

if "%USER_TOKEN%"=="" and "%USER_NAME%"=="" (
    echo.
    echo 请选择登录方式:
    echo   1) 网易账号密码登录（推荐）
    echo   2) 账号令牌登录
    set /p LOGIN_TYPE="请选择 (1/2，回车默认 1): "
    if "%LOGIN_TYPE%"=="2" (
        set /p USER_TOKEN="请输入账号令牌: "
    ) else (
        set /p USER_NAME="请输入网易账号（游戏账号）: "
        set /p USER_PASSWORD="请输入密码: "
        echo 说明：若账号需要短信认证，请按提示完成后再重试
    )
)

:: 显示启动参数
echo.
echo ========================================
echo   启动参数确认
echo ========================================
echo   认证服务器：%AUTH_SERVER%
echo   租赁服代码：%SERVER_CODE%
if defined SERVER_PASSWORD echo   租赁服密码：(已设置)
if not defined SERVER_PASSWORD echo   租赁服密码：(无)
if defined USER_TOKEN echo   登录方式：令牌登录
if defined USER_NAME echo   登录方式：账号密码（账号：%USER_NAME%）
echo.
echo ========================================
echo   正在启动，首次连接可能需要数十秒...
echo ========================================
echo.

:: 组装启动参数
set ARGS=-auth-server "%AUTH_SERVER%" -server "%SERVER_CODE%"
if defined SERVER_PASSWORD set ARGS=%ARGS% -server-password "%SERVER_PASSWORD%"
if defined USER_TOKEN set ARGS=%ARGS% -user-token "%USER_TOKEN%" -save-token
if defined USER_NAME set ARGS=%ARGS% -user-name "%USER_NAME%" -user-password "%USER_PASSWORD%" -save-token

"%BINARY%" %ARGS%
pause
