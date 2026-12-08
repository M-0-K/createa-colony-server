# Discord-Server: Vorlage zum schnellen Einrichten

Kleiner Discord für die Spieler von *Create'a Colony*. Einrichten dauert etwa 10 Minuten: Struktur anlegen, Texte unten hineinkopieren, fertig.

> **Eingerichtet am 29.11.2026** genau nach dieser Vorlage. Einladung (läuft nie ab, vergibt keine Rolle): **<https://discord.gg/NSD2YJgmfk>**, steht auch in README und Spieleranleitung.
>
> **Eingangsbereich:** Wer neu dazukommt, sieht nur die Kategorie 📌 INFO (Willkommen, Regeln, Ankündigungen, Server-Info, Whitelist) und kann nur in `#whitelist` schreiben. Alles andere sieht man erst mit der Rolle **⚙️ Spieler**.
>
> **Ablauf für den Admin:** Name aus `#whitelist` auf dem Server whitelisten (`whitelist add <Name>`), dann der Person in Discord die Rolle *Spieler* geben (Rechtsklick auf den Namen → Rollen → ⚙️ Spieler).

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
| ⚙️ Spieler | Türkis `#3BA9C9` | nur **Kanäle ansehen** an, sonst nichts; „Rollenmitglieder getrennt anzeigen“ an. Bekommt, wer auf der Whitelist steht |

Dir selbst die Rolle *Admin* geben (Rechtsklick auf deinen Namen → Rollen).

**Eingangsbereich:** Bei **@everyone** (*Rollen → Standardberechtigungen*) **Kanäle ansehen** ausschalten, außerdem *@everyone, @here und „Alle Rollen“ erwähnen*, *Ausdrücke erstellen* und *Events erstellen*. Damit sieht ein neues Mitglied zunächst gar nichts; was es sehen darf, gibt die Kategorie 📌 INFO frei (siehe unten). Schreiben, Sprechen usw. bleiben bei @everyone an und greifen, sobald ein Kanal sichtbar ist.

## 3. Kategorien und Kanäle

Kategorie anlegen: oben auf den Servernamen → **Kategorie erstellen**. Kanal anlegen: **+** neben der Kategorie.
Kanalnamen mit Emoji und Trennstrich einfach so hineinkopieren.

| Kategorie | Kanal | Typ | Nur lesen? | Wofür |
|---|---|---|---|---|
| 📌 INFO | `👋│willkommen` | Text | ja | Begrüßung (Text A) |
| | `📜│regeln` | Text | ja | Regelwerk (Text B) |
| | `📢│ankündigungen` | Text | ja | Updates, Neustarts, Wartung |
| | `🖥️│server-info` | Text | ja | Adresse, Download, Version (Text C) |
| | `✅│whitelist` | Text | | Minecraft-Namen posten (Text D als erste Nachricht) |
| 💬 COMMUNITY | `💬│chat` | Text | | Allgemeines |
| | `📸│screenshots` | Text | | Bauwerke, Kolonien, Luftschiffe |
| | `🤝│handel` | Text | | Tauschen, Aufträge |
| 🛠️ SUPPORT | `❓│hilfe` | Text | | Fragen zu Pack und Server |
| | `💥│bugs-und-crashes` | Text | | Abstürze mit Screenshot oder Log melden |
| 🔊 VOICE | `🎮 Zocken 1` | Sprache | | |
| | `🎮 Zocken 2` | Sprache | | |
| | `💤 AFK` | Sprache | | in *Servereinstellungen → Beteiligung* als Inaktivitätskanal setzen |

**Rechte der Kategorie 📌 INFO** (Zahnrad an der Kategorie → **Berechtigungen** → *Erweiterte Berechtigungen* → **@everyone**): *Kanäle ansehen* ✓, *Nachrichten senden*, *Nachrichten in Threads senden*, *Öffentliche/Private Threads erstellen* ✗. Kanäle, die danach in der Kategorie angelegt werden, übernehmen das.
**`#whitelist`** zusätzlich: am Kanal **@everyone** → *Nachrichten senden* ✓ (der Kanal ist dann „nicht synchronisiert“, das ist gewollt).
Die übrigen Kategorien brauchen keine eigenen Rechte: @everyone sieht sie nicht, ⚙️ Spieler sieht sie.

Prüfen: *Rollen → ⚙️ Spieler → Server mit Rolle betrachten*, oben bei *Rollen auswählen* Spieler abwählen. Dann siehst du den Server wie ein neues Mitglied.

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

🔒 Bis ein Admin dir die Rolle **⚙️ Spieler** gibt, siehst du nur diesen Eingangsbereich. Danach sind Chat, Hilfe und Sprachkanäle für dich frei.

Viel Spaß beim Bauen! 🏗️
```

### Text B: `📜│regeln`

```markdown
# 📜 Regeln
Wenige Regeln, dafür ohne Ausnahme. **Verstoß gegen 1️⃣–4️⃣ = Bann.**

## 1️⃣ Das Dorf am Spawn: dazubauen ja, kaputt machen nein
Ein kleines Haus ergänzen ist erlaubt. Was schon steht, bleibt: nichts abbauen, umbauen, anzünden oder aus fremden Truhen nehmen. Dorfbewohner nicht töten, verschleppen oder umwandeln. Handeln ist erlaubt.

## 2️⃣ Häuser und Grundstücke anderer sind tabu, überall
Was erkennbar jemandem gehört, bleibt in Ruhe, auch in der Wildnis: Häuser, Zäune, Felder, Farmen, Maschinen, Kolonien, Claims. Nicht abbauen, plündern, anzünden oder verändern.
**Im Zweifel: Finger weg.**

## 3️⃣ Die 1000-Blöcke-Grenze
Spawn: **X -650 / Z -1389** → Schutzzone **X -1650 bis 350, Z -2389 bis -389**
🛡️ **Unter 1000 Blöcken** Abstand: Schutzzone. Fair spielen, kein PvP, keine Fallen, nichts kaputt machen, was dir nicht gehört.
☠️ **Ab 1000 Blöcken** (X oder Z): Wildnis. Tu und lass, was du willst: PvP, Fallen, Krieg, Chaos. **Einzige Ausnahme: Regel 2.**
💀 Wer von einem Spieler getötet wird, lässt seinen **Kopf** fallen (Trophäe). Die Sachen bleiben im Grab.

## 4️⃣ Lass den Server leben
Kein absichtlicher Lag, keine Crash-Bugs ausnutzen. Gefundene Bugs bitte in #💥│bugs-und-crashes melden.

## 5️⃣ Sozialstunden im Spawn-Dorf
⏱ **Pro 15 h Spielzeit 1 h Sozialdienst im Dorf**: Wege, Laternen, Felder, öffentliche Truhen, Mobs abwehren, Create-Anlagen fürs Dorf.
Im Dorf `/trigger dienst` = einstempeln (Bossbar zeigt den Fortschritt). Dorf verlassen = ausgestempelt, AFK = Uhr pausiert. Konto: `/trigger statistik`.
★ **Ab 1 h im Plus:** Ehrenbürger in Gold in der Tab-Liste
⚠️ **Ab 2 h im Minus:** rot in der Tab-Liste · **ab 5 h im Minus:** Admin entscheidet, bis hin zum Bann
✦ **Überstunden gegen XP:** 3 min Guthaben = 1 Level, `/trigger xp` (1 Level) oder `/trigger xp set 10`

## 6️⃣ TMM-Aufgaben gehen vor
🏎️ Wer im TMM-Team ist und seinen MC-Namen mit GitLab verknüpft hat: **Überfälliges Issue = Bann**, bis es erledigt ist. Der Server prüft alle 15 min und hebt den Bann danach von selbst auf. Deine offenen Issues zeigt er dir beim Einloggen und dann stündlich im Chat.

## ⚖️ Strafe
**Bann.** Ohne Verwarnung, für 1️⃣–4️⃣ gleich, für 5️⃣ nach Stufen, für 6️⃣ bis das Issue erledigt ist. Unwissenheit schützt nicht. Der Admin entscheidet; Screenshots helfen bei Meldungen.

❓ Alle Befehle im Spiel: `/trigger hilfe` · Ausführlich: https://m-0-k.github.io/createa-colony-server/REGELN.html
```

### Text C: `🖥️│server-info`

```markdown
# 🖥️ Server-Info
🌐 **Adresse:** `mc.mtm-elcetric.uk`
🧩 **Minecraft:** 1.21.1 mit NeoForge
💾 **Arbeitsspeicher fürs Spiel:** 8 GB (PC mit mind. 16 GB RAM)

⬇️ **Modpack (Client-ZIP):** https://github.com/M-0-K/createa-colony-server/releases/latest/download/createa-colony-client.zip
📖 **Anleitung (Installation, Tasten, Probleme):** https://m-0-k.github.io/createa-colony-server/
❓ **Im Spiel:** `/trigger hilfe` zeigt alle Befehle (Statistik, Sozialdienst, XP-Tausch, Claims)

Die ZIP **nicht entpacken**, sondern in der CurseForge-App über *Create Custom Profile → Import* einlesen.
Neue Version? Steht in #📢│ankündigungen. Dann die neue ZIP importieren, sonst lässt dich der Server nicht rein.
```

### Text D: `✅│whitelist`

```markdown
# ✅ Whitelist
Schreib hier deinen **Minecraft-Namen** (Java Edition, genau so geschrieben wie im Spiel).
Sobald ein Admin dich eingetragen hat, bekommst du die Rolle **⚙️ Spieler**: Dann kannst du joinen und siehst alle Kanäle.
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
