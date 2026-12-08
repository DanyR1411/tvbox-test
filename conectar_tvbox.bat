@echo off
:: ============================================================
::  conectar_tvbox.bat  -  Wrapper CMD para conectar_tvbox.ps1
:: ============================================================
echo.
echo  === Conexion ADB al TVBox ===
echo.

:: Verificar ADB
where adb >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] ADB no encontrado. Instala Android Platform-Tools.
    echo         https://developer.android.com/tools/releases/platform-tools
    pause
    exit /b 1
)

:: Lanzar el script PowerShell
powershell -ExecutionPolicy Bypass -File "%~dp0conectar_tvbox.ps1" %*
pause
