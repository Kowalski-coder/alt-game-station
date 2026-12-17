#!/usr/bin/env bash
# Builds out/repo/ and syncs it to m73:/srv/storage/alt-game-station/repo/ via decky-new.
set -euo pipefail

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REMOTE="${1:-m73:/srv/storage/alt-game-station/repo/}"
SSH_OPTS="${SSH_OPTS:-ssh -J decky-new}"

bash "$PROJ_DIR/scripts/build-repo.sh" out/repo
$SSH_OPTS "${REMOTE%%:*}" "mkdir -p '${REMOTE#*:}'"
rsync -avz --delete -e "$SSH_OPTS" "$PROJ_DIR/out/repo/" "$REMOTE"
echo "Репозиторий опубликован: https://storage.deckyloader.ru/alt-game-station/repo/"
