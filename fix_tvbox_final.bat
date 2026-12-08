@echo off
:: ============================================================
::  fix_tvbox_final.bat
::  Estrategia: root UNA VEZ, luego solo reconectar con connect
::  sin matar el servidor local entre comandos
:: ============================================================
set ADB=C:\Users\Dany\AppData\Local\Android\Sdk\platform-tools\adb.exe
set DEV=192.168.0.105:5555

echo.
echo =============================================
echo   CORRECCIONES TVBOX H20 - ESTRATEGIA FINAL
echo =============================================
echo.

:: Paso 0 - Iniciar servidor limpio y conectar
%ADB% kill-server
timeout /t 2 /nobreak >nul
%ADB% start-server
timeout /t 1 /nobreak >nul
%ADB% connect %DEV%
timeout /t 2 /nobreak >nul

:: Paso 1 - Activar ROOT una sola vez
echo [ROOT] Activando modo root...
%ADB% -s %DEV% root
:: El TVBox reinicia adbd internamente, esperar que vuelva
timeout /t 6 /nobreak >nul
:: Reconectar SIN matar el servidor local
%ADB% connect %DEV%
timeout /t 3 /nobreak >nul
echo [ROOT] Listo.

echo.
echo [1/4] Reiniciando KeyMaster...
%ADB% -s %DEV% shell stop keymaster-3-0
timeout /t 2 /nobreak >nul
%ADB% -s %DEV% shell start keymaster-3-0
echo [1/4] KeyMaster OK

echo.
echo [2/4] Limpiando cache Chrome...
%ADB% -s %DEV% shell am force-stop com.android.chrome
timeout /t 2 /nobreak >nul
%ADB% -s %DEV% shell pm clear com.android.chrome
echo [2/4] Chrome OK

echo.
echo [3/4] Limpiando cache GMS...
%ADB% -s %DEV% shell am force-stop com.google.android.gms
timeout /t 2 /nobreak >nul
%ADB% -s %DEV% shell pm clear com.google.android.gms
timeout /t 1 /nobreak >nul
%ADB% -s %DEV% shell am force-stop com.google.android.googlequicksearchbox
timeout /t 2 /nobreak >nul
%ADB% -s %DEV% shell pm clear com.google.android.googlequicksearchbox
echo [3/4] GMS y Google OK

echo.
echo [4/4] Trim caches del sistema...
%ADB% -s %DEV% shell cmd package trim-caches 1073741824
%ADB% -s %DEV% shell sync
echo [4/4] Trim OK

echo.
echo =============================================
echo   VERIFICACION FINAL
echo =============================================
echo.
echo -- Espacio en disco:
%ADB% -s %DEV% shell df -h

echo.
echo -- Memoria RAM:
%ADB% -s %DEV% shell cat /proc/meminfo

echo.
echo -- Temperatura SoC:
%ADB% -s %DEV% shell cat /sys/class/thermal/thermal_zone0/temp

echo.
echo -- Top procesos CPU:
%ADB% -s %DEV% shell top -n 1 -d 1 -m 8

echo.
echo =============================================
echo   TODAS LAS CORRECCIONES COMPLETADAS
echo =============================================
