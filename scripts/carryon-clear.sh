#!/usr/bin/env bash
# Getragenen Carry-On-Block aus Spielerdateien entfernen - ohne sudo.
# Die Weltdateien gehoeren dem Container-Benutzer (UID 1000); deshalb laeuft
# carryon-clear.py in einem kurzen Python-Container mit data/ als Mount.
#   scripts/carryon-clear.sh Kampfwiener     einen Spieler bereinigen
#   scripts/carryon-clear.sh                 alle Spieler pruefen
# Nur bei gestopptem Server (docker compose stop mc). Siehe docs/ADMIN.md, Abschnitt 7.1.
set -euo pipefail
cd "$(dirname "$0")/.."

[ -d data ] || { echo "FEHLER: data/ nicht gefunden (im Repo-Ordner des Servers ausfuehren)"; exit 1; }
if [ -n "$(docker compose ps -q mc 2>/dev/null || true)" ]; then
  echo "FEHLER: Der Server laeuft noch - erst 'docker compose stop mc', sonst ueberschreibt er die Aenderung."; exit 1
fi

# Sicherungskopien landen in backups/carryon-clear/ und gehoeren danach dem aufrufenden Benutzer.
mkdir -p backups
docker run --rm -v "$PWD/data:/data" -v "$PWD/backups:/backups" \
  -v "$PWD/scripts/carryon-clear.py:/carryon-clear.py:ro" \
  python:3.12-alpine python -I /carryon-clear.py --data /data \
  --sicherung /backups/carryon-clear --besitzer "$(id -u):$(id -g)" "$@"
