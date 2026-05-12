@echo off
chcp 65001 >nul
echo ========================================
echo   物流信息服务系统 - 防火墙配置工具
echo ========================================
echo.

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [错误] 需要管理员权限！
    echo 请右键点击此文件，选择"以管理员身份运行"
    echo.
    pause
    exit /b 1
)

echo [步骤1/3] 正在添加入站规则 (端口8081)...
netsh advfirewall firewall delete rule name="Logistics Service" >nul 2>&1
netsh advfirewall firewall add rule name="Logistics Service" dir=in action=allow protocol=tcp localport=8081 >nul
if %errorLevel% equ 0 (
    echo   ✅ 入站规则添加成功 (允许外部连接到8081端口)
) else (
    echo   ❌ 入站规则添加失败
)

echo.
echo [步骤2/3] 正在添加出站规则...
netsh advfirewall firewall delete rule name="Logistics Service Out" >nul 2>&1
netsh advfirewall firewall add rule name="Logistics Service Out" dir=out action=allow protocol=tcp localport=8081 >nul
if %errorLevel% equ 0 (
    echo   ✅ 出站规则添加成功
) else (
    echo   ❌ 出站规则添加失败
)

echo.
echo [步骤3/3] 检查Java进程是否在运行...
netstat -ano | findstr ":8081" | findstr "LISTENING" >nul 2>&1
if %errorLevel% equ 0 (
    for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":8081" ^| findstr "LISTENING"') do set PID=%%a
    echo   ✅ 后端服务正在运行 (PID: %PID%)
) else (
    echo   ⚠️  未检测到8081端口监听，请先启动后端服务
)

echo.
echo ========================================
echo   配置完成！
echo ========================================
echo.
echo 现在你可以使用以下方式连接后端:
echo.
echo   📱 Android Studio AVD模拟器 → http://10.0.2.2:8081
echo   🔌 真机USB数据线          → http://192.168.137.1:8081  
echo   📶 真机WiFi同网段         → http://10.18.45.30:8081
echo.
echo 提示: App会自动检测并选择最佳地址
echo.
pause
