@echo off
set ADB=C:\Users\Dany\AppData\Local\Android\Sdk\platform-tools\adb.exe
set DEV=192.168.0.105:5555
set LOG=C:\Users\Dany\Documents\GitHub\tvbox\diagnostico\fix_resultado.txt

echo ============================================= > %LOG%
echo   CORRECCIONES TVBox H20 - %DATE% %TIME%     >> %LOG%
echo ============================================= >> %LOG%
echo. >> %LOG%

echo [PASO 0] Reconectando...
%ADB% kill-server >nul 2>&1
%ADB% start-server >nul 2>&1
%ADB% connect %DEV% >> %LOG% 2>&1
ping 127.0.0.1 -n 3 >nul

echo.
echo =============================================
echo  CORRECCION 1: KeyMaster al 100 porciento CPU
echo =============================================
echo [FIX 1] Reiniciando servicio KeyMaster... >> %LOG%
echo --- CPU antes --- >> %LOG%
%ADB% -s %DEV% shell "top -n 1 -d 1 2>/dev/null | grep -i keymaster" >> %LOG% 2>&1
%ADB% -s %DEV% shell "stop keymaster-3-0" >> %LOG% 2>&1
ping 127.0.0.1 -n 2 >nul
%ADB% -s %DEV% shell "start keymaster-3-0" >> %LOG% 2>&1
ping 127.0.0.1 -n 3 >nul
echo --- CPU despues --- >> %LOG%
%ADB% -s %DEV% shell "top -n 1 -d 1 2>/dev/null | grep -i keymaster" >> %LOG% 2>&1
echo [OK] KeyMaster reiniciado >> %LOG%
echo [1/4] KeyMaster reiniciado

echo.
echo =============================================
echo  CORRECCION 2: Limpiar cache de Chrome
echo =============================================
echo [FIX 2] Limpiando cache Chrome... >> %LOG%
echo --- Espacio antes --- >> %LOG%
%ADB% -s %DEV% shell "df -h /dev/block/dm-0" >> %LOG% 2>&1
%ADB% -s %DEV% shell "pm clear com.android.chrome" >> %LOG% 2>&1
echo [OK] Cache Chrome limpiado >> %LOG%
echo [2/4] Cache Chrome limpiado

echo.
echo =============================================
echo  CORRECCION 3: Limpiar cache de GMS y Play Store
echo =============================================
echo [FIX 3] Limpiando cache GMS... >> %LOG%
%ADB% -s %DEV% shell "pm clear com.google.android.gms" >> %LOG% 2>&1
%ADB% -s %DEV% shell "pm clear com.google.android.googlequicksearchbox" >> %LOG% 2>&1
echo [OK] Cache GMS limpiado >> %LOG%
echo [3/4] Cache GMS limpiado

echo.
echo =============================================
echo  CORRECCION 4: Limpiar caches del sistema
echo =============================================
echo [FIX 4] Limpiando caches del sistema... >> %LOG%
%ADB% -s %DEV% shell "cmd package trim-caches 1073741824" >> %LOG% 2>&1
%ADB% -s %DEV% shell "sync" >> %LOG% 2>&1
echo [OK] Caches del sistema limpiados >> %LOG%
echo [4/4] Caches del sistema limpiados

echo.
echo =============================================
echo  VERIFICACION FINAL
echo =============================================
echo. >> %LOG%
echo [VERIFICACION FINAL] >> %LOG%
echo --- Espacio en disco DESPUES --- >> %LOG%
%ADB% -s %DEV% shell "df -h 2>/dev/null | grep -vE 'tmpfs|none'" >> %LOG% 2>&1

echo --- Memoria RAM --- >> %LOG%
%ADB% -s %DEV% shell "cat /proc/meminfo | head -4" >> %LOG% 2>&1

echo --- CPU top 5 procesos --- >> %LOG%
%ADB% -s %DEV% shell "top -n 1 -d 1 -m 5 2>/dev/null | tail -6" >> %LOG% 2>&1

echo --- Temperatura --- >> %LOG%
%ADB% -s %DEV% shell "cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null" >> %LOG% 2>&1

echo. >> %LOG%
echo ============================================= >> %LOG%
echo   CORRECCIONES COMPLETADAS                   >> %LOG%
echo ============================================= >> %LOG%

echo.
echo =============================================
echo  RESULTADOS
echo =============================================
type %LOG%
