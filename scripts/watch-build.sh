#!/usr/bin/env bash
# Live TUI build monitor for ALT Game Station (designed for foot terminal).
set -u

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
STATUS_FILE="$PROJ_DIR/build-logs/build.status"
MKSQUASH_LOG="/var/tmp/remaster/mksquash.log"

C_RST=$'\033[0m'
C_BOLD=$'\033[1m'
C_DIM=$'\033[2m'
C_CYAN=$'\033[36m'
C_GREEN=$'\033[32m'
C_YELLOW=$'\033[33m'
C_RED=$'\033[31m'
C_BLUE=$'\033[34m'

cleanup() { printf '\033[?25h%s' "$C_RST"; }
trap cleanup EXIT
trap 'cleanup; exit 0' INT TERM
printf '\033[?25l'

draw_bar() {
	local pct="${1:-0}" width=38 filled empty col="$C_CYAN" i
	[ "$pct" -lt 0 ] && pct=0
	[ "$pct" -gt 100 ] && pct=100
	[ "$pct" -ge 100 ] && col="$C_GREEN"
	filled=$((pct * width / 100))
	empty=$((width - filled))
	printf '%s[%s%s' "$C_DIM" "$col" "$C_BOLD"
	for ((i = 0; i < filled; i++)); do printf '█'; done
	printf '%s%s' "$C_RST" "$C_DIM"
	for ((i = 0; i < empty; i++)); do printf '░'; done
	printf ']%s %s%3d%%%s' "$C_RST" "$C_BOLD" "$pct" "$C_RST"
}

fmt_elapsed() {
	local sec="${1:-0}"
	[ "$sec" -lt 0 ] && sec=0
	printf '%02d:%02d' $((sec / 60)) $((sec % 60))
}

sys_metrics() {
	local load mem_used mem_tot temp_c=""
	read -r load _ < /proc/loadavg 2>/dev/null || load="?"
	read -r mem_tot mem_used < <(free -g 2>/dev/null | awk '/^Mem:/ {print $2, $3}')
	for tz in /sys/class/thermal/thermal_zone*/temp; do
		if [ -r "$tz" ]; then
			local raw; raw=$(cat "$tz" 2>/dev/null || echo 0)
			if [ "$raw" -gt 20000 ] 2>/dev/null; then
				temp_c="  |  CPU: $((raw / 1000))°C"
				break
			fi
		fi
	done
	printf 'Load: %s  |  RAM: %s/%s ГБ%s' "$load" "${mem_used:-?}" "${mem_tot:-?}" "$temp_c"
}

detect_fallback() {
	STATE="RUNNING"; STEP="1"; TOTAL_STEPS="1"
	STAGE="Ожидание активной сборки..."
	START_TS="$(date +%s)"; LOG_FILE=""
	local latest
	latest="$(ls -t "$PROJ_DIR"/build-logs/*.log 2>/dev/null | head -n1 || true)"
	[ -n "$latest" ] && LOG_FILE="$latest" && STAGE="Лог: $(basename "$latest")"
}

calc_progress() {
	local log="$1" pct=0 eta="расчёт..." extra=""
	local st_el=$((NOW - ${STAGE_TS:-$START_TS}))
	[ "$st_el" -lt 1 ] && st_el=1
	if [[ "${STAGE:-}" == *"Ядро"* ]] || [[ "$log" == *"kernel"* ]]; then
		local ko obj wrote
		wrote=$(grep -cE '^Wrote: ' "$log" 2>/dev/null || echo 0)
		if [ -n "$log" ] && [ -f "$log" ] && grep -qE '^Processing files:' "$log" 2>/dev/null; then
			pct=$((93 + wrote)); [ "$pct" -gt 99 ] && pct=99
			extra="Упаковка RPM (готово пакетов: $wrote)"
			local rem_s=$((240 - wrote * 30)); [ "$rem_s" -lt 30 ] && rem_s=30
			eta="~$(fmt_elapsed "$rem_s")"
		elif [ -n "$log" ] && [ -f "$log" ] && grep -qE '^Finding (Provides|Requires|debuginfo)' "$log" 2>/dev/null; then
			pct=91; extra="Анализ зависимостей и debuginfo RPM"; eta="~05:00"
		elif [ -n "$log" ] && [ -f "$log" ] && grep -qE '^Executing\(%install\)' "$log" 2>/dev/null; then
			pct=88; extra="Установка модулей в buildroot (%install)"; eta="~08:00"
		else
			ko=$(find /var/tmp/kernel-build/rpmbuild/BUILD -maxdepth 8 -name '*.ko*' 2>/dev/null | wc -l)
			if [ "$ko" -ge 100 ]; then
				pct=$((80 + ko * 8 / 6604)); [ "$pct" -gt 87 ] && pct=87
				extra="Линковка модулей .ko: $ko / 6604"
				eta="~$(fmt_elapsed $((st_el * (6604 - ko) / (ko * 8 + 1) + 540)))"
			elif [ -n "$log" ] && [ -f "$log" ]; then
				obj=$(grep -cE '^[[:space:]]*(CC|LD|AS)[[:space:]]' "$log" 2>/dev/null || echo 0)
				pct=$((obj * 80 / 25000)); [ "$pct" -gt 80 ] && pct=80
				extra="Компиляция ядра: $obj / ~25000"
				if [ "$obj" -gt 300 ]; then
					local est_rem=$((st_el * 29000 / obj - st_el))
					[ "$est_rem" -lt 600 ] && est_rem=600
					eta="~$(fmt_elapsed "$est_rem")"
				fi
			fi
		fi
	elif [ -f "$MKSQUASH_LOG" ] && grep -q "6/7" "$log" 2>/dev/null && ! grep -q "7/7" "$log" 2>/dev/null; then
		local pair sq_done sq_tot sq_start sq_el
		pair=$(tail -c 250 "$MKSQUASH_LOG" 2>/dev/null | tr '\r' '\n' | grep -oE '[0-9]+/[0-9]+' | tail -n1 || true)
		if [ -n "$pair" ]; then
			sq_done="${pair%/*}"; sq_tot="${pair#*/}"
			if [ "$sq_tot" -gt 0 ]; then
				pct=$((35 + sq_done * 57 / sq_tot)); [ "$pct" -gt 92 ] && pct=92
				extra="SquashFS сжатие: $sq_done / $sq_tot ($((sq_done * 100 / sq_tot))%)"
				sq_start=$(stat -c %W "$MKSQUASH_LOG" 2>/dev/null || echo 0)
				[ "$sq_start" -le 0 ] 2>/dev/null && sq_start="${STAGE_TS:-$START_TS}"
				sq_el=$((NOW - sq_start))
				[ "$sq_done" -gt 1000 ] && [ "$sq_el" -gt 5 ] && eta="~$(fmt_elapsed $((sq_el * (sq_tot - sq_done) / sq_done + 45)))"
			fi
		fi
	elif [ -n "$log" ] && [ -f "$log" ]; then
		local st
		st=$(grep -oE '==> [0-9]+(\.[0-9]+)?/7' "$log" 2>/dev/null | tail -n1 | grep -oE '[0-9]+' | head -n1 || true)
		if [ -n "$st" ]; then
			pct=$((st <= 5 ? st * 7 : (st == 6 ? 35 : 95)))
			extra="Этап ISO: $st / 7"
			[ "$pct" -gt 0 ] && [ "$pct" -lt 100 ] && [ "$st_el" -gt 5 ] && eta="~$(fmt_elapsed $((st_el * (100 - pct) / pct)))"
		fi
	fi
	[ "${STATE:-}" = "DONE" ] && pct=100 && eta="00:00"
	[ "${STATE:-}" = "FAILED" ] && eta="ошибка"
	printf '%s|%s|%s' "$pct" "$eta" "$extra"
}

colorize_log() {
	while IFS= read -r line; do
		case "$line" in
			*error*|*Error*|*ERROR*|*fatal*|*FAILED*) printf ' %s%s%s\n' "$C_RED" "$line" "$C_RST" ;;
			*Wrote:*|*==\>*|*OK*|*DONE*)               printf ' %s%s%s\n' "$C_GREEN" "$line" "$C_RST" ;;
			*warning:*|*Warning:*)                    printf ' %s%s%s\n' "$C_YELLOW" "$line" "$C_RST" ;;
			*)                                        printf ' %s%s%s\n' "$C_DIM" "$line" "$C_RST" ;;
		esac
	done
}

while true; do
	if [ -f "$STATUS_FILE" ]; then
		# shellcheck disable=SC1090
		source "$STATUS_FILE"
	else
		detect_fallback
	fi

	NOW="$(date +%s)"
	ELAPSED=$((NOW - ${START_TS:-$NOW}))
	PROG=$(calc_progress "${LOG_FILE:-}")
	PCT="${PROG%%|*}"; REST="${PROG#*|}"
	ETA="${REST%%|*}"; EXTRA="${REST#*|}"

	ST_COL="$C_CYAN"
	[ "${STATE:-}" = "DONE" ] && ST_COL="$C_GREEN"
	[ "${STATE:-}" = "FAILED" ] && ST_COL="$C_RED"

	hdr=" ALT Игровая станция — Монитор сборки"
	met=" $(sys_metrics)"
	box_w=74
	pad_h=$((box_w - ${#hdr})); [ "$pad_h" -lt 0 ] && pad_h=0
	pad_m=$((box_w - ${#met})); [ "$pad_m" -lt 0 ] && pad_m=0
	printf '\033[H\033[J'
	printf '%s╭' "$C_BLUE"; for ((i = 0; i < box_w; i++)); do printf '─'; done; printf '╮%s\n' "$C_RST"
	printf '%s│%s%s%*s%s│%s\n' "$C_BLUE" "$C_RST$C_BOLD" "$hdr" "$pad_h" "" "$C_BLUE" "$C_RST"
	printf '%s│%s%s%*s%s│%s\n' "$C_BLUE" "$C_RST$C_DIM" "$met" "$pad_m" "" "$C_BLUE" "$C_RST"
	printf '%s╰' "$C_BLUE"; for ((i = 0; i < box_w; i++)); do printf '─'; done; printf '╯%s\n' "$C_RST"
	printf '  Статус   : %s%s%-8s%s  Прошло: %s%s%s   Осталось: %s%s%s\n' \
		"$ST_COL" "$C_BOLD" "${STATE:-RUNNING}" "$C_RST" \
		"$C_BOLD" "$(fmt_elapsed "$ELAPSED")" "$C_RST" \
		"$C_YELLOW" "$ETA" "$C_RST"
	printf '  Этап     : %s[%s/%s]%s %s\n' "$C_CYAN" "${STEP:-1}" "${TOTAL_STEPS:-1}" "$C_RST" "${STAGE:-...}"
	printf '  Прогресс : '
	draw_bar "$PCT"
	printf '\n'
	[ -n "$EXTRA" ] && printf '  Детали   : %s%s%s\n' "$C_GREEN" "$EXTRA" "$C_RST"
	[ -n "${LOG_FILE:-}" ] && printf '  Лог      : %s%s%s\n' "$C_DIM" "$LOG_FILE" "$C_RST"
	printf '%s────────────────────────────────────────────────────────────────────────────%s\n' "$C_BLUE" "$C_RST"
	if [ -n "${LOG_FILE:-}" ] && [ -f "$LOG_FILE" ]; then
		tail -n 12 "$LOG_FILE" 2>/dev/null | tr -d '\r' | cut -c 1-105 | colorize_log
	else
		printf ' %s(ожидание вывода лога)%s\n' "$C_DIM" "$C_RST"
	fi
	printf '%s────────────────────────────────────────────────────────────────────────────%s\n' "$C_BLUE" "$C_RST"

	if [ "${STATE:-}" = "DONE" ] || [ "${STATE:-}" = "FAILED" ]; then
		printf '\n %sЗавершено со статусом: %s%s%s\n' "$C_BOLD" "$ST_COL" "$STATE" "$C_RST"
		[ -t 0 ] && read -r -p " Нажмите Enter для закрытия..." _
		break
	fi
	sleep 1
done
