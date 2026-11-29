#!/usr/bin/env python3
"""Entfernt, was ein Spieler gerade mit Carry On traegt, aus seiner Spielerdatei.

Wofuer: Traegt ein Spieler einen Block, dessen Daten Carry On nicht verarbeiten kann
(z. B. einen Spawner), stuerzt der Server in jedem Tick ab - auch sofort wieder, sobald
der Spieler nach einem Neustart joint. Dieses Skript loescht nur den Carry-On-Eintrag
(NeoForge-Anhang "carryon:carry_on_data"). Inventar, Position usw. bleiben; der
getragene Block ist danach weg.

Nur bei GESTOPPTEM Server ausfuehren (sonst ueberschreibt der Server die Datei wieder).
Auf dem Server ueber den Wrapper aufrufen - der braucht kein sudo, weil er dieses Skript
in einem Container ausfuehrt (die Weltdateien gehoeren UID 1000):
    docker compose stop mc
    scripts/carryon-clear.sh Kampfwiener
    scripts/deploy.sh            (oder: docker compose start mc)

Ohne Namen werden alle Spieler geprueft. Vor jeder Aenderung entsteht eine Kopie
<uuid>.dat.vor-carryon-clear-<Zeit> in backups/carryon-clear/ (NICHT in der Welt: dort
haette der Backup-Container sie mitsichern wollen und waere an den Rechten gescheitert).
Braucht nur Python 3, keine Zusatzpakete.
"""
import argparse
import gzip
import json
import os
import shutil
import struct
import sys
import time
from pathlib import Path

ATTACH = b"neoforge:attachments"
CARRY = b"carryon:carry_on_data"
FIXED = {1: 1, 2: 2, 3: 4, 4: 8, 5: 4, 6: 8}


# --- minimales NBT (Rohbytes bleiben erhalten, damit sich sonst nichts aendert) ---
def read_payload(t, b, i):
    if t in FIXED:
        return b[i:i + FIXED[t]], i + FIXED[t]
    if t == 7:
        n = struct.unpack_from(">i", b, i)[0]
        return b[i:i + 4 + n], i + 4 + n
    if t == 8:
        n = struct.unpack_from(">H", b, i)[0]
        return b[i:i + 2 + n], i + 2 + n
    if t == 11 or t == 12:
        n = struct.unpack_from(">i", b, i)[0]
        size = 4 + n * (4 if t == 11 else 8)
        return b[i:i + size], i + size
    if t == 9:
        et, n = b[i], struct.unpack_from(">i", b, i + 1)[0]
        i += 5
        items = []
        for _ in range(n):
            v, i = read_payload(et, b, i)
            items.append(v)
        return ("list", et, items), i
    if t == 10:
        entries = []
        while True:
            et = b[i]
            i += 1
            if et == 0:
                return ["compound", entries], i
            n = struct.unpack_from(">H", b, i)[0]
            name = b[i + 2:i + 2 + n]
            i += 2 + n
            v, i = read_payload(et, b, i)
            entries.append([et, name, v])
    raise ValueError(f"unbekannter NBT-Typ {t} an Position {i}")


def write_payload(t, v):
    if t == 9:
        _, et, items = v
        return bytes([et]) + struct.pack(">i", len(items)) + b"".join(write_payload(et, x) for x in items)
    if t == 10:
        out = bytearray()
        for et, name, val in v[1]:
            out += bytes([et]) + struct.pack(">H", len(name)) + name + write_payload(et, val)
        return bytes(out) + b"\x00"
    return v


def load(path):
    raw = gzip.decompress(path.read_bytes())
    if raw[0] != 10:
        raise ValueError("keine NBT-Spielerdatei")
    n = struct.unpack_from(">H", raw, 1)[0]
    name = raw[3:3 + n]
    root, end = read_payload(10, raw, 3 + n)
    if write_payload(10, root) != raw[3 + n:end]:
        raise ValueError("NBT liess sich nicht verlustfrei einlesen - Abbruch, nichts geaendert")
    return name, root


def save(path, name, root):
    raw = b"\x0a" + struct.pack(">H", len(name)) + name + write_payload(10, root)
    path.write_bytes(gzip.compress(raw))


def strip_carry(root):
    for et, name, val in root[1]:
        if et == 10 and name == ATTACH:
            before = len(val[1])
            val[1] = [e for e in val[1] if e[1] != CARRY]
            return before != len(val[1])
    return False


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("spieler", nargs="*", help="Minecraft-Namen (leer = alle)")
    ap.add_argument("--data", default=str(Path(__file__).resolve().parent.parent / "data"),
                    help="Server-Datenordner (Standard: ./data neben scripts/)")
    ap.add_argument("--welt", default="world")
    ap.add_argument("--sicherung", help="Ordner fuer die Kopien (Standard: backups/carryon-clear neben data/)")
    ap.add_argument("--besitzer", help="UID:GID, dem die Kopien gehoeren sollen (Standard: wie das Original)")
    args = ap.parse_args()

    data = Path(args.data)
    pdir = data / args.welt / "playerdata"
    if not pdir.is_dir():
        sys.exit(f"FEHLER: {pdir} nicht gefunden")
    names = {}
    cache = data / "usercache.json"
    if cache.exists():
        names = {e["uuid"]: e["name"] for e in json.loads(cache.read_text(encoding="utf-8"))}

    if args.spieler:
        wanted = {s.lower() for s in args.spieler}
        uuids = [u for u, n in names.items() if n.lower() in wanted]
        missing = wanted - {names[u].lower() for u in uuids}
        if missing:
            sys.exit(f"FEHLER: nicht in usercache.json gefunden: {', '.join(sorted(missing))}")
        files = [pdir / f"{u}.dat" for u in uuids]
    else:
        files = sorted(pdir.glob("*.dat"))

    stamp = time.strftime("%Y%m%d-%H%M%S")
    sdir = Path(args.sicherung) if args.sicherung else data.parent / "backups" / "carryon-clear"
    changed = 0
    for f in files:
        who = names.get(f.stem, f.stem)
        if not f.exists():
            print(f"  {who}: keine Spielerdatei ({f.name})")
            continue
        name, root = load(f)
        if not strip_carry(root):
            print(f"  {who}: traegt nichts - unveraendert")
            continue
        sdir.mkdir(parents=True, exist_ok=True)
        backup = sdir / f"{f.name}.vor-carryon-clear-{stamp}"
        shutil.copy2(f, backup)
        st = f.stat()
        uid, gid = (int(x) for x in args.besitzer.split(":")) if args.besitzer else (st.st_uid, st.st_gid)
        try:  # Sicherung soll dem Admin (bzw. dem Besitzer des Originals) gehoeren, nicht root
            os.chown(backup, uid, gid)
            os.chown(sdir, uid, gid)
        except (AttributeError, PermissionError):
            pass
        save(f, name, root)
        load(f)  # Gegenprobe: neue Datei ist gueltig
        changed += 1
        print(f"  {who}: Carry-On-Eintrag entfernt (Sicherung: {backup})")
    print(f"Fertig: {changed} Spielerdatei(en) geaendert.")


if __name__ == "__main__":
    main()
