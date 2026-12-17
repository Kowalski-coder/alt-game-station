#!/usr/bin/env bash
# Полная сборка RPM (steamos-manager + alt-handheld-config), публикация репозитория и сборка/проверка ISO.
# Запускать с отключённым VPN (throne-tun).
set -euo pipefail

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJ_DIR"

echo "==> [1/5] Сборка steamos-manager RPM..."
bash "$PROJ_DIR/scripts/build-steamos-manager-rpm.sh" 26.4.1 alt2

echo "==> [2/5] Пересборка alt-handheld-config RPM..."
bash "$PROJ_DIR/scripts/build-config-rpm.sh" 1.0.2 alt1

echo "==> [3/5] Обновление локального APT-репозитория..."
bash "$PROJ_DIR/scripts/build-repo.sh"

echo "==> [4/5] Отправка репозитория на сервер..."
bash "$PROJ_DIR/scripts/publish-repo.sh"

echo "==> [5/5] Сборка и проверка ISO..."
bash "$PROJ_DIR/scripts/build-release.sh" --iso --verify --foot
