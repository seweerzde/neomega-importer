# ============================================================
#  建筑导入器 - 控制面板脚本
#  功能：管理验证服务器、账号、查看状态
# ============================================================

set SCRIPT_DIR=%~dp0
cd /d "%SCRIPT_DIR%"

set AUTH_SERVER_URL=http://localhost:8080
set BINARY=neomega-importer.exe

:MENU
cls
echo ========================================
echo   建筑导入器 - 控制面板
echo ========================================
echo.
echo   1. 启动验证服务器
echo   2. 查看服务器状态
echo   3. 添加账号
echo   4. 删除账号
echo   5. 列出所有账号
echo   6. 启动导入器
echo   7. 退出
echo.
set /p choice="请选择操作 (1-7): "

if "%choice%"=="1" goto START_AUTH
if "%choice%"=="2" goto SHOW_STATUS
if "%choice%"=="3" goto ADD_ACCOUNT
if "%choice%"=="4" goto REMOVE_ACCOUNT
if "%choice%"=="5" goto LIST_ACCOUNTS
if "%choice%"=="6" goto START_IMPORTER
if "%choice%"=="7" exit

echo [错误] 无效选项，请重新选择
timeout /t 2 >nul
goto MENU

:START_AUTH
echo.
echo 启动验证服务器...
echo 按 Ctrl+C 停止
echo.
start "验证服务器" cmd /k "python -m http.server 8080"
echo [提示] 验证服务器已启动，访问 http://localhost:8080/api/status
timeout /t 2 >nul
goto MENU

:SHOW_STATUS
echo.
echo 获取服务器状态...
curl -s "%AUTH_SERVER_URL%/api/status" 2>nul
if %errorlevel% neq 0 (
    echo [错误] 无法连接到验证服务器
)
echo.
timeout /t 2 >nul
goto MENU

:ADD_ACCOUNT
echo.
set /p username="请输入要添加的账号名：
curl -X POST -H "Content-Type: application/json" -d "{\"username\":\"%username%\"}" "%AUTH_SERVER_URL%/api/accounts/add" 2>nul
echo.
timeout /t 2 >nul
goto MENU

:REMOVE_ACCOUNT
echo.
set /p username="请输入要删除的账号名：
curl -X DELETE "%AUTH_SERVER_URL%/api/accounts/remove?username=%username%" 2>nul
echo.
timeout /t 2 >nul
goto MENU

:LIST_ACCOUNTS
echo.
echo 列出所有账号...
curl -s "%AUTH_SERVER_URL%/api/accounts" 2>nul
if %errorlevel% neq 0 (
    echo [错误] 无法连接到验证服务器
)
echo.
timeout /t 2 >nul
goto MENU

:START_IMPORTER
echo.
call "%SCRIPT_DIR%启动脚本.bat"
goto MENU
