@echo off
setlocal
chcp 65001 >nul

echo ==========================================
echo XX网盘“智能看图”功能卸载脚本（修正版）
echo ==========================================
echo.
echo 此脚本将删除XX网盘捆绑的“智能看图”软件
echo.

:: ===== 管理员权限检测（HKCR 下的项需要管理员才能删除） =====
fltmc >nul 2>&1
if errorlevel 1 (
    echo [警告] 当前未以管理员身份运行！
    echo        HKEY_CLASSES_ROOT 下的注册表项可能删除失败。
    echo        建议关闭本窗口，右键本文件选择“以管理员身份运行”。
    echo.
    echo 按任意键继续（仍会清理当前用户下的项目）...
    pause >nul
    echo.
)

:: ===== 程序目录 =====
set "imageviewer_path=%APPDATA%\baidu\BaiduNetdisk\module\ImageViewer"

:: ===== 结束看图进程（只结束该目录下实际存在的 exe，避免误杀其他同名程序） =====
echo 正在结束看图进程...
if exist "%imageviewer_path%" (
    for %%f in ("%imageviewer_path%\*.exe") do taskkill /f /im "%%~nxf" >nul 2>&1
)
echo 完成。
echo.

echo 正在删除注册表项...
echo.

echo [1/3] HKEY_CLASSES_ROOT\BaiduNetdiskImageViewerAssociations
reg delete "HKEY_CLASSES_ROOT\BaiduNetdiskImageViewerAssociations" /f >nul 2>&1 && (
    echo     √ 删除成功
) || (
    echo     × 删除失败或项目不存在
)

echo.
echo [2/3] HKEY_CURRENT_USER\Software\Baidu\BaiduNetdiskImageViewer
reg delete "HKEY_CURRENT_USER\Software\Baidu\BaiduNetdiskImageViewer" /f >nul 2>&1 && (
    echo     √ 删除成功
) || (
    echo     × 删除失败或项目不存在
)

echo.
echo [3/3] HKCU\Software\RegisteredApplications 中的 BaiduNetdiskImageViewer
reg delete "HKEY_CURRENT_USER\Software\RegisteredApplications" /v "BaiduNetdiskImageViewer" /f >nul 2>&1 && (
    echo     √ 删除成功
) || (
    echo     × 删除失败或项目不存在
)

echo.
echo 正在删除程序文件...
if exist "%imageviewer_path%" (
    echo 找到程序目录: %imageviewer_path%
    rmdir /s /q "%imageviewer_path%" >nul 2>&1
    if exist "%imageviewer_path%" (
        echo     × 程序文件删除失败，可能文件正在使用中
        echo     请关闭XX网盘后重新运行本脚本，或手动删除: %imageviewer_path%
    ) else (
        echo     √ 程序文件删除成功
    )
) else (
    echo     程序目录不存在或已被删除
)

echo.
echo ==========================================
echo 卸载完成！
echo ==========================================
echo.
echo 建议：
echo   1. 重启计算机（或注销后重新登录）使更改完全生效
echo   2. XX网盘下次运行或升级时可能自动重新下载该模块，
echo      建议在网盘设置中关闭“智能看图”相关功能
echo   3. 个别文件的“打开方式”列表中可能残留旧条目，
echo      属正常现象，系统会自动清理
echo.
echo 按任意键退出...
pause >nul
endlocal
