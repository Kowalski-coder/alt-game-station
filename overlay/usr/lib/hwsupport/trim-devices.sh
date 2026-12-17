#!/usr/bin/env bash
# Выполняет TRIM для всех поддерживаемых смонтированных файловых систем (вызывается steamos-manager).
set -euo pipefail

exec fstrim -av
