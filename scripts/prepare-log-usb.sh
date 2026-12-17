#!/usr/bin/env bash
# Formats a removable USB drive into one FAT32 partition (DECK_LOGS) and puts go.sh on it.
set -euo pipefail

DEV="${1:?Usage: sudo bash $0 /dev/sdX}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
COLLECT="$SCRIPT_DIR/collect-deck-logs.sh"

[ -b "$DEV" ] || { echo "Not a block device: $DEV" >&2; exit 1; }
[ -f "$COLLECT" ] || { echo "Missing script: $COLLECT" >&2; exit 1; }

TRAN="$(lsblk -dn -o TRAN "$DEV" 2>/dev/null | tr -d ' ')"
RM="$(lsblk -dn -o RM "$DEV" 2>/dev/null | tr -d ' ')"
if [ "$TRAN" != "usb" ] && [ "$RM" != "1" ]; then
	echo "Refusing non-USB device $DEV (TRAN=$TRAN RM=$RM)" >&2
	exit 1
fi

for p in "${DEV}"?*; do
	[ -b "$p" ] && umount "$p" 2>/dev/null || true
done
umount "$DEV" 2>/dev/null || true

wipefs -a "$DEV"
printf 'label: dos\n,,c,*\n' | sfdisk "$DEV"
partprobe "$DEV" 2>/dev/null || sleep 1

PART="${DEV}1"
for _ in 1 2 3 4 5; do
	[ -b "$PART" ] && break
	sleep 1
done
[ -b "$PART" ] || { echo "Partition not found: $PART" >&2; exit 1; }

mkfs.vfat -F 32 -n DECK_LOGS "$PART"

MNT="$(mktemp -d)"
trap 'umount "$MNT" 2>/dev/null || true; rmdir "$MNT" 2>/dev/null || true' EXIT
mount "$PART" "$MNT"

cp "$COLLECT" "$MNT/go.sh"
cat > "$MNT/Sobrat_logi.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Собрать логи (ALT Handheld)
Exec=sh -c 'bash /run/media/deck/DECK_LOGS/go.sh || bash /run/media/*/DECK_LOGS/go.sh; echo ""; read -r -p "Нажмите Enter..." _'
Terminal=true
Icon=utilities-terminal
EOF

ls -lh "$MNT"
sync
umount "$MNT"
echo "Готово! Флешка отформатирована (1 раздел DECK_LOGS FAT32) и отмонтирована."
