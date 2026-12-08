@echo off
set ADB=C:\Users\Dany\AppData\Local\Android\Sdk\platform-tools\adb.exe
set DEV=192.168.0.105:5555
set OUT=C:\Users\Dany\Documents\GitHub\tvbox\diagnostico

mkdir %OUT% 2>nul

echo [1/8] Reconectando...
%ADB% kill-server >nul 2>&1
%ADB% start-server >nul 2>&1
%ADB% connect %DEV% >nul 2>&1
timeout /t 2 /nobreak >nul

echo [2/8] Logcat - errores y crashes...
%ADB% -s %DEV% logcat -d -b main -b crash -b system --pid=0 *:E > %OUT%\logcat_errores.txt 2>&1

echo [3/8] Logcat - ANRs (App Not Responding)...
%ADB% -s %DEV% logcat -d *:V | findstr /i "ANR\|not responding\|force close\|FATAL\|crash\|exception\|OutOfMemory\|NullPointer\|ActivityManager.*killed" > %OUT%\logcat_anr.txt 2>&1

echo [4/8] dmesg - errores de kernel...
%ADB% -s %DEV% shell dmesg > %OUT%\dmesg_full.txt 2>&1

echo [5/8] Tombstones (crash dumps nativos)...
%ADB% -s %DEV% shell "ls /data/tombstones/ 2>/dev/null && cat /data/tombstones/* 2>/dev/null | head -200" > %OUT%\tombstones.txt 2>&1

echo [6/8] ANR traces...
%ADB% -s %DEV% shell "ls /data/anr/ 2>/dev/null && cat /data/anr/traces.txt 2>/dev/null | head -300" > %OUT%\anr_traces.txt 2>&1

echo [7/8] Estado del sistema (memoria, CPU, procesos)...
%ADB% -s %DEV% shell "dumpsys meminfo --unreachable 2>/dev/null | head -60" > %OUT%\meminfo.txt 2>&1
%ADB% -s %DEV% shell "cat /proc/meminfo" >> %OUT%\meminfo.txt 2>&1
%ADB% -s %DEV% shell "top -n 1 -d 1 2>/dev/null | head -30" > %OUT%\cpu_top.txt 2>&1
%ADB% -s %DEV% shell "ps -A 2>/dev/null | head -60" > %OUT%\procesos.txt 2>&1

echo [8/8] Bateria, temperatura y almacenamiento...
%ADB% -s %DEV% shell "dumpsys battery" > %OUT%\bateria.txt 2>&1
%ADB% -s %DEV% shell "cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null" > %OUT%\temperatura.txt 2>&1
%ADB% -s %DEV% shell "df -h 2>/dev/null" > %OUT%\almacenamiento.txt 2>&1
%ADB% -s %DEV% shell "dumpsys activity oom 2>/dev/null | head -40" > %OUT%\oom.txt 2>&1

echo.
echo === RESUMEN RAPIDO ===
echo.
echo -- Errores en logcat:
find /c "E/" %OUT%\logcat_errores.txt 2>nul
echo -- Lineas con ANR/crash:
find /c /v "" %OUT%\logcat_anr.txt 2>nul
echo -- Errores en dmesg:
findstr /i "error\|fail\|panic\|oops\|bug" %OUT%\dmesg_full.txt | find /c /v "" 2>nul
echo -- Tombstones encontrados:
type %OUT%\tombstones.txt | find /c "pid:"

echo.
echo Archivos guardados en: %OUT%\
dir %OUT% /B
