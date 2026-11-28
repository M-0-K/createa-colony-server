#!/usr/bin/env bash
# Sofort ein Backup der Welt anlegen (zusaetzlich zu den automatischen alle BACKUP_INTERVAL).
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose exec backup backup now
ls -lh backups | tail -n 5
