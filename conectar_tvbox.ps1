# ============================================================
#  conectar_tvbox.ps1
#  Conecta por ADB a un TVBox Android vía WiFi (ADB over TCP/IP)
# ============================================================

param(
    [string]$IP   = "",       # IP del TVBox (ej: 192.168.1.100)
    [int]   $Port = 5555      # Puerto ADB (default 5555)
)

# ---- Colores helper ----------------------------------------
function Info  { param($m) Write-Host "[INFO]  $m" -ForegroundColor Cyan }
function OK    { param($m) Write-Host "[OK]    $m" -ForegroundColor Green }
function Warn  { param($m) Write-Host "[WARN]  $m" -ForegroundColor Yellow }
function Err   { param($m) Write-Host "[ERROR] $m" -ForegroundColor Red }

# ---- Verificar ADB -----------------------------------------
if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
    Err "ADB no encontrado en el PATH."
    Err "Instala Android Platform-Tools o el Android CLI:"
    Err "  https://developer.android.com/tools/releases/platform-tools"
    exit 1
}

$adbVersion = adb version 2>&1 | Select-Object -First 1
OK "ADB encontrado: $adbVersion"

# ---- Pedir IP si no fue proporcionada ----------------------
if (-not $IP) {
    $IP = Read-Host "Ingresa la IP del TVBox (ej: 192.168.1.100)"
}
if (-not $IP) { Err "IP requerida."; exit 1 }

# ---- Iniciar servidor ADB ----------------------------------
Info "Iniciando servidor ADB..."
adb start-server | Out-Null

# ---- Intentar conexión TCP/IP ------------------------------
Info "Conectando a ${IP}:${Port}..."
$result = adb connect "${IP}:${Port}" 2>&1
Write-Host $result

if ($result -match "connected to") {
    OK "Conexión establecida con ${IP}:${Port}"
} elseif ($result -match "already connected") {
    OK "Ya estaba conectado a ${IP}:${Port}"
} else {
    Warn "La conexión directa falló. Intentando configurar el modo tcpip..."
    Warn ""
    Warn "PASOS MANUALES (si el TVBox NO tiene depuración WiFi activada):"
    Warn "  1. Conecta el TVBox por USB a este PC"
    Warn "  2. Ejecuta:  adb tcpip 5555"
    Warn "  3. Desconecta el USB"
    Warn "  4. Vuelve a correr este script con la IP del TVBox"
    Warn ""
    Warn "O en el TVBox ve a: Ajustes > Opciones de desarrollador > Depuración WiFi/ADB"
    exit 1
}

# ---- Listar dispositivos conectados ------------------------
Info "Dispositivos ADB conectados:"
adb devices -l

# ---- Info básica del dispositivo ---------------------------
Info "Información del TVBox:"
$model   = adb -s "${IP}:${Port}" shell getprop ro.product.model 2>&1
$brand   = adb -s "${IP}:${Port}" shell getprop ro.product.brand 2>&1
$android = adb -s "${IP}:${Port}" shell getprop ro.build.version.release 2>&1
$sdk     = adb -s "${IP}:${Port}" shell getprop ro.build.version.sdk 2>&1

Write-Host ""
Write-Host "  Marca   : $brand" -ForegroundColor White
Write-Host "  Modelo  : $model" -ForegroundColor White
Write-Host "  Android : $android (SDK $sdk)" -ForegroundColor White
Write-Host ""
OK "¡Listo! Puedes usar ADB normalmente con:  adb -s ${IP}:${Port} <comando>"
