#!/usr/bin/env bash
# ============================================================
#  02_reconstruir.sh
#  Después de borrar el bloatware con 01_preparar.sh:
#    1) desmonta, verifica los ext4
#    2) sobrescribe los extents dentro de super.img
#       (no hace falta lpmake: se conserva el metadata original)
#    3) parchea vbmeta si hay dm-verity activo
#    4) inyecta todo en backup_mod.img
#
#  Uso:
#    bash 02_reconstruir.sh
#  Variables opcionales:
#    PATCH_VBMETA=0|1   (0 = no tocar vbmeta; 1 = desactivar verity)
# ============================================================
set -euo pipefail

IMG_DIR="${IMG_DIR:-/media/dany/MULTITOOL}"
WORK="$IMG_DIR/work_tvbox"
TOOLS="$IMG_DIR/tvbox-tools"
WORK_IMG="$WORK/backup_mod.img"
SUPER_IMG="$WORK/super.img"

# Si 01_preparar.sh exportó LOOP, se usa; si no, se busca.
LOOP="${LOOP:-$(sudo losetup -j "$WORK_IMG" | awk -F: 'NR==1{print $1}')}"
[ -n "$LOOP" ] || { echo "ERROR: $WORK_IMG no está mapeado como loop."; exit 1; }

SUPER_DEV="${SUPER_DEV:-$(lsblk -ln -o NAME,LABEL "$LOOP" | awk '$2 ~ /^super/ {print "/dev/" $1; exit}')}"
VBMETA_DEV="${VBMETA_DEV:-$(lsblk -ln -o NAME,LABEL "$LOOP" | awk '$2 ~ /^vbmeta/ {print "/dev/" $1; exit}')}"
[ -n "$SUPER_DEV" ] || { echo "ERROR: no encuentro SUPER_DEV. Pon SUPER_DEV=/dev/loop0pN"; exit 1; }

echo "LOOP=$LOOP  SUPER_DEV=$SUPER_DEV  VBMETA_DEV=${VBMETA_DEV:-(no detectada)}"

# ---------- desmontar y verificar ----------
echo
echo "=============================================="
echo " [1/5] Desmontar y verificar particiones ext4"
echo "=============================================="
for name in system product odm vendor; do
    m="$WORK/mnt/$name"
    if mountpoint -q "$m" 2>/dev/null; then
        sudo umount "$m"
    fi
    raw="$WORK/parts/$name.raw"
    [ -f "$raw" ] || continue
    echo "e2fsck -fy $name.raw"
    e2fsck -fy "$raw" || true
done

# ---------- decidir vbmeta ----------
if [ -s "$WORK/verity_check.txt" ]; then
    PATCH_VBMETA="${PATCH_VBMETA:-1}"
    echo "AVISO: fstab contiene verify/avb → se parcheará vbmeta."
else
    PATCH_VBMETA="${PATCH_VBMETA:-0}"
    echo "fstab sin verify → no se toca vbmeta (pon PATCH_VBMETA=1 si quieres forzar)."
fi

# ---------- sobrescribir extents dentro de super.img ----------
echo
echo "=============================================="
echo " [2/5] Sobrescribir extents en super.img"
echo "=============================================="
for name in system product odm vendor; do
    raw="$WORK/parts/$name.raw"
    [ -f "$raw" ] || continue

    read -r start end <<< "$(awk -v n="$name" '
        /^[A-Za-z]/ && $2 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+:$/ {
            gsub(/:$/, "", $4)
            if ($5 == n || $5 ~ "^" n "_[ab]$") { print $2, $4; exit }
        }' "$WORK/super_layout.txt")"

    [ -n "${start:-}" ] || { echo "ERROR: no hay extent para '$name' en super_layout.txt"; exit 1; }

    total_sectors=$(( end - start + 1 ))
    total_bytes=$(( total_sectors * 512 ))
    file_bytes=$(stat -c%s "$raw")
    file_sectors=$(( file_bytes / 512 ))

    echo "  $name: sectores $start..$end ($total_bytes bytes) | imagen $file_bytes bytes"
    [ "$file_bytes" -le "$total_bytes" ] || {
        echo "ERROR: $name.raw es más grande que su partición. No se puede inyectar."
        exit 1
    }

    sudo dd if="$raw" of="$SUPER_IMG" bs=512 seek="$start" conv=notrunc status=progress

    # Limpiar el resto del extent (por si había hashtree/AVB viejo)
    if [ "$file_sectors" -lt "$total_sectors" ]; then
        sudo dd if=/dev/zero of="$SUPER_IMG" bs=512 \
            seek=$(( start + file_sectors )) \
            count=$(( total_sectors - file_sectors )) \
            conv=notrunc status=progress
    fi
done

# ---------- vbmeta ----------
echo
echo "=============================================="
echo " [3/5] vbmeta"
echo "=============================================="
if [ "$PATCH_VBMETA" = "1" ] && [ -f "$WORK/vbmeta.img" ]; then
    echo "Generando vbmeta con --disable_verity --disable_verification ..."
    python3 "$TOOLS/avbtool.py" make_vbmeta_image \
        --output "$WORK/vbmeta_new.img" \
        --disable_verity --disable_verification

    orig_size=$(stat -c%s "$WORK/vbmeta.img")
    new_size=$(stat -c%s "$WORK/vbmeta_new.img")
    [ "$new_size" -le "$orig_size" ] || {
        echo "ERROR: vbmeta nuevo ($new_size) no cabe en la partición ($orig_size)."
        exit 1
    }
    truncate -s "$orig_size" "$WORK/vbmeta_new.img"
    echo "vbmeta listo: $WORK/vbmeta_new.img"
else
    echo "vbmeta intacto."
fi

# ---------- inyectar en el dump ----------
echo
echo "=============================================="
echo " [4/5] Inyectar en backup_mod.img"
echo "=============================================="
sudo dd if="$SUPER_IMG" of="$SUPER_DEV" bs=4M conv=notrunc status=progress
if [ "$PATCH_VBMETA" = "1" ] && [ -n "$VBMETA_DEV" ] && [ -f "$WORK/vbmeta_new.img" ]; then
    sudo dd if="$WORK/vbmeta_new.img" of="$VBMETA_DEV" bs=4M conv=notrunc status=progress
fi
sync

# ---------- comprobar y cerrar ----------
echo
echo "=============================================="
echo " [5/5] Comprobación final"
echo "=============================================="
sudo losetup -d "$LOOP"

echo "Para verificar el resultado antes de flashear:"
echo "  LOOP2=\$(sudo losetup -fP --show '$WORK_IMG')"
echo "  sudo dd if=\${LOOP2}pX of=/tmp/check_super.img bs=4M status=progress"
echo "  $TOOLS/lpdumps /tmp/check_super.img"
echo "  sudo losetup -d \$LOOP2"
echo

ls -lh "$WORK_IMG"
echo
echo "=============================================="
echo " COMPLETADO"
echo "=============================================="
echo "Ahora graba $WORK_IMG a una SD con el mismo multitool y"
echo "restaura el TVBox desde la SD. Guarda el backup original sin tocar."
