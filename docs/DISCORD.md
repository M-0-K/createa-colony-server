# Discord-Server: Vorlage zum schnellen Einrichten

Kleiner Discord für die Spieler von *Create'a Colony*. Einrichten dauert etwa 10 Minuten: Struktur anlegen, Texte unten hineinkopieren, fertig.

## 1. Server anlegen

1. In Discord links auf **+ (Server hinzufügen)** → **Eigenen erstellen** → **Für mich und meine Freunde**.
2. Name: **Create'a Colony**
3. Icon: [`assets/logo-512.png`](../assets/logo-512.png) hochladen (dasselbe Motiv wie in der Minecraft-Serverliste).
4. **Erstellen**. Die vorhandenen Standard-Kanäle (`#allgemein`, Sprachkanal `Allgemein`) löschen oder umbenennen.

## 2. Rollen

*Servereinstellungen → Rollen → Rolle erstellen*

| Rolle | Farbe | Einstellungen |
|---|---|---|
| 👑 Admin | Gold `#E8B04A` | Berechtigung **Administrator**; „Rollenmitglieder getrennt anzeigen“ an |
| ⚙️ Spieler | Türkis `#3BA9C9` | keine Sonderrechte; „Rollenmitglieder getrennt anzeigen“ an. Bekommt, wer auf der Whitelist steht |

Dir selbst die Rolle *Admin* geben (Rechtsklick auf deinen Namen → Rollen).

## 3. Kategorien und Kanäle

Kategorie anlegen: oben auf den Servernamen → **Kategorie erstellen**. Kanal anlegen: **+** neben der Kategorie.
Kanalnamen mit Emoji und Trennstrich einfach so hineinkopieren.

| Kategorie | Kanal | Typ | Nur lesen? | Wofür |
|---|---|---|---|---|
| 📌 INFO | `👋│willkommen` | Text | ja | Begrüßung (Text A) |
| | `📜│regeln` | Text | ja | Regelwerk (Text B) |
| | `📢│ankündigungen` | Text | ja | Updates, Neustarts, Wartung |
| | `🖥️│server-info` | Text | ja | Adresse, Download, Version (Text C) |
| 💬 COMMUNITY | `💬│chat` | Text | | Allgemeines |
| | `📸│screenshots` | Text | | Bauwerke, Kolonien, Luftschiffe |
| | `🤝│handel` | Text | | Tauschen, Aufträge |
| 🛠️ SUPPORT | `✅│whitelist` | Text | | Minecraft-Namen posten (Text D als erste Nachricht) |
| | `❓│hilfe` | Text | | Fragen zu Pack und Server |
| | `💥│bugs-und-crashes` | Text | | Abstürze mit Screenshot oder Log melden |
| 🔊 VOICE | `🎮 Zocken 1` | Sprache | | |
| | `🎮 Zocken 2` | Sprache | | |
| | `💤 AFK` | Sprache | | in *Servereinstellungen → Übersicht* als AFK-Kanal setzen |

**Nur lesen** einstellen: Zahnrad am Kanal → **Berechtigungen** → **@everyone** → *Nachrichten senden* auf ✗. Am schnellsten: das für einen Kanal machen, dann die übrigen Info-Kanäle mit **Kanal klonen** (Rechtsklick) anlegen; die Rechte werden mitkopiert.

Empfohlen unter *Servereinstellungen → Sicherheitseinrichtung*: Verifizierungsstufe **Niedrig** (bestätigte E-Mail).

## 4. Texte zum Hineinkopieren

Jeweils als erste Nachricht in den Kanal posten und danach anheften (Rechtsklick → *Nachricht anpinnen*).

### Text A: `👋│willkommen`

```markdown
# ⚙️ Willkommen bei Create'a Colony!
Modded Minecraft **1.21.1** mit über **120 Mods**: Create-Maschinen, MineColonies-Kolonien, Luftschiffe und eine Wildnis ohne Regeln.

**So geht's los:**
1️⃣ Lies die Regeln in #📜│regeln
2️⃣ Poste deinen Minecraft-Namen in #✅│whitelist
3️⃣ Modpack installieren und verbinden: alles in #🖥️│server-info

Viel Spaß beim Bauen! 🏗️
```

### Text B: `📜│regeln`

```markdown
# 📜 Regeln
Wenige Regeln, dafür ohne Ausnahme. **Jeder Verstoß = Bann.**

## 1️⃣ Das Dorf am Spawn: dazubauen ja, kaputt machen nein
Ein kleines Haus ergänzen ist erlaubt. Was schon steht, bleibt: nichts abbauen, umbauen, anzünden oder aus fremden Truhen nehmen. Dorfbewohner nicht töten, verschleppen oder umwandeln. Handeln ist erlaubt.

## 2️⃣ Häuser und Grundstücke anderer sind tabu, überall
Was erkennbar jemandem gehört, bleibt in Ruhe, auch in der Wildnis: Häuser, Zäune, Felder, Farmen, Maschinen, Kolonien, Claims. Nicht abbauen, plündern, anzünden oder verändern.
**Im Zweifel: Finger weg.**

## 3️⃣ Die 1000-Blöcke-Grenze
Spawn: **X -650 / Z -1389** → Schutzzone **X -1650 bis 350, Z -2389 bis -389**
🛡️ **Unter 1000 Blöcken** Abstand: Schutzzone. Fair spielen, kein PvP, keine Fallen, nichts kaputt machen, was dir nicht gehört.
☠️ **Ab 1000 Blöcken** (X oder Z): Wildnis. Tu und lass, was du willst: PvP, Fallen, Krieg, Chaos. **Einzige Ausnahme: Regel 2.**

## 4️⃣ Lass den Server leben
Kein absichtlicher Lag, keine Crash-Bugs ausnutzen. Gefundene Bugs bitte in #💥│bugs-und-crashes melden.

## ⚖️ Strafe
**Bann.** Ohne Verwarnung, für alle Regeln gleich. Unwissenheit schützt nicht. Der Admin entscheidet; Screenshots helfen bei Meldungen.
```

### Text C: `🖥️│server-info`

```markdown
# 🖥️ Server-Info
🌐 **Adresse:** `mc.mtm-elcetric.uk`
🧩 **Minecraft:** 1.21.1 mit NeoForge
💾 **Arbeitsspeicher fürs Spiel:** 8 GB (PC mit mind. 16 GB RAM)

⬇️ **Modpack (Client-ZIP):** https://github.com/M-0-K/createa-colony-server/releases/latest/download/createa-colony-client.zip
📖 **Anleitung (Installation, Tasten, Probleme):** https://m-0-k.github.io/createa-colony-server/

Die ZIP **nicht entpacken**, sondern in der CurseForge-App über *Create Custom Profile → Import* einlesen.
Neue Version? Steht in #📢│ankündigungen. Dann die neue ZIP importieren, sonst lässt dich der Server nicht rein.
```

### Text D: `✅│whitelist`

```markdown
# ✅ Whitelist
Schreib hier deinen **Minecraft-Namen** (Java Edition, genau so geschrieben wie im Spiel).
Sobald du eingetragen bist, bekommst du die Rolle **⚙️ Spieler** und kannst joinen.
Mit dem Posten bestätigst du, dass du die #📜│regeln gelesen hast.
```

Die Kanalnamen in den Texten (z. B. `#📜│regeln`) werden in Discord erst zu Links, wenn man sie beim Schreiben über `#` aus der Liste auswählt. Nach dem Einfügen also kurz `#` tippen und den Kanal antippen, oder den Text so lassen.

## 5. Als echte Discord-Vorlage speichern (optional)

Wenn alles steht: *Servereinstellungen → Servervorlage → Vorlage erstellen*. Discord erzeugt einen Link (`discord.new/…`), mit dem sich die komplette Struktur mit Rollen und Rechten in einen neuen Server kopieren lässt (ohne Nachrichten).

## 6. Text für Ankündigungen (Beispiel)

```markdown
# 📢 Update auf Version X.Y.Z
**Neu:** …
**Was du tun musst:** Neue Client-ZIP importieren (Link in #🖥️│server-info), Arbeitsspeicher wieder auf 8192 MB.
⏰ Server-Neustart: heute um __:__ Uhr, ca. 15 Minuten.
```
