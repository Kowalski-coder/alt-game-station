#!/usr/bin/env bash
# Builds out/rpms/alt-handheld-config-<version>-<release>.noarch.rpm from overlay/{etc,usr}.
set -euo pipefail

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VER="${1:-1.0.0}"
REL="${2:-alt1}"

mkdir -p "$PROJ_DIR/out/rpms"

podman run --rm -v "$PROJ_DIR:/work:z" localhost/alt-kernelbuild:latest sh -c '
set -eu
TOP=/tmp/rpmbuild-cfg
rm -rf "$TOP"
mkdir -p "$TOP/SOURCES/overlay/etc" "$TOP/SOURCES/overlay/usr" "$TOP/RPMS" "$TOP/BUILD" "$TOP/SRPMS"
cp -a /work/overlay/etc/. "$TOP/SOURCES/overlay/etc/"
cp -a /work/overlay/usr/. "$TOP/SOURCES/overlay/usr/"
rm -rf "$TOP/SOURCES/overlay/etc/calamares" "$TOP/SOURCES/overlay/etc/skel/.local/share/Steam" "$TOP/SOURCES/overlay/etc/skel/.steam"
chown -R 1000:1000 "$TOP"
HOME=/tmp setpriv --reuid=1000 --regid=1000 --clear-groups rpmbuild -bb \
  --define "_topdir $TOP" \
  --define "pkg_version '"$VER"'" \
  --define "pkg_release '"$REL"'" \
  /work/alt-handheld-config.spec
rm -f /work/out/rpms/alt-handheld-config-*.rpm
cp -a "$TOP/RPMS/noarch/"alt-handheld-config-*.rpm /work/out/rpms/
ls -lh /work/out/rpms/alt-handheld-config-*.rpm
'
