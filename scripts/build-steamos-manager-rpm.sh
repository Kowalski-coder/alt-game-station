#!/usr/bin/env bash
# Builds out/rpms/steamos-manager-<version>-<release>.x86_64.rpm inside ALT container.
set -euo pipefail

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VER="${1:-26.4.1}"
REL="${2:-alt1}"
SRC_DIR="/tmp/steamos-manager"

mkdir -p "$PROJ_DIR/out/rpms"

if [[ ! -d "$SRC_DIR/.git" ]]; then
    git clone --depth 1 https://gitlab.steamos.cloud/holo/steamos-manager.git "$SRC_DIR"
fi

podman run --rm \
    -v "$PROJ_DIR:/work:z" \
    -v "$SRC_DIR:/tmp/steamos-manager:z" \
    -v "$HOME/.cargo:/root/.cargo:z" \
    localhost/alt-kernelbuild:latest sh -c '
set -eu
apt-get update
apt-get install -y rust rust-cargo glib2-devel libgio-devel libudev-devel libspeechd-devel libsystemd-devel clang libclang21
export PKG_CONFIG_PATH="/usr/lib64/pkgconfig:/usr/share/pkgconfig"

TOP=/tmp/rpmbuild-sm
rm -rf "$TOP"
mkdir -p "$TOP/SOURCES" "$TOP/RPMS" "$TOP/BUILD" "$TOP/SRPMS"
cp -a /tmp/steamos-manager "$TOP/SOURCES/steamos-manager"
cd "$TOP/SOURCES/steamos-manager"
CARGO_HOME=/root/.cargo cargo build --release --offline --target-dir target

chown -R 1000:1000 "$TOP"
HOME=/tmp setpriv --reuid=1000 --regid=1000 --clear-groups rpmbuild -bb \
  --define "_topdir $TOP" \
  --define "pkg_version '"$VER"'" \
  --define "pkg_release '"$REL"'" \
  /work/packaging/steamos-manager.spec

rm -f /work/out/rpms/steamos-manager-*.rpm
cp -a "$TOP/RPMS/x86_64/"steamos-manager-*.rpm /work/out/rpms/
ls -lh /work/out/rpms/steamos-manager-*.rpm
'
