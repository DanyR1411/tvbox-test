#!/usr/bin/env bash
# ============================================================
#  01_preparar.sh
#  Prepara el dump bit-a-bit del TVBox (hecho con multitool)
#  para poder eliminar bloatware del sistema.
#
#  Uso:
#    bash 01_preparar.sh
#  Variables opcionales:
#    IMG_DIR=/media/dany/MULTITOOL
#    SRC_IMG=/media/dany/MULTITOOL/backup.img.xz   (si hay varios .xz)
#    SUPER_DEV=/dev/loop0p12                      (si no se detecta)
#    VBMETA_DEV=/dev/loop0p4                      (opcional)
# ============================================================
set -euo pipefail

IMG_DIR="${IMG_DIR:-/media/dany/MULTITOOL}"
SRC_IMG="${SRC_IMG:-}"
WORK="$IMG_DIR/work_tvbox"
TOOLS="$IMG_DIR/tvbox-tools"
ORIGINAL="$WORK/backup.img"
WORK_IMG="$WORK/backup_mod.img"

mkdir -p "$WORK" "$TOOLS" "$WORK/parts" "$WORK/mnt"

echo "=============================================="
echo " [1/8] Espacio disponible en $IMG_DIR"
echo "=============================================="
df -h "$IMG_DIR" || true

# ---------- herramientas ----------
echo
echo "=============================================="
echo " [2/8] Herramientas AOSP"
echo "=============================================="
TOOLS_URL="https://raw.githubusercontent.com/Rprop/aosp15_partition_tools/main/linux_glibc_x86_64"
for f in lpdumps lpunpack lpmake simg2img img2simg; do
    if [ ! -x "$TOOLS/$f" ]; then
        echo "Descargando $f ..."
        curl -fsSL "$TOOLS_URL/$f" -o "$TOOLS/$f"
        chmod +x "$TOOLS/$f"
    fi
done
if [ ! -f "$TOOLS/avbtool.py" ]; then
    echo "Descargando avbtool.py ..."
    curl -fsSL 'https://android.googlesource.com/platform/external/avb/+/refs/heads/main/avbtool.py?format=TEXT' \
        | base64 -d > "$TOOLS/avbtool.py"
fi
echo "OK: herramientas en $TOOLS"

# ---------- descomprimir ----------
echo
echo "=============================================="
echo " [3/8] Descomprimir backup"
echo "=============================================="
if [ ! -f "$ORIGINAL" ]; then
    if [ -n "$SRC_IMG" ]; then
        SRC="$SRC_IMG"
    else
        SRC=$(find "$IMG_DIR" -maxdepth 1 -type f \( -name '*.xz' -o -name '*.gz' \) -print -quit)
    fi
    [ -n "$SRC" ] || { echo "ERROR: no encuentro .xz/.gz en $IMG_DIR"; exit 1; }
    echo "Descomprimiendo: $SRC"
    case "$SRC" in
        *.xz) xz -dc "$SRC" > "$ORIGINAL" ;;
        *.gz) gzip -dc "$SRC" > "$ORIGINAL" ;;
    esac
else
    echo "Ya existe $ORIGINAL, se reutiliza."
fi

if [ ! -f "$WORK_IMG" ]; then
    echo "Copiando a backup_mod.img (trabajaremos SOLO sobre esta copia)..."
    cp --reflink=auto "$ORIGINAL" "$WORK_IMG" 2>/dev/null || cp "$ORIGINAL" "$WORK_IMG"
fi
ls -lh "$ORIGINAL" "$WORK_IMG"

# ---------- mapear loop ----------
echo
echo "=============================================="
echo " [4/8] Mapear dump como dispositivo loop"
echo "=============================================="
LOOP=$(sudo losetup -j "$WORK_IMG" | awk -F: 'NR==1{print $1}')
if [ -z "$LOOP" ]; then
    LOOP=$(sudo losetup -fP --show "$WORK_IMG")
fi
echo "LOOP=$LOOP"
sudo sgdisk -p "$LOOP" | tee "$WORK/gpt.txt"

SUPER_DEV="${SUPER_DEV:-}"
VBMETA_DEV="${VBMETA_DEV:-}"
if [ -z "$SUPER_DEV" ] || [ -z "$VBMETA_DEV" ]; then
    for dev in $(lsblk -ln -o NAME "$LOOP"); do
        lbl=$(lsblk -ln -o LABEL "/dev/$dev" | head -n1 || true)
        case "$lbl" in
            super*)  [ -n "$SUPER_DEV" ]  || SUPER_DEV="/dev/$dev" ;;
            vbmeta*) [ -n "$VBMETA_DEV" ] || VBMETA_DEV="/dev/$dev" ;;
        esac
    done
fi
echo "SUPER_DEV=$SUPER_DEV"
echo "VBMETA_DEV=${VBMETA_DEV:-(no detectada)}"
[ -n "$SUPER_DEV" ] || {
    echo "ERROR: no detecté la partición 'super'. Mira gpt.txt y vuelve a correr con:"
    echo "  SUPER_DEV=/dev/loop0pN bash $0"
    exit 1
}

# ---------- extraer super/vbmeta ----------
echo
echo "=============================================="
echo " [5/8] Extraer super.img y vbmeta.img"
echo "=============================================="
sudo dd if="$SUPER_DEV" of="$WORK/super.img" bs=4M status=progress
if [ -n "$VBMETA_DEV" ]; then
    sudo dd if="$VBMETA_DEV" of="$WORK/vbmeta.img" bs=4M status=progress
fi
file "$WORK/super.img"

if file "$WORK/super.img" | grep -qi sparse; then
    echo "super.img es sparse → convirtiendo a raw..."
    "$TOOLS/simg2img" "$WORK/super.img" "$WORK/super.raw"
    mv "$WORK/super.raw" "$WORK/super.img"
fi

"$TOOLS/lpdumps" "$WORK/super.img" > "$WORK/super_layout.txt"
"$TOOLS/lpdumps" -j "$WORK/super.img" > "$WORK/super_layout.json" || true
echo "Layout guardado en $WORK/super_layout.txt"
head -n 25 "$WORK/super_layout.txt"

# ---------- desempaquetar ----------
echo
echo "=============================================="
echo " [6/8] lpunpack → particiones individuales"
echo "=============================================="
rm -rf "$WORK/parts"
mkdir -p "$WORK/parts"
"$TOOLS/lpunpack" "$WORK/super.img" "$WORK/parts/"

for img in "$WORK"/parts/*.img; do
    [ -e "$img" ] || continue
    if file "$img" | grep -qi sparse; then
        "$TOOLS/simg2img" "$img" "${img%.img}.raw"
    else
        cp "$img" "${img%.img}.raw"
    fi
done
ls -lh "$WORK/parts/"

# ---------- montar ----------
echo
echo "=============================================="
echo " [7/8] Montar particiones ext4"
echo "=============================================="
for name in system product odm vendor; do
    raw="$WORK/parts/$name.raw"
    [ -f "$raw" ] || continue
    mkdir -p "$WORK/mnt/$name"
    if ! mountpoint -q "$WORK/mnt/$name"; then
        sudo mount -o loop "$raw" "$WORK/mnt/$name"
    fi
    echo "  $raw → $WORK/mnt/$name"
done

# ---------- candidatos a borrar ----------
echo
echo "=============================================="
echo " [8/8] Candidatos a bloatware encontrados"
echo "=============================================="
: > "$WORK/bloatware_candidates.txt"
for m in "$WORK"/mnt/*; do
    [ -d "$m" ] || continue
    find "$m" -maxdepth 3 -type d \( \
        -iname '*DeviceTest*' -o -iname '*autotest*' -o -iname '*stresstest*' \
        -o -iname '*changeled*' -o -iname '*rcs*' -o -iname '*appcleaner*' \
        -o -iname '*Netflix*' -o -iname '*GMS*' -o -iname '*Chrome*' \
    \) -print >> "$WORK/bloatware_candidates.txt" 2>/dev/null || true
done
cat "$WORK/bloatware_candidates.txt"

echo
echo "=============================================="
echo " Comprobación de dm-verity / AVB (fstab)"
echo "=============================================="
grep -R -i -E 'verify|avb|dm-verity' "$WORK"/mnt/*/etc/fstab* 2>/dev/null \
    | tee "$WORK/verity_check.txt" || true

echo
echo "=============================================="
echo " LISTO PARA EDITAR"
echo "=============================================="
echo "1) Revisa $WORK/bloatware_candidates.txt"
echo "2) Borra las carpetas que quieras, p.ej.:"
echo "   sudo rm -rf $WORK/mnt/odm/bundled_uninstall_back-app/Netflix"
echo "   (NO borres com.hx.mboxlauncher: es el launcher)"
echo "3) Luego ejecuta: bash 02_reconstruir.sh"
echo
echo "Variables para el siguiente script:"
echo "  export LOOP='$LOOP' SUPER_DEV='$SUPER_DEV' VBMETA_DEV='${VBMETA_DEV:-}'"
