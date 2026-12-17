#!/usr/bin/env bash
# Unified ALT Handheld build runner with optional live foot status window.
set -Eeuo pipefail

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$PROJ_DIR/build-logs"
STATUS_FILE="$LOG_DIR/build.status"
mkdir -p "$LOG_DIR"

DO_KERNEL=0
DO_ISO=0
DO_VERIFY=0
OPEN_FOOT=0
NPROCS="${NPROCS:-$(nproc)}"
BASE_ISO="${BASE_ISO:-/work/out/alt-handheld-debug.iso}"
OUT_ISO="${OUT_ISO:-/work/out/alt-game-station-x86_64.iso}"

while [ $# -gt 0 ]; do
	case "$1" in
		--kernel) DO_KERNEL=1 ;;
		--iso)    DO_ISO=1 ;;
		--verify) DO_VERIFY=1 ;;
		--all)    DO_KERNEL=1; DO_ISO=1; DO_VERIFY=1 ;;
		--foot)   OPEN_FOOT=1 ;;
		--jobs)   NPROCS="$2"; shift ;;
		--base)   BASE_ISO="$2"; shift ;;
		--out)    OUT_ISO="$2"; shift ;;
		*) echo "Unknown flag: $1" >&2; exit 2 ;;
	esac
	shift
done

[ $((DO_KERNEL + DO_ISO + DO_VERIFY)) -eq 0 ] && { DO_ISO=1; DO_VERIFY=1; }
TOTAL_STEPS=$((DO_KERNEL + DO_ISO + DO_VERIFY))
START_TS="$(date +%s)"
CUR_STEP=0
CUR_LOG=""
CUR_STAGE=""

write_status() {
	cat > "$STATUS_FILE" <<EOF
STATE=$1
STEP=$CUR_STEP
TOTAL_STEPS=$TOTAL_STEPS
STAGE="$CUR_STAGE"
START_TS=$START_TS
LOG_FILE="$CUR_LOG"
OUT_ISO="$OUT_ISO"
EOF
}

on_err() { write_status FAILED; }
trap on_err ERR

if [ "$OPEN_FOOT" -eq 1 ] && command -v foot >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
	write_status RUNNING
	setsid foot -T "ALT Handheld — Статус сборки" "$PROJ_DIR/scripts/watch-build.sh" </dev/null >/dev/null 2>&1 &
fi

run_kernel() {
	CUR_STEP=$((CUR_STEP + 1))
	CUR_STAGE="Сборка ядра 7.3.9-decky-alt"
	CUR_LOG="$LOG_DIR/kernel-release.log"
	write_status RUNNING
	mkdir -p /var/tmp/kernel-build/SOURCES
	for u in \
		https://github.com/CachyOS/linux/releases/download/cachyos-7.3.9-1/cachyos-7.3.9-1.tar.gz \
		https://raw.githubusercontent.com/CachyOS/linux-cachyos/master/linux-cachyos-deckify/config \
		https://raw.githubusercontent.com/cachyos/kernel-patches/master/7.3/misc/0001-acpi-call.patch \
		https://raw.githubusercontent.com/cachyos/kernel-patches/master/7.3/misc/0001-handheld.patch; do
		fn="/var/tmp/kernel-build/SOURCES/${u##*/}"
		case "$fn" in
			*.tar.gz) [ -s "$fn" ] || curl -fsSL -o "$fn" "$u" ;;
			*) curl -fsSL -o "$fn" "$u" ;;
		esac
	done > "$CUR_LOG" 2>&1
	podman run --rm -v "$PROJ_DIR:/src:z" -v /var/tmp/kernel-build:/kb -e NPROCS="$NPROCS" \
		localhost/alt-kernelbuild:latest sh -c '
		set -e
		TOPDIR=/kb/rpmbuild
		mkdir -p "$TOPDIR"/{SPECS,SOURCES,BUILD,RPMS,SRPMS,home}
		cp -a /kb/SOURCES/* "$TOPDIR/SOURCES/"
		cp /src/kernel-cachyos-deckify.spec "$TOPDIR/SPECS/"
		id builder >/dev/null 2>&1 || useradd -u 1000 -m -s /bin/sh builder
		chown -R builder: "$TOPDIR"/{SPECS,SOURCES,RPMS,SRPMS,home} "$TOPDIR/BUILD"
		runuser -u builder -- env HOME="$TOPDIR/home" NPROCS="'"$NPROCS"'" \
			rpmbuild --define "_topdir $TOPDIR" -bb "$TOPDIR/SPECS/kernel-cachyos-deckify.spec"
		mkdir -p /src/kernel-pkg/decky-out
		rm -f /src/kernel-pkg/decky-out/*.rpm
		for f in "$TOPDIR"/RPMS/x86_64/kernel-*-decky-*.rpm; do
			case "$f" in *debuginfo*) continue ;; esac
			cp -a "$f" /src/kernel-pkg/decky-out/
		done
	' > "$CUR_LOG" 2>&1
}

run_iso() {
	CUR_STEP=$((CUR_STEP + 1))
	CUR_STAGE="Пересборка ISO-образа"
	CUR_LOG="$LOG_DIR/remaster-release.log"
	write_status RUNNING
	mkdir -p /var/tmp/remaster
	podman run --rm --privileged -v "$PROJ_DIR:/work:z" -v /var/tmp/remaster:/remaster \
		localhost/alt-handheld-base:latest \
		sh /work/scripts/remaster-iso.sh "$BASE_ISO" "$OUT_ISO" > "$CUR_LOG" 2>&1
	rm -f "$PROJ_DIR"/out/alt-handheld-x86_64*.iso "$PROJ_DIR"/out/*.old*.iso
}

run_verify() {
	CUR_STEP=$((CUR_STEP + 1))
	CUR_STAGE="Проверка готового ISO"
	CUR_LOG="$LOG_DIR/verify-release.log"
	write_status RUNNING
	podman run --rm -v "$PROJ_DIR:/work:z" localhost/alt-handheld-base:latest \
		sh /work/scripts/verify-iso.sh "$OUT_ISO" > "$CUR_LOG" 2>&1
}

[ "$DO_KERNEL" -eq 1 ] && run_kernel
[ "$DO_ISO" -eq 1 ] && run_iso
[ "$DO_VERIFY" -eq 1 ] && run_verify

CUR_STAGE="Сборка успешно завершена"
write_status DONE
echo "DONE: $OUT_ISO"
