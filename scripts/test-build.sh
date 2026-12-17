#!/bin/sh
# Полная сборка rpm в контейнере ALT (rpmbuild -ba).
# Скачивает исходники, указанные в Source* спека.
set -e

SPEC="${SPEC:?SPEC не задан}"
SRC="/src/$SPEC"
TOPDIR=/tmp/rpmbuild

sh /src/scripts/container-prep.sh

echo "== rpm -q --specfile"
rpm -q --specfile "$SRC" || { echo "SPECCHECK FAILED"; exit 1; }

echo "== rpmbuild -ba (as builder user)"
mkdir -p "$TOPDIR/SPECS" "$TOPDIR/SOURCES" "$TOPDIR/BUILD" \
         "$TOPDIR/RPMS" "$TOPDIR/SRPMS" "$TOPDIR/home"
cp "$SRC" "$TOPDIR/SPECS/"

id builder >/dev/null 2>&1 || useradd -u 1000 -m -s /bin/sh builder
chown -R builder: "$TOPDIR"
chown builder: "$TOPDIR/home"

set +e
runuser -u builder -- env HOME="$TOPDIR/home" rpmbuild \
    --define "_topdir $TOPDIR" -ba "$TOPDIR/SPECS/$SPEC"
rc=$?
set -e

echo "== результат:"
find "$TOPDIR/RPMS" "$TOPDIR/SRPMS" -name '*.rpm' -exec ls -lh {} \; 2>/dev/null
exit $rc
