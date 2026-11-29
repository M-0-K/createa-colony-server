---
layout: default
title: Mitspielen
---

<!-- Erzeugt aus docs/_spieler.md von scripts/build_pack.py --docs. Nicht von Hand aendern. -->

# Mitspielen: Create'a Colony (modified)

| | |
|---|---|
| **Server-Adresse** | `mc.mtm-elcetric.uk` |
| **Pack-Version** | 1.1.0 |
| **Minecraft** | 1.21.1 mit NeoForge 21.1.268 |
| **Arbeitsspeicher fürs Spiel** | 8 GB |

**[⬇ Modpack herunterladen (Client-ZIP, Version 1.1.0)](https://github.com/M-0-K/createa-colony-server/releases/latest/download/createa-colony-client.zip)** · [alle Versionen](https://github.com/M-0-K/createa-colony-server/releases)

## 1. Was du brauchst

- **Minecraft Java Edition** (gekauft, mit Microsoft-Konto)
- **CurseForge-App**: <https://www.curseforge.com/download/app>. Java und Minecraft-Launcher bringt sie selbst mit.
- PC mit **mindestens 16 GB RAM**; davon bekommt das Spiel 8 GB. Etwa 3 GB freier Speicherplatz.
- Dein **Minecraft-Name auf der Whitelist**: Schick ihn dem Admin, sonst kommst du nicht auf den Server.

## 2. Modpack herunterladen

Lade oben die **Client-ZIP** herunter. **Nicht entpacken.** Die ZIP enthält keine Mods, sondern nur die Liste, die CurseForge dann selbst herunterlädt, plus Einstellungen und Tastenbelegung.

## 3. In CurseForge importieren

1. CurseForge öffnen und links **Minecraft** wählen.
2. Oben rechts **„+ Create Custom Profile“** (Benutzerdefiniertes Profil erstellen) anklicken.
3. Im Fenster unten auf **„Import“** klicken und die heruntergeladene ZIP auswählen.
4. Warten, bis alle Mods geladen sind (je nach Internet ein paar Minuten).
5. **Arbeitsspeicher einstellen:** Beim Profil auf **⋮ → Profile Options** gehen, „Use System Memory Settings“ ausschalten und **8192 MB** einstellen.
   Mit weniger stürzt das Spiel beim Betreten der Welt ab (`OutOfMemoryError`).
6. **Play** drücken. Der erste Start dauert 2–5 Minuten.

> Lieber **Prism Launcher**? Dort geht es über *Instanz hinzufügen → Importieren → ZIP-Datei*. Prism meldet manchmal Mods, die man im Browser selbst herunterladen muss; folge dann dem angezeigten Link.

## 4. Auf den Server

**Mehrspieler → Server hinzufügen** → Adresse **`mc.mtm-elcetric.uk`** → Fertig → Beitreten.

Beim ersten Betreten lädt die Welt eine Weile, das ist bei so vielen Mods normal.

## 5. Tastenbelegung

Das Pack bringt eine aufgeräumte Tastenbelegung mit, damit sich keine Tasten doppelt belegen. Geändert gegenüber dem Standard:

| Aktion | vorher | jetzt (deutsche Tastatur) |
|---|---|---|
| Kreativ-Hotbar speichern | `C` | nicht belegt |
| Kreativ-Hotbar laden | `X` | nicht belegt |
| Shader neu laden | `R` | nicht belegt |
| Shader auswählen | `O` | **`Shift + K`** |
| Minimap vergrößern | `Y` | nicht belegt |
| Neuer Wegpunkt | `B` | **`N`** |
| Effortless Building: Rückgängig | `Y` | **`Strg + Z`** |
| Effortless Building: Wiederholen | `Z` | **`Strg + Y`** |
| Effortless Building: Radialmenü | `linke Alt` | **`^`** |
| Effortless Building: Modifikatoren | `Num +` | **`Num *`** |
| Bauzauberstab: Void-Sack | `M` | **`.`** |
| Curios-Inventar | `G` | **`Ä`** |
| TaCZ: Nahkampf | `V` | **`X`** |
| TaCZ: Waffe umbauen | `Y` | **`Ö`** |
| Open Parties and Claims: Menü | `Ä` | **`,`** |

Gleiche Tasten, die nur in verschiedenen Situationen wirken (z. B. TaCZ-Tasten nur mit Waffe in der Hand, TFMG-Tasten nur im Fahrzeug, JEI-Tasten nur im Rezeptfenster), sind absichtlich so.
Ändern kannst du alles unter *Optionen → Steuerung → Tastenbelegung*; dort zeigt Minecraft die Taste so an, wie sie auf deiner Tastatur heißt.

**Shader:** Iris ist dabei, mit BSL und Complementary Reimagined. **K** schaltet Shader an und aus, **Shift + K** öffnet die Auswahl. Bei Rucklern als Erstes die Shader ausschalten.

**Distant Horizons (Weitsicht):** Ist im Pack, aber **ab Werk ausgeschaltet**, weil es auf schwächeren PCs ruckelt. Einschalten: *Optionen* → Knopf **„DH“** neben dem FOV-Regler → **„Enable Rendering“** an. Die Einstellung bleibt gespeichert. Die Zahl der Rechen-Threads wählt DH jetzt passend zu deinem PC selbst.

## 6. Chunks geladen halten (Claims)

Mit **Open Parties and Claims** beanspruchst du Chunks für dich (andere Spieler können dort nichts abbauen) und kannst sie **geladen halten**, damit Farmen, Create-Maschinen und deine Kolonie weiterlaufen, wenn niemand in der Nähe ist.

- **Menü:** Taste **,** (Komma) öffnet Open Parties and Claims. Dort legst du auch eine **Party** an und lädst Mitspieler ein; Party-Mitglieder dürfen in euren Chunks bauen.
- **Weltkarte** (Xaero's World Map): Rechtsklick auf einen Chunk, dann im Menü *Claim* bzw. *Forceload* wählen.
- **Befehle** für den Chunk, in dem du stehst: `/oclaims claim`, danach `/oclaims forceload`. Rückgängig mit `/oclaims unforceload` bzw. `/oclaims unclaim`.
- Jeder Spieler darf **10 Chunks** geladen halten (beanspruchen bis zu 500). Sie bleiben auch geladen, **wenn du offline bist**.
- Bitte nur laden, was wirklich laufen muss: Jeder geladene Chunk kostet den Server Leistung.

## 7. Spielzeit und Tode

In der **Tab-Liste** (Taste Tab gedrückt halten) steht hinter jedem Namen die Spielzeit, rechts in der **Seitenleiste** stehen die Tode. Mit `/trigger statistik` siehst du im Chat deine eigenen Werte: Spielzeit, Tode, besiegte Mobs und gelaufene Kilometer. Gezählt wird seit Pack 1.1.0.

## 8. Updates

Wenn der Admin eine neue Version ankündigt:

1. Neue Client-ZIP herunterladen ([Download](https://github.com/M-0-K/createa-colony-server/releases/latest/download/createa-colony-client.zip)) und wie oben **als neues Profil importieren**.
2. Arbeitsspeicher wieder auf 8192 MB stellen.
3. Altes Profil löschen. Deine Welt liegt auf dem Server, da geht nichts verloren.

Server und Client müssen **dieselbe Version** haben, sonst lehnt der Server die Verbindung ab („Mod rejections“, „Incompatible mod set“).

## 9. Wenn etwas nicht geht

| Problem | Lösung |
|---|---|
| Profil verschwindet direkt nach dem Import / „Initialisieren“ | Die Internetverbindung ist während des Imports kurz abgerissen; CurseForge bricht dann ab und löscht das Profil. Mit stabiler Verbindung (am besten LAN-Kabel, kein VPN-Wechsel) erneut importieren. Den Grund zeigt die Logdatei unter `%APPDATA%\CurseForge\logs` (Suche nach `ImportModpackTask`). |
| Absturz beim Laden oder beim Betreten der Welt, `OutOfMemoryError` | Arbeitsspeicher auf 8192 MB stellen (Schritt 3.5) |
| „You are not white-listed on this server“ | Minecraft-Namen an den Admin schicken |
| „Mod rejections“ / „Incompatible mod set“ / falsche Version | Neueste Client-ZIP importieren |
| „Connection timed out“ | Adresse `mc.mtm-elcetric.uk` prüfen. Ist der Server an? Frag den Admin |
| Ruckeln / wenig FPS | Shader aus (**K**), in *Optionen → Video* die Sichtweite senken. Distant Horizons ausschalten (*Optionen → DH → Enable Rendering* aus) oder dort die LOD-Sichtweite senken |
| Lila-schwarze Blöcke bei Create Radar | Bekannter Fehler im Mod selbst (fehlende Modelle), harmlos |

[Modliste](modlist.md) · Pack-Quelle und Anleitung für Admins: [GitHub](https://github.com/M-0-K/createa-colony-server)
