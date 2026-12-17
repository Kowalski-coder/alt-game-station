#!/usr/bin/env bash
# Builds an ALT APT repository in out/repo/ from custom RPM packages using genbasedir.
set -euo pipefail

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_REL="${1:-out/repo}"

podman run --rm -v "$PROJ_DIR:/work:z" localhost/alt-handheld-base:latest sh -c '
set -eu
OUT="/work/'"$OUT_REL"'"
rm -rf "$OUT"
mkdir -p "$OUT/x86_64/RPMS.classic" "$OUT/noarch/RPMS.classic"

copy_rpms() {
	dir="$1"
	[ -d "$dir" ] || return 0
	for f in "$dir"/*.rpm; do
		[ -f "$f" ] || continue
		case "$f" in
			*debuginfo*|*.src.rpm) continue ;;
			*.noarch.rpm) cp -a "$f" "$OUT/noarch/RPMS.classic/" ;;
			*.x86_64.rpm) cp -a "$f" "$OUT/x86_64/RPMS.classic/" ;;
		esac
	done
}

copy_rpms /work/kernel-pkg/decky-out
copy_rpms /work/out/rpms

genbasedir --create --bloat --xz --bz2 --topdir="$OUT" x86_64 classic
genbasedir --create --bloat --xz --bz2 --topdir="$OUT" noarch classic
echo "Репозиторий готов в $OUT:"
ls -lh "$OUT/x86_64/base" "$OUT/noarch/base"
'
