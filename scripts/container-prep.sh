#!/bin/sh
# Общая часть для сборки в контейнере ALT: подмена зеркала + rpm-build.
# Запускается от root внутри docker.io/alt:sisyphus.
set -e

MIRROR="${MIRROR:?MIRROR не задан}"
UPD_TIMEOUT="${UPD_TIMEOUT:-300}"

echo "== источники: заменяю на $MIRROR"
for f in /etc/apt/sources.list.d/*.list; do
    sed -i "s|^\(rpm \[alt\]\) [^ ]* \(Sisyphus/[^ ]*\)|\1 $MIRROR \2|" "$f"
done
grep -h '^rpm' /etc/apt/sources.list.d/*.list | sort -u

echo "== apt-get update (таймаут ${UPD_TIMEOUT} с)"
if ! timeout "$UPD_TIMEOUT" apt-get update; then
    echo "UPDATE FAILED"
    exit 1
fi

echo "== кандидат rpm-build:"
apt-cache policy rpm-build | head -5

apt-get install -y rpm-build || { echo "INSTALL FAILED"; exit 1; }
command -v rpmbuild || { echo "rpmbuild не найден"; exit 1; }
