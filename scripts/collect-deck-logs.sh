#!/usr/bin/env bash
# Collects Steam Deck diagnostics (Wi-Fi, audio, dmesg, display, services) onto this USB folder.
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TS="$(date +%Y%m%d-%H%M%S)"
OUT="$SCRIPT_DIR/deck-report-$TS.txt"
DMESG_FULL="$SCRIPT_DIR/deck-dmesg-$TS.txt"

SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
	SUDO="sudo"
fi

sec() {
	printf '\n==================== %s ====================\n' "$1" >> "$OUT"
}

run_cmd() {
	printf '$ %s\n' "$*" >> "$OUT"
	"$@" >> "$OUT" 2>&1 || printf '[exit %d]\n' "$?" >> "$OUT"
}

: > "$OUT"
printf 'ALT Handheld Steam Deck Diagnostics (%s)\n' "$(date -Is)" >> "$OUT"

sec "SYSTEM & CMDLINE"
run_cmd uname -a
run_cmd cat /proc/cmdline
for f in /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name /sys/class/dmi/id/bios_version; do
	[ -r "$f" ] && printf '%s: %s\n' "$f" "$(cat "$f" 2>/dev/null)" >> "$OUT"
done
run_cmd systemctl --failed --no-pager

sec "PCI & MODULES"
run_cmd lspci -nnk
run_cmd lsmod

sec "DMESG FILTERED (WIFI/AUDIO/IOMMU/FIRMWARE)"
$SUDO dmesg -T 2>/dev/null > "$DMESG_FULL" || dmesg > "$DMESG_FULL" 2>&1 || true
grep -iE "ath11k|qca|mhi|qrtr|iommu|sof|vangogh|acp|nau8821|max98388|firmware|rfkill|fail|error" "$DMESG_FULL" | tail -n 120 >> "$OUT" 2>&1 || true

sec "WIFI & NETWORK"
run_cmd rfkill list
run_cmd ip -br link
run_cmd nmcli general status
run_cmd nmcli radio
run_cmd nmcli device status
run_cmd systemctl status NetworkManager wpa_supplicant --no-pager
run_cmd ls -la /usr/lib/firmware/ath11k/QCA2066/hw2.1 /etc/systemd/system/multi-user.target.wants

sec "AUDIO & PIPEWIRE"
run_cmd aplay -l
run_cmd arecord -l
run_cmd cat /proc/asound/cards
run_cmd ls -la /dev/snd /usr/lib/firmware/amd/sof /usr/lib/firmware/amd/sof-tplg /usr/share/alsa/ucm2/conf.d/sof-nau8821-max
if command -v wpctl >/dev/null 2>&1; then
	if [ "$(id -u)" -eq 0 ] && id deck >/dev/null 2>&1; then
		su - deck -c 'XDG_RUNTIME_DIR=/run/user/1000 wpctl status' >> "$OUT" 2>&1 || true
		su - deck -c 'XDG_RUNTIME_DIR=/run/user/1000 pactl list cards' >> "$OUT" 2>&1 || true
		su - deck -c 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user status pipewire pipewire-pulse wireplumber --no-pager' >> "$OUT" 2>&1 || true
	else
		run_cmd wpctl status
		run_cmd pactl list cards
		run_cmd systemctl --user status pipewire pipewire-pulse wireplumber --no-pager
	fi
fi

sec "DISPLAY & SCALE"
if [ "$(id -u)" -eq 0 ] && id deck >/dev/null 2>&1; then
	su - deck -c 'WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/run/user/1000 kscreen-doctor -o' >> "$OUT" 2>&1 || true
else
	command -v kscreen-doctor >/dev/null 2>&1 && run_cmd kscreen-doctor -o
fi

sync
echo "Готово! Файлы сохранены:"
echo "  $OUT"
echo "  $DMESG_FULL"
