# TVBox ADB Tools — README

## Requisitos previos

| Requisito | Estado |
|-----------|--------|
| Windows 10/11 | ✅ |
| Android Platform-Tools (ADB) | Instalar si no existe |
| TVBox con Android 5+ | ✅ |
| Red WiFi compartida (PC y TVBox en la misma red) | ✅ |

---

## 1. Instalar ADB (si no lo tienes)

### Opción A — Android CLI (recomendado)
```powershell
curl.exe -fsSL https://dl.google.com/android/cli/latest/windows_x86_64/install.cmd -o "$env:TEMP\i.cmd"
cmd /c "$env:TEMP\i.cmd"
```

### Opción B — Platform-Tools standalone
Descarga desde: https://developer.android.com/tools/releases/platform-tools  
Extrae y agrega la carpeta al `PATH`.

---

## 2. Activar Depuración ADB en el TVBox

1. Ve a **Ajustes** → **Acerca del dispositivo** → **Información de compilación**  
2. Pulsa **7 veces** sobre **Número de compilación** → aparece "Opciones de desarrollador"  
3. Ve a **Opciones de desarrollador** → activa **Depuración ADB** (o "ADB sobre red/WiFi")  
4. Anota la **IP** del TVBox: **Ajustes → WiFi → (tu red) → Detalles**

---

## 3. Conectar

### Conexión directa WiFi (TVBox con ADB sobre red activado)
```powershell
# Con el script incluido:
.\conectar_tvbox.ps1 -IP 192.168.1.XXX

# O manualmente:
adb connect 192.168.1.XXX:5555
adb devices
```

### Conexión por USB primero (si WiFi ADB no está disponible)
```powershell
# 1. Conecta el TVBox al PC por USB
adb devices                    # confirma que aparece el dispositivo
adb tcpip 5555                 # activa el modo TCP/IP en el TVBox
# 2. Desconecta el USB
# 3. Conecta por WiFi
adb connect 192.168.1.XXX:5555
```

---

## 4. Comandos ADB útiles para TVBox

```bash
# Listar dispositivos
adb devices -l

# Shell interactivo
adb shell

# Ver apps instaladas
adb shell pm list packages

# Instalar APK
adb install mi_app.apk

# Desinstalar app
adb uninstall com.paquete.app

# Captura de pantalla
adb exec-out screencap -p > screenshot.png

# Logs en tiempo real
adb logcat

# Info del dispositivo
adb shell getprop ro.product.model
adb shell getprop ro.build.version.release

# Reiniciar ADB server
adb kill-server
adb start-server

# Desconectar
adb disconnect 192.168.1.XXX:5555
```

---

## 5. Solución de problemas

| Problema | Solución |
|----------|----------|
| `Connection refused` | Verifica que ADB esté activado en el TVBox |
| `Unauthorized` | Acepta el aviso de depuración en la pantalla del TVBox |
| `offline` | `adb kill-server` → `adb start-server` → reconectar |
| Firewall bloquea | Abre el puerto 5555 TCP en Windows Firewall |
| No aparece el dispositivo | Verifica que ambos estén en la misma red |

---

## Archivos en este proyecto

| Archivo | Descripción |
|---------|-------------|
| `conectar_tvbox.ps1` | Script principal de conexión (PowerShell) |
| `conectar_tvbox.bat` | Atajo para ejecutar desde el Explorador |
| `README.md` | Esta guía |
