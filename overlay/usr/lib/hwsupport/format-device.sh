#!/usr/bin/env bash
# Форматирует съёмный накопитель (SD-карту) в ext4 по запросу Steam / steamos-manager.
set -euo pipefail

DEVICE=""
LABEL="steamdeck"
SKIP_VALIDATION=0

while [ "$#" -gt 0 ]; do
	case "$1" in
		--device)
			DEVICE="${2:-}"
			shift 2
			;;
		--label)
			LABEL="${2:-steamdeck}"
			shift 2
			;;
		--skip-validation)
			SKIP_VALIDATION=1
			shift
			;;
		*)
			shift
			;;
	esac
done

[ -n "$DEVICE" ] || { echo "Не указан --device" >&2; exit 1; }
[ -b "$DEVICE" ] || { echo "Устройство не найдено: $DEVICE" >&2; exit 1; }

# Защита от случайного форматирования системного диска
ROOT_SRC="$(findmnt -n -o SOURCE / 2>/dev/null || true)"
case "$ROOT_SRC" in
	"${DEVICE}"*)
		echo "Запрещено форматировать системный диск: $DEVICE" >&2
		exit 1
		;;
esac

# Размонтируем все разделы устройства
for part in $(lsblk -ln -o PATH "$DEVICE" 2>/dev/null); do
	umount "$part" 2>/dev/null || true
done

wipefs -a "$DEVICE" >/dev/null 2>&1 || true
parted -s "$DEVICE" mklabel gpt mkpart primary ext4 1MiB 100%

udevadm settle --timeout=10 2>/dev/null || sleep 1
PART="$(lsblk -ln -o PATH "$DEVICE" | tail -n 1)"
[ -b "$PART" ] || { echo "Раздел не создан на $DEVICE" >&2; exit 1; }

if [ "$SKIP_VALIDATION" -eq 1 ]; then
	mkfs.ext4 -F -q -E nodiscard -L "$LABEL" "$PART"
else
	mkfs.ext4 -F -q -L "$LABEL" "$PART"
fi

udevadm trigger --action=change "$PART" 2>/dev/null || true
