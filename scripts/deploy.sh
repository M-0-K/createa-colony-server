#!/usr/bin/env bash
# Server auf ein Pack-Release bringen und (neu) starten. Die Welt (data/) bleibt erhalten.
#   scripts/deploy.sh            neuestes Release-Tag (v*)
#   scripts/deploy.sh v1.0.0     bestimmtes Tag (auch fuer Rollback)
#   scripts/deploy.sh main       aktueller Stand von main (zum Testen)
# Vor dem Update wird die Welt nach backups/ gesichert (abschaltbar mit SKIP_BACKUP=1).
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || { echo "FEHLER: .env fehlt - erst 'cp .env.example .env' und ausfuellen (docs/ADMIN.md)"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "FEHLER: lokale Aenderungen im Repo - bitte erst pruefen (git status). Abbruch."; exit 1
fi
mkdir -p data backups downloads

pack_sum() { [ -f dist/server.zip ] && sha256sum dist/server.zip | cut -d' ' -f1 || true; }
OLD_PACK="$(pack_sum)"
MC_WAS_UP="$(docker compose ps -q mc 2>/dev/null || true)"

# 1) Sicherung der Welt, bevor irgendetwas geaendert wird
if [ -d data/world ] && [ "${SKIP_BACKUP:-0}" != "1" ]; then
  echo "==> Welt sichern (backups/)"
  BACKUP_OK=""
  if [ -n "$MC_WAS_UP" ]; then
    # Der Backup-Container meldet einen Fehler (z. B. "tar: Permission denied") nur im Text,
    # sein Exit-Code ist trotzdem 0 - deshalb die Ausgabe pruefen, nicht nur den Exit-Code.
    if OUT="$(docker compose exec -T backup backup now 2>&1)"; then
      echo "$OUT" | sed 's/^/    /'
      echo "$OUT" | grep -qiE 'backup failed|error' || BACKUP_OK=1
    else
      echo "$OUT" | sed 's/^/    /'
    fi
  fi
  if [ -n "$BACKUP_OK" ]; then
    echo "    Backup ueber den Backup-Container erstellt"
  else
    # Server laeuft nicht (z. B. nach einem Absturz) oder der Backup-Container ist gescheitert:
    # Server sicher anhalten und den Ordner kopieren. Die Weltdateien gehoeren dem
    # Container-Benutzer (UID 1000), daher packt ein kurzer Hilfscontainer (root) das Archiv -
    # so braucht der Admin kein sudo. Das Archiv gehoert danach ihm.
    echo "    Backup-Container nicht nutzbar oder fehlgeschlagen - Server wird angehalten und data/world direkt kopiert"
    docker compose stop mc >/dev/null 2>&1 || true
    MC_WAS_UP=""   # startet unten ohnehin frisch mit dem neuen Pack
    NAME="vor-update-$(date +%F_%H%M%S).tgz"
    docker run --rm -v "$PWD/data:/data:ro" -v "$PWD/backups:/backups" alpine:3 \
      sh -c "tar -czf /backups/$NAME -C /data world && chown $(id -u):$(id -g) /backups/$NAME"
    echo "    backups/$NAME ($(du -h "backups/$NAME" | cut -f1))"
  fi
fi

# 2) gewuenschten Stand holen
git fetch --tags --prune --quiet origin
REF="${1:-$(git tag -l 'v*' --sort=-v:refname | head -n1)}"
REF="${REF:-main}"
if [ "$REF" = "main" ]; then
  git checkout --quiet main && git pull --quiet --ff-only origin main
else
  git -c advice.detachedHead=false checkout --quiet "refs/tags/$REF"
fi
echo "==> Stand: $REF ($(git rev-parse --short HEAD))"

# 3) Pack pruefen und bauen
echo "==> Pack pruefen und Server-Paket bauen"
python3 scripts/build_pack.py

# 4) Container starten; bei geaendertem Pack den laufenden Server neu starten,
#    sonst laeuft er mit dem alten Pack weiter (compose erkennt die neue server.zip nicht)
echo "==> Images holen und Container starten"
docker compose pull --quiet
docker compose up -d
if [ -n "$MC_WAS_UP" ] && [ "$OLD_PACK" != "$(pack_sum)" ]; then
  echo "==> Pack hat sich geaendert - Server wird neu gestartet (speichert die Welt vorher)"
  docker compose restart mc
fi

echo
echo "Fertig. Start verfolgen mit:  docker compose logs -f mc"
echo "Ein Start nach Pack-Wechsel dauert 5-15 Minuten; fertig bei 'Done (...)! For help, type \"help\"'."
