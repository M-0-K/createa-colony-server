#!/usr/bin/env python3
"""Baut aus pack/ die CurseForge-Pakete fuer Client und Server und prueft die Kompatibilitaet.

  python3 scripts/build_pack.py --check     nur pruefen (Exit-Code 1 bei Fehlern)
  python3 scripts/build_pack.py             pruefen und dist/ bauen
  python3 scripts/build_pack.py --modlist   zusaetzlich docs/modlist.md neu schreiben

Ergebnis in dist/:
  <slug>-client-<version>.zip   Import in CurseForge-App / Prism Launcher
  <slug>-server-<version>.zip   fuer den Server (gleiche Version, ohne Client-Mods)
  server.zip                    Kopie des Server-Pakets mit festem Namen fuer docker-compose

Nur Standardbibliothek, laeuft mit Python >= 3.8 (Ubuntu, GitHub Actions, Windows).
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import shutil
import struct
import subprocess
import sys
import tarfile
import zipfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PACK = ROOT / "pack"
DIST = ROOT / "dist"
BUILTIN = {"minecraft", "neoforge", "forge", "java", "javafml"}
SIDES = {"both", "client", "server"}


def load(name: str):
    return json.loads((PACK / name).read_text(encoding="utf-8"))


def side_set(mods: list[dict], target: str) -> list[dict]:
    return [m for m in mods if m["side"] in ("both", target)]


def provided(mods: list[dict]) -> dict[str, str]:
    out: dict[str, str] = {}
    for m in mods:
        for mid in m.get("modIds", []):
            out.setdefault(mid, m["name"])
    return out


def versions_of(mods: list[dict], pack: dict) -> dict[str, str]:
    out = {"minecraft": pack["minecraft"], "neoforge": pack["loader"].split("-", 1)[-1]}
    for m in mods:
        for mid, v in (m.get("modVersions") or {}).items():
            out.setdefault(mid, v)
    return out


# ---- Maven-Versionen und -Bereiche (so wie NeoForge sie auswertet, vereinfacht) ----
_QUAL = {"snapshot": -5, "alpha": -4, "a": -4, "beta": -3, "b": -3, "milestone": -2, "m": -2,
         "rc": -1, "cr": -1, "pre": -1, "": 0, "final": 0, "ga": 0, "release": 0, "sp": 1}


def _tokens(v: str) -> list:
    import re
    v = v.lower().split("+", 1)[0]          # Build-Metadaten (+mc1.21.1) zaehlen nicht
    out = []
    for part in re.findall(r"\d+|[a-z]+", v):
        out.append((1, int(part)) if part.isdigit() else (0, _QUAL.get(part, -6)))
    while out and out[-1] == (1, 0):
        out.pop()
    return out


def vcmp(a: str, b: str) -> int:
    ta, tb = _tokens(a), _tokens(b)
    for i in range(max(len(ta), len(tb))):
        x = ta[i] if i < len(ta) else (0, 0) if (i < len(tb) and tb[i][0] == 0) else (1, 0)
        y = tb[i] if i < len(tb) else (0, 0) if (i < len(ta) and ta[i][0] == 0) else (1, 0)
        if x != y:
            # Zahl schlaegt Qualifier ("1.0.1" > "1.0-beta"); fehlende Stelle = Release
            if x[0] != y[0]:
                return 1 if x[0] > y[0] else -1
            return 1 if x[1] > y[1] else -1
    return 0


def in_range(version: str, spec: str) -> bool | None:
    """True/False, oder None wenn der Bereich nicht auswertbar ist."""
    import re
    spec = spec.strip()
    if not spec or spec in ("*", "[*,)"):
        return True
    if not spec[0] in "[(":
        return vcmp(version, spec) >= 0 if spec[0].isdigit() else None   # "1.2" = mindestens
    ok_any = False
    for group in re.findall(r"[\[(][^\])]*[\])]", spec):
        lo_b, hi_b, body = group[0], group[-1], group[1:-1]
        if "," not in body:                  # [1.0] = genau diese Version
            if "*" in body:
                return None
            ok_any |= vcmp(version, body.strip()) == 0
            continue
        lo, hi = (s.strip() for s in body.split(",", 1))
        if "*" in lo or "*" in hi:
            return None
        ok = True
        if lo:
            c = vcmp(version, lo)
            ok &= c > 0 or (c == 0 and lo_b == "[")
        if hi:
            c = vcmp(version, hi)
            ok &= c < 0 or (c == 0 and hi_b == "]")
        ok_any |= ok
    return ok_any


def check(pack: dict, data: dict) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []
    mods = data["mods"]

    if data.get("minecraft") != pack["minecraft"]:
        errors.append(f"mods.json ist fuer Minecraft {data.get('minecraft')}, pack.json sagt {pack['minecraft']}")
    if data.get("loader") != pack["loader"]:
        warnings.append(f"mods.json-Loader {data.get('loader')} <> pack.json {pack['loader']}")

    seen: dict[int, str] = {}
    for m in mods:
        if m["side"] not in SIDES:
            errors.append(f"{m['name']}: unbekannte side '{m['side']}'")
        if m["projectID"] in seen:
            errors.append(f"projectID {m['projectID']} doppelt: {seen[m['projectID']]} / {m['name']}")
        seen[m["projectID"]] = m["name"]
        if m.get("clientOnlyHint") and m["side"] == "both":
            warnings.append(f"{m['name']} meldet sich als reine Client-Mod, steht aber auf 'both'")

    removed = {r["projectID"]: r["name"] for r in load("remove.json")}
    for m in mods:
        if m["projectID"] in removed:
            errors.append(f"{m['name']} steht in remove.json, ist aber noch in mods.json")
    for a in load("add.json"):
        if a["projectID"] not in seen:
            errors.append(f"{a['name']} aus add.json fehlt in mods.json (export-pack.ps1 neu laufen lassen)")

    for target, want_sides in (("client", {"BOTH", "CLIENT"}), ("server", {"BOTH", "SERVER"})):
        group = [m for m in side_set(mods, target) if m["kind"] == "mod"]
        have = provided(group)
        vers = versions_of(group, pack)
        for m in group:
            for d in m.get("dependencies", []):
                if d["side"] not in want_sides:
                    continue
                dep, rng = d["modId"], d.get("range", "")
                present = dep in have or dep in ("minecraft", "neoforge")
                ver = vers.get(dep)
                fits = in_range(ver, rng) if (present and ver) else None
                if d["type"] == "required":
                    if dep in BUILTIN - {"minecraft", "neoforge"}:
                        continue
                    if not present:
                        owner = next((x for x in mods if dep in x.get("modIds", [])), None)
                        hint = f" (steckt in '{owner['name']}', das ist side={owner['side']})" if owner else ""
                        errors.append(f"[{target}] {m['name']} braucht '{dep}' {rng}, fehlt{hint}")
                    elif fits is False and dep == "minecraft":
                        # Viele 1.21.1-Builds schreiben versehentlich [1.21,1.21.1); NeoForge laedt sie trotzdem
                        # (im Spiel-Log geprueft). Deshalb nur Hinweis.
                        warnings.append(f"[{target}] {m['name']} gibt Minecraft {rng} an (Schreibfehler des Autors, laedt trotzdem)")
                    elif fits is False:
                        errors.append(f"[{target}] {m['name']} braucht '{dep}' {rng}, vorhanden ist {ver}")
                    elif fits is None and rng and not ver:
                        warnings.append(f"[{target}] {m['name']} braucht '{dep}' {rng}; Version von '{dep}' unbekannt")
                elif d["type"] in ("incompatible", "discouraged") and dep in have:
                    hit = True if not rng else fits
                    if hit is False:
                        continue                      # vorhandene Version liegt ausserhalb des Konfliktbereichs
                    what = "inkompatibel mit" if d["type"] == "incompatible" else "raet ab von"
                    msg = f"[{target}] {m['name']} ist {what} '{dep}' {rng or '(alle Versionen)'} - vorhanden: {have[dep]} {ver or ''}".rstrip()
                    if hit is None:
                        msg += " (Version nicht pruefbar)"
                    (errors if d["type"] == "incompatible" and hit is True else warnings).append(msg)
    return errors, warnings


def manifest(pack: dict, mods: list[dict], target: str) -> dict:
    return {
        "minecraft": {
            "version": pack["minecraft"],
            "modLoaders": [{"id": pack["loader"], "primary": True}],
            "recommendedRam": pack.get("recommendedRamMB"),
        },
        "manifestType": "minecraftModpack",
        "manifestVersion": 1,
        "name": pack["name"] + (" (Server)" if target == "server" else ""),
        "version": pack["version"],
        "author": pack.get("author", ""),
        "files": [{"projectID": m["projectID"], "fileID": m["fileID"], "required": True}
                  for m in sorted(side_set(mods, target), key=lambda m: m["projectID"])],
        "overrides": "overrides",
    }


def modlist_html(mods: list[dict]) -> str:
    rows = "\n".join(f"<li>{m['name']} ({m['fileName']})</li>" for m in sorted(mods, key=lambda m: m['name'].lower()))
    return f"<ul>\n{rows}\n</ul>\n"


# ---- Profilbild (assets/profilbild.png, gezeichnet von make_icon.py) ----
PROFILBILD = ROOT / "assets" / "profilbild.png"
PROFILBILD_ZIP = "Profilbild.png"   # Name im Profilordner, Profil-Update.ps1 traegt ihn in CurseForge ein


def png_text(path: Path, key: str) -> str | None:
    """Wert eines tEXt-Felds einer PNG-Datei (ohne Pillow)."""
    data = path.read_bytes()
    pos = 8
    while pos + 8 <= len(data):
        length, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + length]
        if kind == b"tEXt":
            k, _, v = body.partition(b"\0")
            if k.decode("latin-1") == key:
                return v.decode("latin-1")
        elif kind == b"zTXt":
            k, _, v = body.partition(b"\0")
            if k.decode("latin-1") == key:
                return zlib.decompress(v[1:]).decode("latin-1")
        pos += 12 + length
    return None


def profilbild_fehler(pack: dict) -> str | None:
    if not PROFILBILD.exists():
        return f"{PROFILBILD.relative_to(ROOT).as_posix()} fehlt - 'python scripts/make_icon.py' ausfuehren"
    got = png_text(PROFILBILD, "createa-version")
    if got != pack["version"]:
        return (f"{PROFILBILD.relative_to(ROOT).as_posix()} zeigt Version {got}, pack.json hat {pack['version']}"
                " - 'python scripts/make_icon.py' ausfuehren und committen")
    return None


# ---- Hilfsdateien fuer Profil-Update.ps1 (im Client-ZIP) ----
REF_NAME = "Profil-Update-Referenz.json"
NOT_PACK = {"options.txt", "Profil-Update.ps1", "Profil-Update.cmd"}   # nicht als Pack-Configs vergleichen


def short_hash(data: bytes) -> str:
    """Pruefsumme ohne CR (CRLF/LF egal), gleiche Rechnung wie Hash-Datei in Profil-Update.ps1."""
    return hashlib.sha256(data.replace(b"\r", b"")).hexdigest()[:16]


def options_map(data: bytes) -> dict[str, str]:
    out = {}
    for line in data.decode("utf-8").splitlines():
        k, sep, v = line.partition(":")
        if sep and k:
            out[k] = v
    return out


def client_state(files: dict[str, bytes]) -> dict:
    """files: Pfad im Profil -> Inhalt (common + client)."""
    return {"dateien": {k: short_hash(v) for k, v in sorted(files.items()) if k not in NOT_PACK},
            "optionen": options_map(files["options.txt"]) if "options.txt" in files else {}}


def client_files_worktree() -> dict[str, bytes]:
    files = {}
    for side in ("common", "client"):
        base = PACK / "overrides" / side
        for f in sorted(base.rglob("*")) if base.exists() else []:
            if f.is_file():
                files[f.relative_to(base).as_posix()] = f.read_bytes()
    return files


def client_files_tag(tag: str) -> tuple[str, dict[str, bytes]] | None:
    """(Pack-Version, Dateien) eines Release-Tags aus Git, None wenn Git/Tag fehlt."""
    try:
        raw = subprocess.run(["git", "-C", str(ROOT), "archive", "--format=tar", tag, "pack/pack.json", "pack/overrides"],
                             capture_output=True, check=True).stdout
    except (OSError, subprocess.CalledProcessError):
        return None
    files, version = {}, None
    with tarfile.open(fileobj=io.BytesIO(raw)) as t:
        for m in t.getmembers():
            if not m.isfile():
                continue
            data = t.extractfile(m).read()
            parts = m.name.split("/")
            if m.name == "pack/pack.json":
                version = json.loads(data.decode("utf-8"))["version"]
            elif len(parts) > 3 and parts[2] in ("common", "client"):
                files["/".join(parts[3:])] = data
    return (version, files) if version else None


def reference(pack: dict) -> dict:
    """Pruefsummen der Pack-Configs und Tasten jeder Version. Damit erkennt Profil-Update.ps1,
    was der Spieler selbst geaendert hat (weicht vom Pack seiner alten Version ab)."""
    versions = {}
    try:
        tags = subprocess.run(["git", "-C", str(ROOT), "tag", "-l", "v*"], capture_output=True, text=True, check=True).stdout.split()
    except (OSError, subprocess.CalledProcessError):
        tags = []
    for tag in tags:
        got = client_files_tag(tag)
        if got:
            versions[got[0]] = client_state(got[1])
    if not tags:
        print("  WARNUNG: keine Release-Tags (git fetch --tags?) - Profil-Update kennt nur die aktuelle Version")
    versions[pack["version"]] = client_state(client_files_worktree())
    return {"pack": pack["name"], "server": pack.get("serverAddress", ""), "versionen": versions}


def nbt_string(s: str) -> bytes:
    b = s.encode("utf-8")
    return struct.pack(">H", len(b)) + b


def servers_dat(pack: dict) -> bytes:
    """Serverliste (unkomprimiertes NBT) mit dem Pack-Server als einzigem Eintrag."""
    entry = (b"\x08" + nbt_string("ip") + nbt_string(pack["serverAddress"])
             + b"\x08" + nbt_string("name") + nbt_string(pack["name"]) + b"\x00")
    return b"\x0a" + nbt_string("") + b"\x09" + nbt_string("servers") + b"\x0a" + struct.pack(">i", 1) + entry + b"\x00"


def build(pack: dict, data: dict) -> list[Path]:
    DIST.mkdir(exist_ok=True)
    out = []
    for target, folders in (("client", ("common", "client")), ("server", ("common", "server"))):
        group = side_set(data["mods"], target)
        path = DIST / f"{pack['slug']}-{target}-{pack['version']}.zip"
        with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr("manifest.json", json.dumps(manifest(pack, data["mods"], target), indent=2, ensure_ascii=False))
            z.writestr("modlist.html", modlist_html(group))
            for folder in folders:
                base = PACK / "overrides" / folder
                if not base.exists():
                    continue
                for f in sorted(base.rglob("*")):
                    if f.is_file():
                        z.write(f, "overrides/" + f.relative_to(base).as_posix())
            if target == "client":
                z.write(PROFILBILD, "overrides/" + PROFILBILD_ZIP)
                z.writestr("overrides/" + REF_NAME, json.dumps(reference(pack), ensure_ascii=False, separators=(",", ":")))
                if pack.get("serverAddress"):
                    z.writestr("overrides/servers.dat", servers_dat(pack))
        out.append(path)
        print(f"  {path.relative_to(ROOT)}  ({len(group)} Eintraege, {path.stat().st_size // 1024} KB)")
    # feste Namen: server.zip fuer docker-compose, <slug>-client.zip fuer den Download-Link "releases/latest/download/..."
    shutil.copyfile(out[1], DIST / "server.zip")
    shutil.copyfile(out[0], DIST / f"{pack['slug']}-client.zip")
    shutil.copyfile(out[1], DIST / f"{pack['slug']}-server.zip")
    return out


def write_modlist(pack: dict, data: dict) -> None:
    label = {"both": "Client + Server", "client": "nur Client", "server": "nur Server"}
    lines = [
        "---",
        "layout: default",
        "title: Modliste",
        "---",
        "",
        "# Modliste",
        "",
        f"{pack['name']} {pack['version']} - Minecraft {pack['minecraft']}, {pack['loader']}.",
        "Erzeugt von `scripts/build_pack.py --modlist`, nicht von Hand aendern.",
        "",
        "| Mod | Datei | Seite | CurseForge |",
        "|---|---|---|---|",
    ]
    for m in sorted(data["mods"], key=lambda m: m["name"].lower()):
        lines.append(f"| {m['name']} | `{m['fileName']}` | {label[m['side']]} | "
                     f"[{m['projectID']}](https://www.curseforge.com/projects/{m['projectID']}) |")
    (ROOT / "docs" / "modlist.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("  docs/modlist.md aktualisiert")


# GLFW-Tastennamen (US-Lage) -> Beschriftung auf deutscher QWERTZ-Tastatur
_DE_KEYS = {"z": "Y", "y": "Z", "semicolon": "Ö", "apostrophe": "Ä", "left.bracket": "Ü", "grave.accent": "^",
            "period": ".", "comma": ",", "minus": "ß", "slash": "-", "equal": "´", "backslash": "#",
            "keypad.multiply": "Num *", "keypad.add": "Num +", "keypad.subtract": "Num -",
            "left.alt": "linke Alt", "left.shift": "linke Shift", "left.control": "linke Strg", "space": "Leertaste",
            "caps.lock": "Feststelltaste",
            "unknown": "–"}
_MODS = {"SHIFT": "Shift", "CONTROL": "Strg", "ALT": "Alt"}


def key_label(token: str) -> str:
    base, _, mod = token.partition(":")
    name = base.split(".", 2)[-1] if base.startswith("key.keyboard.") else base.replace("key.mouse.", "Maus ")
    label = _DE_KEYS.get(name, name.upper() if len(name) == 1 else name)
    if label == "–":
        return "nicht belegt"
    return f"{_MODS.get(mod, mod)} + {label}" if mod else label


def keys_table() -> str:
    data = load("keybinds.json")["overrides"]
    rows = ["| Aktion | vorher | jetzt (deutsche Tastatur) |", "|---|---|---|"]
    for k in data.values():
        old, new = key_label(k["was"]), key_label(k["key"])
        rows.append(f"| {k['label']} | `{old}` | " + ("nicht belegt" if new == "nicht belegt" else f"**`{new}`**") + " |")
    return "\n".join(rows)


def render_docs(pack: dict) -> None:
    repo = pack.get("repository", "OWNER/REPO")
    owner, _, name = repo.partition("/")
    values = {
        "NAME": pack["name"], "SERVER": pack.get("serverAddress", "mc.example.com"), "VERSION": pack["version"],
        "MC": pack["minecraft"], "LOADER": pack["loader"].split("-", 1)[-1],
        "RAM_GB": str(pack.get("recommendedRamMB", 8192) // 1024), "RAM_MB": str(pack.get("recommendedRamMB", 8192)),
        "REPO_URL": f"https://github.com/{repo}",
        "RELEASES": f"https://github.com/{repo}/releases",
        "DOWNLOAD": f"https://github.com/{repo}/releases/latest/download/{pack['slug']}-client.zip",
        "KEYS_TABLE": keys_table(),
    }
    tpl = (ROOT / "docs" / "_spieler.md").read_text(encoding="utf-8")

    def fill(prefix: str) -> str:
        text = tpl.replace("{{DOCS}}", prefix)
        for k, v in values.items():
            text = text.replace("{{" + k + "}}", v)
        return text

    page = ("---\nlayout: default\ntitle: Mitspielen\n---\n\n"
            "<!-- Erzeugt aus docs/_spieler.md von scripts/build_pack.py --docs. Nicht von Hand aendern. -->\n\n" + fill(""))
    (ROOT / "docs" / "index.md").write_text(page, encoding="utf-8")

    readme_path = ROOT / "README.md"
    readme = readme_path.read_text(encoding="utf-8")
    start, end = "<!-- SPIELER:START -->", "<!-- SPIELER:END -->"
    if start in readme and end in readme:
        body = fill("docs/").replace(f"# Mitspielen: {pack['name']}", "## Mitspielen", 1)
        body = "\n".join(("#" + l) if l.startswith("## ") and not l.startswith("## Mitspielen") else l for l in body.splitlines())
        head, rest = readme.split(start, 1)
        _, tail = rest.split(end, 1)
        readme_path.write_text(f"{head}{start}\n<!-- Erzeugt aus docs/_spieler.md - dort aendern, dann: python3 scripts/build_pack.py --docs -->\n\n{body}\n{end}{tail}", encoding="utf-8")
    print("  docs/index.md und README.md (Spieler-Abschnitt) aktualisiert")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true", help="nur pruefen, nichts bauen")
    ap.add_argument("--modlist", action="store_true", help="docs/modlist.md neu schreiben")
    ap.add_argument("--docs", action="store_true", help="docs/modlist.md, docs/index.md und README-Spielerteil neu schreiben")
    args = ap.parse_args()

    pack, data = load("pack.json"), load("mods.json")
    errors, warnings = check(pack, data)
    bild = profilbild_fehler(pack)
    if bild:
        errors.append(bild)
    c, s = len(side_set(data["mods"], "client")), len(side_set(data["mods"], "server"))
    print(f"Pruefung {pack['name']} {pack['version']}: Client {c} Eintraege, Server {s} Eintraege")
    for w in warnings:
        print(f"  WARNUNG: {w}")
    for e in errors:
        print(f"  FEHLER:  {e}")
    if errors:
        print(f"{len(errors)} Fehler - nichts gebaut.")
        return 1
    print("  OK: alle Pflicht-Abhaengigkeiten erfuellt, keine harte Inkompatibilitaet, Server-Mods = Client-Mods in gleicher Datei-Version")
    if args.modlist or args.docs:
        write_modlist(pack, data)
    if args.docs:
        render_docs(pack)
    if not args.check:
        build(pack, data)
    return 0


if __name__ == "__main__":
    sys.exit(main())
