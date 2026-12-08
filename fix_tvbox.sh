#!/system/bin/sh
# fix_tvbox.sh - Ejecutar directamente en el TVBox
# Todas las correcciones en una sola sesion de shell

echo "============================================="
echo "  CORRECCIONES TVBox H20"
echo "============================================="
echo ""

echo "[1/4] Reiniciando KeyMaster..."
stop keymaster-3-0
sleep 2
start keymaster-3-0
echo "      OK - KeyMaster reiniciado"
echo ""

echo "[2/4] Limpiando cache Chrome..."
am force-stop com.android.chrome
sleep 1
pm clear com.android.chrome
echo "      OK - Chrome limpiado"
echo ""

echo "[3/4] Limpiando cache GMS y Google..."
am force-stop com.google.android.gms
sleep 1
pm clear com.google.android.gms
am force-stop com.google.android.googlequicksearchbox
sleep 1
pm clear com.google.android.googlequicksearchbox
echo "      OK - GMS y Google limpiados"
echo ""

echo "[4/4] Liberando caches del sistema..."
cmd package trim-caches 1073741824
sync
echo "      OK - Caches liberados"
echo ""

echo "============================================="
echo "  VERIFICACION FINAL"
echo "============================================="
echo ""
echo "-- Espacio en disco:"
df -h | grep -vE "tmpfs|none"
echo ""
echo "-- RAM:"
cat /proc/meminfo | head -4
echo ""
echo "-- Temperatura SoC (miliCelsius):"
cat /sys/class/thermal/thermal_zone0/temp
echo ""
echo "-- CPU top 6 procesos:"
top -n 1 -d 1 -m 6 2>/dev/null | tail -7
echo ""
echo "============================================="
echo "  COMPLETADO"
echo "============================================="
