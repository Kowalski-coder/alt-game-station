#!/bin/sh
# Проверка собранного live-ISO ALT Handheld.
# Поддерживает обе раскладки: mkimage (/isolinux + /live/*.squashfs) и
# remaster-раскладку ALT livecd (файл /live + /syslinux + grub BIOS/UEFI).
# Требует xorriso и squashfs-tools. Запуск внутри контейнера:
#   sh /work/scripts/verify-iso.sh /work/out/alt-game-station-x86_64.iso
set -u

ISO="${1:?укажите путь к ISO}"
# /var/tmp на диске: squashfs теперь ~5 ГБ, в tmpfs может не хватить ОЗУ
WORK="$(mktemp -d /var/tmp/verify-iso.XXXXXX)"
RC=0

ok()   { echo "OK   $*"; }
bad()  { echo "FAIL $*"; RC=1; }
info() { echo "     $*"; }

xr()   { xorriso -indev "$ISO" "$@" 2>/dev/null; }
xf()   { xorriso -indev "$ISO" -find "$@" 2>/dev/null | sed "s/'//g"; }

[ -f "$ISO" ] || { echo "FAIL нет файла $ISO"; exit 1; }

echo "== 1. Образ =="
ls -l "$ISO" | awk '{print "     размер:", $5, "байт"}'
SIZE=$(stat -c %s "$ISO")
[ "$SIZE" -gt 500000000 ] && ok "размер ISO > 500 МБ" || bad "подозрительно малый размер ISO"

echo "== 2. Гибридная загрузка (MBR + GPT) =="
SIG=$(dd if="$ISO" bs=1 skip=510 count=2 2>/dev/null | od -An -tx1 | tr -d ' ')
[ "$SIG" = "55aa" ] && ok "сигнатура MBR 0x55AA" || bad "нет сигнатуры MBR (не isohybrid)"
PT=$(dd if="$ISO" bs=1 skip=450 count=2 2>/dev/null | od -An -tu1 | tr -s ' ')
NONEMPTY=$(echo "$PT" | awk '{print ($1 != 0 || $2 != 0)}')
[ "$NONEMPTY" = "1" ] && ok "таблица разделов MBR непустая (гибрид с флешки)" || bad "MBR без таблицы разделов"
GPT=$(dd if="$ISO" bs=1 skip=512 count=8 2>/dev/null | tr -d '\0')
[ "$GPT" = "EFI PART" ] && ok "GPT-заголовок 'EFI PART' по смещению 512" || info "GPT не найден (UEFI только через El Torito)"

echo "== 3. Структура дерева =="
xr -pvd_info | head -6 | sed 's/^/     /'
DIRS=$(xf / -maxdepth 1 -type d)
for d in isolinux syslinux live EFI boot ALTLinux; do
	if echo "$DIRS" | grep -qx "/$d"; then ok "каталог /$d"; else info "каталога /$d нет"; fi
done

echo "== 4. Загрузчики =="
BIOS_OK=0
xf / -maxdepth 3 -name 'isolinux.bin' | grep -q . && BIOS_OK=1
xf / -maxdepth 3 -name 'bios.img'      | grep -q . && BIOS_OK=1
[ "$BIOS_OK" = 1 ] && ok "BIOS-загрузчик (isolinux.bin или grub bios.img)" || bad "нет BIOS-загрузчика"
EFIFILES=$(xf / -maxdepth 3 -name '*.efi' | head -3)
[ -n "$EFIFILES" ] && { ok "EFI-загрузчик присутствует"; echo "$EFIFILES" | sed 's/^/     /'; } || bad "нет EFI-загрузчика"
xf / -maxdepth 3 -name '*.cfg' | sed 's/^/     /'

echo "== 5. El Torito =="
ET=$(xr -report_el_torito plain)
if echo "$ET" | grep -q "El Torito boot img"; then
	ok "El Torito-запись есть"
	echo "$ET" | grep -E "El Torito (boot img|img path|img opts)" | sed 's/^/     /'
	xr -report_el_torito plain | grep -i "Boot record" | sed 's/^/     /'
else
	bad "нет El Torito"
fi

echo "== 6. squashfs =="
SQINSIDE=""
for cand in /live/filesystem.squashfs /LiveOS/squashfs.img; do
	xf "$(dirname "$cand")" -maxdepth 1 -name "$(basename "$cand")" | grep -qx "$cand" && SQINSIDE="$cand"
done
if [ -z "$SQINSIDE" ]; then
	xf / -maxdepth 1 -name live | grep -qx "/live" && SQINSIDE="/live"
fi
if [ -n "$SQINSIDE" ]; then
	ok "squashfs в образе: $SQINSIDE"
	xorriso -osirrox on -indev "$ISO" -extract "$SQINSIDE" "$WORK/root.squashfs" 2>/dev/null
else
	bad "squashfs не найден"
fi
if [ -f "$WORK/root.squashfs" ]; then
	ok "squashfs извлечён ($(stat -c %s "$WORK/root.squashfs") байт)"
	unsquashfs -s "$WORK/root.squashfs" 2>/dev/null | grep -E 'Compression|Block size|Filesystem size' | sed 's/^/     /'
	unsquashfs -l "$WORK/root.squashfs" 2>/dev/null > "$WORK/list.txt"
	info "файлов в образе: $(wc -l < "$WORK/list.txt")"
else
	bad "не удалось извлечь squashfs"
fi

echo "== 7. Ключевые компоненты в образе =="
check_pkg() {
	name="$1"; pattern="$2"
	if grep -qiE "$pattern" "$WORK/list.txt" 2>/dev/null; then ok "есть $name"; else bad "нет $name"; fi
}
check_pkg "plasma-workspace (KDE)" 'plasma/workspace|plasma-workspace'
check_pkg "plasmashell"           'bin/plasmashell'
check_pkg "kwin"                  'bin/kwin'
check_pkg "gamescope"             'bin/gamescope'
check_pkg "steam"                 'steam/|bin/steam'
check_pkg "mangohud"              'lib/mangohud|bin/mangohud'
check_pkg "inputplumber"          'bin/inputplumber'
check_pkg "SOF Vangogh (OLED звук)" 'amd/sof/sof-vangogh-code\.bin'
check_pkg "UCM2 sof-nau8821-max"  'ucm2/conf\.d/sof-nau8821-max/sof-nau8821-max\.conf'
check_pkg "иконка DeckyBird"      'icons/hicolor/256x256/apps/deckybird\.png'
check_pkg "экранная клавиатура KDE" 'plasma.keyboard'
check_pkg "sddm"                  '(s?bin)/sddm'
check_pkg "grub-install (UEFI/BIOS)" '(s?bin)/grub-install'
check_pkg "efibootmgr"            '(s?bin)/efibootmgr'
check_pkg "ядро в образе"         'boot/vmlinuz'

echo "== 8. Ядро и initrd в squashfs =="
KVER=$(grep -oE 'usr/lib/modules/[^/]+$' "$WORK/list.txt" 2>/dev/null | sed 's|.*/||' | tr '\n' ' ')
[ -n "$KVER" ] && ok "модули ядра: $KVER" || bad "модули ядра в squashfs не найдены"
grep -E 'boot/(vmlinuz|initrd|System.map)' "$WORK/list.txt" 2>/dev/null | sed 's/^/     /'
NKERN=$(echo "$KVER" | wc -w)
[ "$NKERN" -le 1 ] && info "в образе одно ядро" || info "в образе несколько ядер: $NKERN"

echo "== 9. Файлы live-загрузки в ISO =="
BOOTLIST=$(xf /boot -maxdepth 1)
if [ -n "$BOOTLIST" ]; then
	for f in /boot/vmlinuz /boot/initrd.img; do
		echo "$BOOTLIST" | grep -qx "$f" && ok "$f" || info "нет $f"
	done
	xorriso -osirrox on -indev "$ISO" -extract /boot/initrd.img "$WORK/initrd.img" 2>/dev/null
	if gzip -dc "$WORK/initrd.img" 2>/dev/null | cpio -t 2>/dev/null | grep -qE 'kernel/(sound|drivers/net/wireless|drivers/bluetooth)/'; then
		bad "в /boot/initrd.img остались модули sound/wireless/bluetooth (сломают загрузку прошивок)"
	else
		ok "/boot/initrd.img не содержит модулей sound/wireless/bluetooth"
	fi
else
	info "каталога /boot в ISO нет (загрузка через /live)"
fi

echo "== 10. Метаданные образа =="
xr -pvd_info | grep -iE 'Volume id|Volume set|Publisher|System id|Application' | sed 's/^/     /'

rm -rf "$WORK"
echo
[ "$RC" -eq 0 ] && echo "ИТОГ: проверки пройдены" || echo "ИТОГ: есть ошибки"
exit "$RC"
