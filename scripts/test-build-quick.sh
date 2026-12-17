#!/bin/sh
# Быстрая проверка спека: ASCII-контроль, парсинг, наличие BuildRequires,
# rpmbuild -bp с заглушкой %prep. Исходники НЕ скачиваются.
set -e

SPEC="${SPEC:?SPEC не задан}"
SRC="/src/$SPEC"
TOPDIR=/tmp/rpmbuild

sh /src/scripts/container-prep.sh

echo "== 0/3: проверка ASCII в спеке"
# ALT rpm 4.0.4 не парсит спеки с байтами >0x7F (кириллица в комментариях,
# описании и т.п.) и выдаёт "does not appear to be a specfile".
if LC_ALL=C grep -qP '[\x80-\xFF]' "$SRC"; then
    echo "ОШИБКА: в спеке есть не-ASCII байты. Строки:"
    LC_ALL=C grep -nP '[\x80-\xFF]' "$SRC" | head -10
    exit 1
fi
echo "  ok: спек ASCII"

echo "== 1/3: rpm -q --specfile (парсинг и подпакеты)"
rpm -q --specfile "$SRC" || { echo "SPECCHECK FAILED"; exit 1; }

echo "== 2/3: BuildRequires — наличие в репозитории"
gcc_ver=$(rpm --eval '%__gcc_version_base')

deps=$(awk '
    /^BuildRequires/ {
        sub(/^BuildRequires(\([^)]*\))?:[ \t]*/, "")
        sub(/[ \t]*[<>=].*/, "")
        print
    }' "$SRC" | sort -u)

missing=""
for d in $deps; do
    # %kgcc_version определён внутри спека, снаружи недоступен
    p=$(printf '%s' "$d" | sed "s/%kgcc_version/$gcc_ver/g")
    cand=$(apt-cache policy "$p" 2>/dev/null | awk '/Candidate:/ {print $2; exit}')
    if [ -z "$cand" ] || [ "$cand" = "(none)" ]; then
        echo "  ОТСУТСТВУЕТ: $p"
        missing="$missing $p"
    else
        echo "  ok: $p"
    fi
done

echo "== 3/3: rpmbuild -bp с заглушкой %prep (без исходников)"
mkdir -p "$TOPDIR/SPECS" "$TOPDIR/SOURCES" "$TOPDIR/BUILD" \
         "$TOPDIR/RPMS" "$TOPDIR/SRPMS" "$TOPDIR/home"

awk '
    BEGIN { skip = 0 }
    /^%prep/ { print "%prep"; print "echo QUICK: prep skipped"; skip = 1; next }
    /^%build/ { skip = 0 }
    !skip
' "$SRC" > "$TOPDIR/SPECS/quick-$SPEC"

for s in $(grep -E '^(Source|Patch)[0-9]*:' "$SRC" | sed 's/^[^:]*:[ \t]*//' | xargs -n1 basename); do
    : > "$TOPDIR/SOURCES/$s"
done

id builder >/dev/null 2>&1 || useradd -u 1000 -m -s /bin/sh builder
chown -R builder: "$TOPDIR"
chown builder: "$TOPDIR/home"

set +e
runuser -u builder -- env HOME="$TOPDIR/home" rpmbuild -bp --nodeps \
    --define "_topdir $TOPDIR" "$TOPDIR/SPECS/quick-$SPEC"
rc=$?
set -e

echo "== ИТОГ"
echo "   ascii: ok"
echo "   parse: ok"
echo "   отсутствующие BuildRequires:${missing:- нет}"
echo "   rpmbuild -bp rc=$rc"
exit $rc
