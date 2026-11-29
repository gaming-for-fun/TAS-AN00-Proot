@echo off
chcp 65001 >nul 2>&1
setlocal enabledelayedexpansion
title TAS-AN00 现场清理（CVE-2026-43499 试验后）
cd /d "%~dp0"

set "ADB=C:\Users\FanXing_Starry\Desktop\code\android_dynamic_tools\platform-tools\adb.exe"
if not exist "%ADB%" set "ADB=adb"
set "DEV=GCL5T20427004230"
set "A=%ADB% -s %DEV%"

echo ============================================================
echo   TAS-AN00 清理脚本
echo   - 必须在 root 还活着的时候跑（Magisk 会话内 / 提权窗口内）
echo   - 已经重启过就删不掉 /data/adb，需重跑提权
echo ============================================================
echo.

echo [0] 设备状态
%A% get-state 2>nul || ( echo [!] 设备不可达 & goto :end )
for /f "delims=" %%s in ('%A% shell getprop ro.product.model 2^>nul') do set "MODEL=%%s"
echo     型号: !MODEL!  (应为 TAS-AN00)
echo.

echo [1] 探测当前是否有 root 通道
set "HAS_ROOT=0"
%A% shell "if [ -x /data/local/tmp/hu ]; then /data/local/tmp/hu -c 'id' 2>/dev/null | grep -q uid=0 && echo ROOT_OK; else command -v su >/dev/null 2>&1 && su -c id 2>/dev/null | grep -q uid=0 && echo ROOT_OK; fi" > "%TEMP%\tas_root.txt" 2>nul
findstr /C:"ROOT_OK" "%TEMP%\tas_root.txt" >nul 2>&1 && set "HAS_ROOT=1"
if "!HAS_ROOT!"=="1" ( echo     [ok] 有 root 通道 ) else ( echo     [!!] 没有 root 通道 —— /data/adb 将无法删除，只能清 /data/local/tmp )
echo.

echo [2] 列出将被删除的东西（只列，不删）
%A% shell "echo '--- /data/adb ---'; ls -la /data/adb 2>/dev/null; echo '--- /data/local/tmp ---'; ls -la /data/local/tmp 2>/dev/null" 2>nul
echo.

echo [3] 删除 Magisk 磁盘残留（需 root）
if "!HAS_ROOT!"=="1" (
  %A% shell "if [ -x /data/local/tmp/hu ]; then H=/data/local/tmp/hu; else H=su -c; fi; $H 'rm -rf /data/adb/magisk /data/adb/modules /data/adb/post-fs-data.d /data/adb/service.d /data/adb/magisk.db; ls -la /data/adb' 2>&1"
) else (
  echo     跳过（无 root）
)
echo.

echo [4] 卸载管理器（官方 com.topjohnwu.magisk / Delta io.github.huskydg.magisk）
%A% uninstall com.topjohnwu.magisk 2>nul
%A% uninstall io.github.huskydg.magisk 2>nul
echo     已尝试卸载
echo.

echo [5] 删除 /data/local/tmp 下的试验产物
%A% shell "rm -rf /data/local/tmp/cve.so /data/local/tmp/cve-exp64 /data/local/tmp/hu /data/local/tmp/magisk-adb /data/local/tmp/gl_loader /data/local/tmp/gl_preload.so /data/local/tmp/lio_su_bin /data/local/tmp/esc.out /data/local/tmp/lio_root_proof.txt /data/local/tmp/repro_module.zip /data/local/tmp/grant.sh /data/local/tmp/setup.sh" 2>nul
echo     已清理
echo.

echo [6] 校验结果
%A% shell "echo '--- /data/adb ---'; ls -la /data/adb 2>/dev/null; echo '--- /data/local/tmp ---'; ls -la /data/local/tmp 2>/dev/null" 2>nul
echo.

echo ============================================================
echo   以上完成。内核态残留（panic_on_oops=0 / sig_enforce=0 /
echo   假 policydb 指针 / Magisk tmpfs）都要重启才消失。
echo ============================================================
choice /c YN /m "现在重启设备以清空内核态? (Y=重启 / N=稍后)"
if errorlevel 2 goto :end
echo [7] 重启中...
%A% reboot
timeout /t 8 >nul
echo     等待开机完成...
:waitboot
timeout /t 10 >nul
for /f "delims=" %%b in ('%A% shell getprop sys.boot_completed 2^>nul') do set "BC=%%b"
if not "!BC!"=="1" goto :waitboot
echo     [ok] 已开机
%A% shell "getenforce; ls /data/adb 2>/dev/null; ls -d /debug_ramdisk 2>/dev/null"

:end
echo.
pause
endlocal
