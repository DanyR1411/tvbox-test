# Modificar el backup del TVBox desde Linux

Estos scripts trabajan sobre el volcado bit-a-bit que hizo el **multitool de RK322x**
y asumen que el backup está en `/media/dany/MULTITOOL`.

## Qué hacen

| Script | Función |
|---|---|
| `01_preparar.sh` | Descomprime el `.xz`/`.gz`, copia el dump a `backup_mod.img`, mapea el loop, extrae `super.img` y `vbmeta.img`, desempaqueta las particiones (`lpunpack`), las monta y lista el bloatware encontrado. |
| `02_reconstruir.sh` | Desmonta, pasa `e2fsck`, sobrescribe los extents modificados dentro de `super.img` (sin `lpmake`), parchea `vbmeta` si detecta verity, inyecta todo en `backup_mod.img` y cierra el loop. |

## Uso

Copia la carpeta `linux/` a la laptop (o al propio `/media/dany/MULTITOOL`) y:

```bash
cd /media/dany/MULTITOOL/linux      # o donde la hayas copiado
bash 01_preparar.sh
```

Si hay varios `.xz` en la carpeta (por ejemplo el de Armbian), indica cuál es el del TVBox:

```bash
SRC_IMG=/media/dany/MULTITOOL/mi_backup.img.xz bash 01_preparar.sh
```

Si no detecta automáticamente la partición `super`, se te indicará el número; vuelve a correr:

```bash
SUPER_DEV=/dev/loop0p12 VBMETA_DEV=/dev/loop0p4 bash 01_preparar.sh
```

Después de que el script 1 termine:

1. Revisa `work_tvbox/bloatware_candidates.txt`.
2. Borra lo que quieras, p. ej.:
   ```bash
   sudo rm -rf /media/dany/MULTITOOL/work_tvbox/mnt/odm/bundled_uninstall_back-app/Netflix
   sudo rm -rf /media/dany/MULTITOOL/work_tvbox/mnt/system/priv-app/DeviceTest
   ```
   **No borres `com.hx.mboxlauncher`** (es el launcher del box).
3. Ejecuta el script 2 (usa las mismas variables si las necesitaste):
   ```bash
   bash 02_reconstruir.sh
   ```

El resultado es `/media/dany/MULTITOOL/work_tvbox/backup_mod.img`.
Grábalo a una SD con el mismo multitool y restaura el TVBox desde la SD.

## Archivos generados

```
/media/dany/MULTITOOL/
├── work_tvbox/
│   ├── backup.img              # descomprimido original (NO se toca)
│   ├── backup_mod.img          # ← imagen final a flashear
│   ├── gpt.txt                 # tabla de particiones
│   ├── super.img               # super modificado
│   ├── vbmeta.img              # vbmeta original
│   ├── vbmeta_new.img          # vbmeta parcheado (si aplica)
│   ├── super_layout.txt        # extents exactos (lo usa el script 2)
│   ├── super_layout.json
│   ├── verity_check.txt        # resultado del grep a fstab
│   ├── bloatware_candidates.txt
│   ├── parts/                  # *.img y *.raw de system/product/odm/vendor
│   └── mnt/                    # puntos de montaje
└── tvbox-tools/                # lpdumps, lpunpack, lpmake, simg2img, img2simg, avbtool.py
```

## Advertencias

- Trabaja siempre sobre `backup_mod.img`; el `.xz` original y `backup.img` quedan intactos.
- Si `verity_check.txt` tiene contenido, el script 2 parchea `vbmeta`. Si el box no arranca, restaura `vbmeta.img` original y vuelve a flashear.
- No cambies los tamaños de los `.raw`: el script 2 comprueba que quepan en su extent antes de escribir.
- El usuario que ejecuta los scripts necesita `sudo`.
