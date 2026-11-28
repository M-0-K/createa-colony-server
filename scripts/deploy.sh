#!/usr/bin/env bash
# Server auf ein Pack-Release bringen und (neu) starten.
#   scripts/deploy.sh            neuestes Release-Tag (v*)
#   scripts/deploy.sh v1.0.0     bestimmtes Tag (auch fuer Rollback)
#   scripts/deploy.sh main       aktueller Stand von main (zum Testen)
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || { echo "FEHLER: .env fehlt - erst 'cp .env.example .env' und ausfuellen (docs/ADMIN.md)"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "FEHLER: lokale Aenderungen im Repo - bitte erst pruefen (git status). Abbruch."; exit 1
fi

git fetch --tags --prune --quiet origin
REF="${1:-$(git tag -l 'v*' --sort=-v:refname | head -n1)}"
REF="${REF:-main}"
if [ "$REF" = "main" ]; then
  git checkout --quiet main && git pull --quiet --ff-only origin main
else
  git -c advice.detachedHead=false checkout --quiet "refs/tags/$REF"
fi
echo "==> Stand: $REF ($(git rev-parse --short HEAD))"

echo "==> Pack pruefen und Server-Paket bauen"
python3 scripts/build_pack.py

mkdir -p data backups downloads
echo "==> Images holen und Container starten"
docker compose pull --quiet
docker compose up -d

echo
echo "Fertig. Start verfolgen mit:  docker compose logs -f mc"
echo "Der erste Start laedt ~110 Mods und dauert 5-15 Minuten; fertig bei 'Done (...)! For help, type \"help\"'."
