@echo off
setlocal
chcp 65001 >nul

echo ==========================================
echo XX网盘捆绑彻底清理：智能看图 + 智能播放器
echo ==========================================
echo.
echo 本脚本假设两个组件的注册表和程序文件【全部存在】，按最坏情况清理：
echo   · 全部已知注册点 + 深度扫描"打开方式"等残留引用
echo   · 智能看图程序文件夹、VastPlayer 播放内核、播放器启动器
echo 注意：清理完成后请【不要立刻打开XX网盘】，否则它会把组件重新注册回来。
echo.

:: ===== 读取网盘安装目录 =====
:: 自动检测失败时，可去掉下一行开头的 rem 并填入实际安装路径
:: rem set "INSTALL_DIR=C:\Netdisk"
set "INSTALL_DIR="
for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Baidu\BaiduYunGuanjia" /v installDir 2^>nul ^| findstr /i "installDir"') do set "INSTALL_DIR=%%b"
if not defined INSTALL_DIR (
    echo   [提示] 未能从注册表自动检测到网盘安装目录（可能网盘未安装或已卸载干净）。
    echo   如需继续，请用记事本编辑本脚本，按上方注释填入实际路径后重新运行。
    echo.
    pause
    exit /b 1
)
echo 网盘安装目录: %INSTALL_DIR%
echo.

set "VIEWER_DIR=%INSTALL_DIR%\module\ImageViewer"
set "VAST_DIR=%INSTALL_DIR%\module\VastPlayer"
set "PLAYER_EXE=%INSTALL_DIR%\module\BrowserEngine\BaiduNetdiskPlayerLaunch.exe"

:: ===== [1/8] 结束进程 =====
echo [1/8] 结束相关进程
if exist "%VIEWER_DIR%" for %%f in ("%VIEWER_DIR%\*.exe") do taskkill /f /im "%%~nxf" >nul 2>&1
if exist "%PLAYER_EXE%" taskkill /f /im "BaiduNetdiskPlayerLaunch.exe" >nul 2>&1
echo     完成。
echo.

:: ===== [2/8] 智能看图注册项 =====
echo [2/8] 删除智能看图注册项
reg delete "HKCU\Software\Classes\BaiduNetdiskImageViewerAssociations" /f >nul 2>&1 && (echo     √ 文件关联 ProgID) || (echo     - ProgID 不存在)
reg delete "HKCU\Software\Baidu\BaiduNetdiskImageViewer" /f >nul 2>&1 && (echo     √ 设置键) || (echo     - 设置键不存在)
reg delete "HKCU\Software\RegisteredApplications" /v "BaiduNetdiskImageViewer" /f >nul 2>&1 && (echo     √ 默认应用注册) || (echo     - 默认应用注册不存在)
reg delete "HKLM\SOFTWARE\Classes\BaiduNetdiskImageViewerAssociations" /f >nul 2>&1 && (echo     √ HKLM ProgID) || (echo     - HKLM ProgID 不存在或需要管理员)
echo.

:: ===== [3/8] 智能播放器注册项 =====
echo [3/8] 删除智能播放器注册项
reg delete "HKCU\Software\Classes\BaiduNetdiskPlayerAssociations" /f >nul 2>&1 && (echo     √ 文件关联 ProgID) || (echo     - ProgID 不存在)
reg delete "HKCU\Software\Baidu\BaiduNetdiskPlayer" /f >nul 2>&1 && (echo     √ 设置键) || (echo     - 设置键不存在)
reg delete "HKCU\Software\RegisteredApplications" /v "BaiduNetdiskPlayer" /f >nul 2>&1 && (echo     √ 默认应用注册) || (echo     - 默认应用注册不存在)
reg delete "HKCU\Software\Classes\Applications\BaiduNetdiskPlayer.open" /f >nul 2>&1 && (echo     √ 打开方式条目 Applications) || (echo     - 打开方式条目不存在)
echo.

:: ===== [4/8] 深度扫描一：键名匹配的残留键（含各扩展名 OpenWithList） =====
echo [4/8] 深度扫描：删除键名匹配的残留键
set "SCAN_N=0"
for /f "delims=" %%k in ('reg query "HKCU\Software\Classes" /s /k /f "BaiduNetdiskPlayer" 2^>nul ^| findstr /i "HKEY_CURRENT_USER"') do (
    reg delete "%%k" /f >nul 2>&1
    set /a SCAN_N+=1
)
for /f "delims=" %%k in ('reg query "HKCU\Software\Classes" /s /k /f "BaiduNetdiskImageViewer" 2^>nul ^| findstr /i "HKEY_CURRENT_USER"') do (
    reg delete "%%k" /f >nul 2>&1
    set /a SCAN_N+=1
)
echo     共处理 %SCAN_N% 处。
echo.

:: ===== [5/8] 深度扫描二：指向播放器/看图的残留值引用 =====
echo [5/8] 深度扫描：删除指向播放器/看图的残留值
for /f "delims=" %%k in ('reg query "HKCU\Software\Classes" /s /f "BaiduNetdiskPlayerAssociations" 2^>nul ^| findstr /i "HKEY_CURRENT_USER"') do (
    for /f "tokens=1" %%v in ('reg query "%%k" 2^>nul ^| findstr /i "BaiduNetdisk"') do reg delete "%%k" /v "%%v" /f >nul 2>&1
)
for /f "delims=" %%k in ('reg query "HKCU\Software\Classes" /s /f "BaiduNetdiskImageViewerAssociations" 2^>nul ^| findstr /i "HKEY_CURRENT_USER"') do (
    for /f "tokens=1" %%v in ('reg query "%%k" 2^>nul ^| findstr /i "BaiduNetdisk"') do reg delete "%%k" /v "%%v" /f >nul 2>&1
)
for /f "tokens=1" %%v in ('reg query "HKCU\Software\RegisteredApplications" 2^>nul ^| findstr /i "BaiduNetdisk"') do reg delete "HKCU\Software\RegisteredApplications" /v "%%v" /f >nul 2>&1
echo     完成。
echo.

:: ===== [6/8] 用户文件关联缓存检查 =====
echo [6/8] 检查用户文件关联缓存 FileExts
set "FE_N=0"
for /f %%c in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts" /s /f "BaiduNetdisk" 2^>nul ^| findstr /i "HKEY_" ^| find /c /v ""') do set "FE_N=%%c"
if %FE_N% gtr 0 (
    echo     × 检测到 %FE_N% 处引用，建议用图形界面工具再跑一遍深度清理
) else (
    echo     √ 无残留
)
echo.

:: ===== [7/8] 删除程序文件 =====
echo [7/8] 删除程序文件
if exist "%VIEWER_DIR%" (
    rmdir /s /q "%VIEWER_DIR%" >nul 2>&1
    if exist "%VIEWER_DIR%" (
        echo     × 智能看图文件夹删除失败，请退出网盘后重试
    ) else (
        echo     √ 智能看图文件夹已删除
    )
) else (
    echo     - 智能看图文件夹不存在
)
if exist "%VAST_DIR%" (
    rmdir /s /q "%VAST_DIR%" >nul 2>&1
    if exist "%VAST_DIR%" (
        echo     × VastPlayer 删除失败，请退出网盘后重试
    ) else (
        echo     √ VastPlayer 播放内核已删除——网盘内置视频预览会失效
    )
) else (
    echo     - VastPlayer 不存在
)
if exist "%PLAYER_EXE%" (
    del /f /q "%PLAYER_EXE%" >nul 2>&1
    if exist "%PLAYER_EXE%" (
        echo     × 播放器启动器删除失败，请退出网盘后重试
    ) else (
        echo     √ 播放器启动器已删除
    )
) else (
    echo     - 播放器启动器不存在
)
echo.

:: ===== [8/8] 复检 =====
echo [8/8] 复检
set "BAD=0"
call :CHK "HKCU\Software\Classes\BaiduNetdiskImageViewerAssociations" "看图 ProgID"
call :CHK "HKCU\Software\Baidu\BaiduNetdiskImageViewer" "看图设置键"
call :CHKV "HKCU\Software\RegisteredApplications" "BaiduNetdiskImageViewer" "看图默认应用注册"
call :CHK "HKCU\Software\Classes\BaiduNetdiskPlayerAssociations" "播放器 ProgID"
call :CHK "HKCU\Software\Baidu\BaiduNetdiskPlayer" "播放器设置键"
call :CHKV "HKCU\Software\RegisteredApplications" "BaiduNetdiskPlayer" "播放器默认应用注册"
call :CHK "HKCU\Software\Classes\Applications\BaiduNetdiskPlayer.open" "播放器打开方式条目"
call :CHKF "%VIEWER_DIR%" "智能看图文件夹"
call :CHKF "%VAST_DIR%" "VastPlayer 播放内核"
call :CHKF "%PLAYER_EXE%" "播放器启动器"
echo.
echo 复检结论：若上方全部为 √ 即彻底清除；若仍有 ×，多为文件被占用，退出网盘后重跑即可。
echo.
echo ==========================================
echo 清理完成！
echo ==========================================
echo.
echo   1. 请【不要立刻打开XX网盘】——它会重新注册这些组件；
echo      如需继续用网盘，建议在其设置里关闭文件关联相关选项
echo   2. “打开方式”列表可能需要注销或重启电脑后才完全刷新
echo   3. 本脚本未动网盘主程序与 BrowserEngine 其余文件
echo.
echo 按任意键退出...
pause >nul
endlocal
exit /b 0

:CHK
reg query "%~1" >nul 2>&1 && (echo     × %~2 仍存在 & set /a BAD+=1) || (echo     √ %~2 已清除)
exit /b 0

:CHKV
reg query "%~1" /v "%~2" >nul 2>&1 && (echo     × %~3 仍存在 & set /a BAD+=1) || (echo     √ %~3 已清除)
exit /b 0

:CHKF
if exist "%~1" (echo     × %~2 仍存在 & set /a BAD+=1) else (echo     √ %~2 已清除)
exit /b 0
