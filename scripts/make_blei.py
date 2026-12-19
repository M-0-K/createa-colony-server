#!/usr/bin/env python3
"""Erzeugt das Datenpaket createa-blei: ein Blei fuer alle (Issue #8).

Im Pack bringen zwei Mods eigenes Blei mit: Create: The Factory Must Grow (tfmg)
und Create: Going Nuclear (goingnuclear). Die Tags c:ingots/lead usw. enthalten
schon beide, aber Going Nuclear verlangt in seinen Rezepten fest das eigene Blei
und erzeugt eigenes Erz. Dieses Skript liest die Mod-Jars der CurseForge-Instanz
und schreibt Rezept-, Loot- und Weltgen-Overrides:

* Rezepte (aller Mods), die Going-Nuclear-Blei als Zutat verlangen, nehmen den
  c:-Tag; Rezepte, die Going-Nuclear-Blei erzeugen, geben TFMG-Blei aus.
* Going-Nuclear-Bleierz droppt TFMG-Rohblei, das Erz entsteht in neuen Chunks
  nicht mehr (Biome-Modifier goingnuclear:lead_ore -> neoforge:none).
* Umwandlung 1:1 in der Steinsaege fuer Altbestaende, Waschen von zerstossenem Blei.

Aufruf (nach Mod-Updates erneut ausfuehren, Ergebnis committen):
    python scripts/make_blei.py "%USERPROFILE%/curseforge/minecraft/Instances/Create'a Colony (modified)/mods"
"""
import json
import shutil
import sys
import zipfile
from pathlib import Path

ZIEL = Path(__file__).resolve().parent.parent / "pack/overrides/server/world/datapacks/createa-blei"

# Going-Nuclear-Item -> (Tag fuer Zutaten, TFMG-Item fuer Ausgaben)
BLEI = {
    "goingnuclear:lead_ingot": ("c:ingots/lead", "tfmg:lead_ingot"),
    "goingnuclear:lead_block": ("c:storage_blocks/lead", "tfmg:lead_block"),
    "goingnuclear:raw_lead": ("c:raw_materials/lead", "tfmg:raw_lead"),
    "goingnuclear:lead_ore": ("c:ores/lead", "tfmg:lead_ore"),
    "goingnuclear:deepslate_lead_ore": ("c:ores/lead", "tfmg:deepslate_lead_ore"),
}
# Bloecke, deren Loot-Tabelle Rohblei droppt (Behutsamkeit droppt weiter das Erz selbst)
LOOT = ["goingnuclear:lead_ore", "goingnuclear:deepslate_lead_ore"]


def umschreiben(knoten, zutat=False):
    """Ersetzt Going-Nuclear-Blei: in Zutaten durch den Tag, in Ausgaben durch TFMG."""
    geaendert = False
    if isinstance(knoten, dict):
        if knoten.get("item") in BLEI and "tag" not in knoten:
            knoten["tag"] = BLEI[knoten.pop("item")][0]
            geaendert = True
        if knoten.get("id") in BLEI:
            knoten["id"] = BLEI[knoten["id"]][1]
            geaendert = True
        for k, v in knoten.items():
            geaendert |= umschreiben(v)
    elif isinstance(knoten, list):
        for v in knoten:
            geaendert |= umschreiben(v)
    return geaendert


def schreiben(pfad, daten):
    pfad = ZIEL / pfad
    pfad.parent.mkdir(parents=True, exist_ok=True)
    pfad.write_text(json.dumps(daten, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    mods = Path(sys.argv[1])
    jars = sorted(mods.glob("*.jar"))
    if not any(j.name.startswith("goingnuclear") for j in jars):
        sys.exit(f"Kein goingnuclear-*.jar in {mods}")
    if ZIEL.exists():
        shutil.rmtree(ZIEL)

    rezepte = 0
    erz_modifier = []
    for jar in jars:
        with zipfile.ZipFile(jar) as z:
            for name in z.namelist():
                if not (name.startswith("data/") and name.endswith(".json")):
                    continue
                teile = name.split("/")
                if jar.name.startswith("goingnuclear") and "/neoforge/biome_modifier/" in name \
                        and '"goingnuclear:lead_ore"' in z.read(name).decode("utf-8", "ignore"):
                    erz_modifier.append(name)
                if len(teile) < 4 or teile[2] not in ("recipe", "loot_table"):
                    continue
                text = z.read(name).decode("utf-8", "ignore")
                if not any(f'"{i}"' in text for i in BLEI):
                    continue
                daten = json.loads(text)
                if teile[2] == "recipe":
                    if umschreiben(daten):
                        schreiben(name, daten)
                        rezepte += 1
                        print(f"Rezept   {teile[1]}:{'/'.join(teile[3:])[:-5]}  ({jar.name})")
                elif f"{teile[1]}:{teile[-1][:-5]}" in LOOT:
                    # nur das Rohblei tauschen, nicht den Erzblock bei Behutsamkeit
                    text = text.replace('"goingnuclear:raw_lead"', '"tfmg:raw_lead"')
                    schreiben(name, json.loads(text))
                    print(f"Loot     {teile[1]}:{'/'.join(teile[3:])[:-5]}")

    # Going-Nuclear-Bleierz nicht mehr generieren: den Biome-Modifier der Mod am selben Pfad ersetzen.
    # Bis 0.512 lag er unter data/neoforge/biome_modifier/, wo NeoForge nicht liest (Erz entstand nie);
    # ab 0.612 unter data/goingnuclear/neoforge/biome_modifier/.
    if not erz_modifier:
        sys.exit("Kein Biome-Modifier mit goingnuclear:lead_ore im goingnuclear-Jar gefunden")
    for name in erz_modifier:
        schreiben(name, {"type": "neoforge:none"})
        print(f"Weltgen  {name}")

    # Altbestaende 1:1 in der Steinsaege umwandeln (in der Werkbank kollidiert ein einzelner
    # Barren/Block mit TFMGs Zerlegen per Tag: Barren -> 9 Nuggets, Block -> 9 Barren)
    for alt, (_, neu) in BLEI.items():
        schreiben(f"data/createa/recipe/blei/{alt.split(':')[1]}.json", {
            "type": "minecraft:stonecutting",
            "ingredient": {"item": alt},
            "result": {"id": neu, "count": 1},
        })
    # Zerstossenes Blei waschen (Create hat dafuer nur Rezepte fuer andere Blei-Mods)
    schreiben("data/createa/recipe/blei/splashing_crushed_raw_lead.json", {
        "type": "create:splashing",
        "ingredients": [{"item": "create:crushed_raw_lead"}],
        "results": [{"id": "tfmg:lead_nugget", "count": 9}],
    })
    schreiben("pack.mcmeta", {"pack": {
        "pack_format": 48,
        "description": "Create'a Colony: ein Blei fuer alle (TFMG), Going-Nuclear-Blei umgeleitet",
    }})
    print(f"{rezepte} Rezepte umgeschrieben -> {ZIEL}")


if __name__ == "__main__":
    main()
