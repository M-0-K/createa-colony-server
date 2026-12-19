# Create'a Colony (modified): Minecraft-Server

Modpack (Minecraft 1.21.1, NeoForge) auf Basis von *Create'a Colony* (SbeevYT) mit Create, MineColonies, Create Aeronautics und rund 120 Mods, plus alles für den eigenen Server:

- **Spieler**: Client-ZIP herunterladen, in der CurseForge-App importieren, verbinden. Anleitung unten und als Webseite unter [GitHub Pages](https://m-0-k.github.io/createa-colony-server/).
- **Discord**: <https://discord.gg/NSD2YJgmfk>. Neue landen im Eingangsbereich (Regeln, Server-Info, Whitelist); Chat, Hilfe und Sprachkanäle schaltet der Admin mit der Rolle *Spieler* frei.
- **Admin**: Docker-Container auf einem Linux-Server, Erreichbarkeit über Cloudflare-DNS. Siehe **[docs/ADMIN.md](docs/ADMIN.md)**.
- **Pack-Pflege**: Die Modliste liegt als Text in [`pack/`](pack). Daraus entstehen bei jedem Release ein Client- und ein Server-Paket mit identischen Mod-Versionen.

<!-- SPIELER:START -->
<!-- Erzeugt aus docs/_spieler.md - dort aendern, dann: python3 scripts/build_pack.py --docs -->

## Mitspielen

| | |
|---|---|
| **Server-Adresse** | `mc.mtm-elcetric.uk` |
| **Pack-Version** | 1.4.1 |
| **Minecraft** | 1.21.1 mit NeoForge 21.1.268 |
| **Arbeitsspeicher fürs Spiel** | 8 GB |

**[⬇ Modpack herunterladen (Client-ZIP, Version 1.4.1)](https://github.com/M-0-K/createa-colony-server/releases/latest/download/createa-colony-client.zip)** · [alle Versionen](https://github.com/M-0-K/createa-colony-server/releases)

### 1. Was du brauchst

- **Minecraft Java Edition** (gekauft, mit Microsoft-Konto)
- **CurseForge-App**: <https://www.curseforge.com/download/app>. Java und Minecraft-Launcher bringt sie selbst mit.
- PC mit **mindestens 16 GB RAM**; davon bekommt das Spiel 8 GB. Etwa 3 GB freier Speicherplatz.
- Dein **Minecraft-Name auf der Whitelist**: Tritt unserem **[Discord](https://discord.gg/NSD2YJgmfk)** bei und poste ihn dort in *#whitelist*, sonst kommst du nicht auf den Server. Sobald der Admin dich eingetragen hat, bekommst du die Rolle *Spieler* und siehst alle Kanäle.

### 2. Modpack herunterladen

Lade oben die **Client-ZIP** herunter. **Nicht entpacken.** Die ZIP enthält keine Mods, sondern nur die Liste, die CurseForge dann selbst herunterlädt, plus Einstellungen und Tastenbelegung.

### 3. In CurseForge importieren

1. CurseForge öffnen und links **Minecraft** wählen.
2. Oben rechts **„+ Create Custom Profile“** (Benutzerdefiniertes Profil erstellen) anklicken.
3. Im Fenster unten auf **„Import“** klicken und die heruntergeladene ZIP auswählen.
4. Warten, bis alle Mods geladen sind (je nach Internet ein paar Minuten).
5. **Arbeitsspeicher einstellen:** Beim Profil auf **⋮ → Profile Options** gehen, „Use System Memory Settings“ ausschalten und **8192 MB** einstellen.
   Mit weniger stürzt das Spiel beim Betreten der Welt ab (`OutOfMemoryError`).
6. **Play** drücken. Der erste Start dauert 2–5 Minuten.

> Lieber **Prism Launcher**? Dort geht es über *Instanz hinzufügen → Importieren → ZIP-Datei*. Prism meldet manchmal Mods, die man im Browser selbst herunterladen muss; folge dann dem angezeigten Link.

### 4. Auf den Server

**Mehrspieler** → der Server **Create'a Colony (modified)** ist schon eingetragen → Beitreten. Fehlt er (z. B. in Prism): **Server hinzufügen** → Adresse **`mc.mtm-elcetric.uk`** → Fertig.

Beim ersten Betreten lädt die Welt eine Weile, das ist bei so vielen Mods normal.

### 5. Tastenbelegung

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
| Sprachchat: Sprechen (gedrückt halten) | `nicht belegt` | **`Feststelltaste`** |
| Sprachchat: Menü | `V` | **`Alt + V`** |
| Sprachchat: Gruppen | `G` | **`Alt + G`** |
| Sprachchat: Mikro stumm | `M` | **`Alt + M`** |
| Sprachchat: aus/an | `N` | **`Alt + N`** |
| Sprachchat: Symbole ausblenden | `H` | **`Alt + H`** |
| Sorted: Inventar sortieren | `R` | **`Strg + R`** |
| Sorted: Items in Kisten suchen | `^` | **`Strg + ^`** |

Gleiche Tasten, die nur in verschiedenen Situationen wirken (z. B. TaCZ-Tasten nur mit Waffe in der Hand, TFMG-Tasten nur im Fahrzeug, JEI-Tasten nur im Rezeptfenster), sind absichtlich so.
Ändern kannst du alles unter *Optionen → Steuerung → Tastenbelegung*; dort zeigt Minecraft die Taste so an, wie sie auf deiner Tastatur heißt.

**Shader:** Iris ist dabei, mit BSL und Complementary Reimagined. **K** schaltet Shader an und aus, **Shift + K** öffnet die Auswahl. Bei Rucklern als Erstes die Shader ausschalten.

**Distant Horizons (Weitsicht):** Ist im Pack, aber **ab Werk ausgeschaltet**, weil es auf schwächeren PCs ruckelt. Einschalten: *Optionen* → Knopf **„DH“** neben dem FOV-Regler → **„Enable Rendering“** an. Die Einstellung bleibt gespeichert. Die Zahl der Rechen-Threads wählt DH jetzt passend zu deinem PC selbst. Die Weitsicht-Daten kommen vom Server: Was dort schon generiert ist, siehst du sofort, auch wenn du an einem anderen PC spielst.

**Karte (Xaero's Minimap und World Map):** Was du oder andere Spieler erkundet haben, speichert der Server und schickt es beim Joinen auf deine Karte, auch auf einen zweiten PC. Nur die **Wegpunkte** bleiben lokal auf deinem PC. Höhlen werden nicht geteilt: Unter Tage zeigt die Karte nur, wo du selbst warst.

**Schlafen:** Es reicht, wenn **ein** Spieler schläft, dann ist die Nacht für alle vorbei.

**Kisten sortieren (Sorted, ab 1.4.0):** In jeder Kiste, jedem Fass und jeder Shulkerkiste ist rechts oben ein Sortierknopf. Sortiert wird nach Art: Redstone-Teile zusammen, jede Holzsorte für sich. **Shift + Klick** sortiert in Spalten (eine Sorte pro Spalte), **Strg + Klick** in Zeilen, **Alt + Klick** dicht gepackt. Jede Kiste merkt sich die Anordnung. **Strg + R** sortiert dein Inventar, die Hotbar bleibt dabei, wie sie ist.
- **Quick Stack:** Knopf im Inventar, räumt alles in die Kisten in der Nähe, in denen schon solche Items liegen. **Alt + Klick** auf ein Item behält es bei dir. Was in eine Kiste gehört, kannst du ihr auch sagen: über der geöffneten Kiste auf das Etikett klicken und z. B. *Holz* wählen.
- **Suchen:** **Strg + ^** (oder das Feld unter dem Inventar), Namen tippen, Item anklicken: Alle Kisten mit dem Item leuchten auf, auch durch Wände. Die Mod kennt nur Kisten, die du schon einmal geöffnet hast.
- **Anzeige auf den Kisten:** Ab Werk zeigen nur Shulkerkisten ihren Inhalt. Für Kisten und Fässer: `/sorted config` → Reiter *Labels* → *Chests and Barrels* einschalten. Einen Namen gibst du einer Kiste im Amboss, bevor du sie hinstellst.
- Rucksäcke und Items, die beim Anklicken ein Fenster öffnen, bleiben beim Sortieren an ihrem Platz. Nach dem Tod sortiert Sorted nichts zurück, das macht schon das Grab. Alle Befehle: `/sorted help`.

**Das End (ab 1.4.0):** Das End erzeugt jetzt *Nullscape*, mit schwebenden Inseln, Bögen und Höhlen. Dazu kommen rund 25 Bauwerke von *Moog's End Structures* mit Beute. Die Hauptinsel mit dem Drachen bleibt, wie sie ist. Wer mit der Elytra weit hinausfliegt, erzeugt viel neues Gelände: lieber gemeinsam in eine Richtung als alle durcheinander, das schont den Server.

**Gepanzerte Elytra (ab 1.4.1):** Wirf eine Elytra und einen Brustpanzer (Leder bis Netherit) zusammen auf einen **Amboss**. Daraus wird eine *Gepanzerte Elytra*: Du kannst damit fliegen und hast die Rüstung und die Verzauberungen des Panzers. Wirfst du sie auf einen **Schleifstein**, bekommst du Elytra und Brustpanzer wieder einzeln zurück, so wie sie vorher waren.

**Going Nuclear (ab 1.4.0):** Uran gibt es jetzt als **Lagerstätten** tief unter der Erde (etwa jeder 40. Chunk, Y −48 bis 24, in der Nähe von Minen häufiger), und **radioaktive Höhlen** entstehen. Beides nur in Gelände, das ab 1.4.0 neu erkundet wird. Strahlung macht krank: Mit dem **Dosimeter** (Item) siehst du deine Dosis, die Anzeige oben links gibt es nicht mehr.

### 6. Chunks geladen halten (Claims)

Mit **Open Parties and Claims** beanspruchst du Chunks für dich (andere Spieler können dort nichts abbauen, setzen oder aus Kisten nehmen) und kannst sie **geladen halten**, damit Farmen, Create-Maschinen und deine Kolonie weiterlaufen, wenn niemand in der Nähe ist.

- **Menü:** Taste **,** (Komma) öffnet Open Parties and Claims. Dort legst du auch eine **Party** an und lädst Mitspieler ein; Party-Mitglieder dürfen in euren Chunks bauen.
- **Weltkarte** (Xaero's World Map): Rechtsklick auf einen Chunk, dann im Menü *Claim* bzw. *Forceload* wählen.
- **Für alle frei**, auch in fremden Claims: Türen, Falltüren, Zauntore, Knöpfe, Hebel, Betten, Werkbänke, Netherportale und Gräber.
- **Bauen erlauben:** Sollen andere in deinen Claims bauen und abbauen dürfen (z. B. ein Gemeinschaftsgebiet), stell im Menü unter *My Player Config* die Optionen *Allow Blocks By Players* und *Allow Item Use* auf *Every*. Dann sind dort aber auch deine Kisten offen. Mitspieler, mit denen du baust, lädst du besser in deine Party ein.
- **Befehle** für den Chunk, in dem du stehst: `/oclaims claim`, danach `/oclaims forceload`. Rückgängig mit `/oclaims unforceload` bzw. `/oclaims unclaim`.
- Jeder Spieler darf **10 Chunks** geladen halten (beanspruchen bis zu 500). Sie bleiben auch geladen, **wenn du offline bist**.
- Bitte nur laden, was wirklich laufen muss: Jeder geladene Chunk kostet den Server Leistung.

### 7. Sprachchat im Spiel (ohne Discord)

Wer nicht auf Discord will, kann direkt im Spiel reden: Das Pack hat **Simple Voice Chat**. Spieler in deiner Nähe hören dich, und je weiter weg sie sind, desto leiser wirst du.

- **Beim ersten Start** fragt der Sprachchat nach Mikrofon und Lautsprecher. Lieber erst später? Mit **Alt + V** kommst du jederzeit ins Menü.
- **Sprechen:** **Feststelltaste (Caps Lock) gedrückt halten** (Push-to-Talk). Im Menü (**Alt + V**) kannst du stattdessen auf Sprachaktivierung umstellen, dann überträgt das Mikro, sobald du sprichst.
- **Gruppen** (**Alt + G**): eigener Kanal, in dem euch die Gruppe unabhängig von der Entfernung hört, z. B. fürs gemeinsame Bauen an verschiedenen Orten. Gruppen können ein Passwort haben.
- **Mikro stumm:** **Alt + M**. **Sprachchat ganz aus/an:** **Alt + N**. **Symbole ausblenden:** **Alt + H**.
- Lautstärke einzelner Spieler stellst du im Menü (**Alt + V**) ein.
- Über der Hotbar zeigt ein Symbol den Zustand an. **Durchgestrichenes Symbol / „nicht verbunden“:** Der Sprachchat erreicht den Server nicht. Spielen geht trotzdem; sag dem Admin Bescheid.

Discord bleibt natürlich trotzdem möglich. Wer dort ist, schaltet den Sprachchat im Spiel einfach mit **Alt + N** aus.

### 8. Spielzeit und Tode

In der **Tab-Liste** (Taste Tab gedrückt halten) steht hinter jedem Namen die Spielzeit, rechts in der **Seitenleiste** stehen die Tode. Mit `/trigger statistik` siehst du im Chat deine eigenen Werte: Spielzeit, Tode, besiegte Mobs, gelaufene Kilometer und dein Sozialkonto. Gezählt wird seit Pack 1.1.0.

**Alle Befehle auf einen Blick:** `/trigger hilfe` zeigt die Befehle und wichtigen Tasten im Chat. Die Befehle darin kannst du anklicken.

### Sozialstunden (ab 1.3.0)

Pro 15 Stunden Spielzeit ist 1 Stunde Sozialdienst im Spawn-Dorf fällig (Regel 5).

1. Geh ins Spawn-Dorf und gib `/trigger dienst` ein. Oben erscheint eine grüne Bossbar mit den Minuten der laufenden Stunde.
2. Arbeite fürs Dorf: Wege, Laternen, Felder, öffentliche Truhen, Mobs abwehren …
3. Fertig? Noch einmal `/trigger dienst` eingeben. Wer das Dorf verlässt oder ausloggt, wird automatisch ausgestempelt.

Wenn du dich 2 Minuten nicht umschaust, wird die Bossbar gelb und die Uhr pausiert. Nach jeder vollen Stunde gibt es eine Meldung für alle. In der Tab-Liste steht ★ in Gold, wer mehr als 1 Stunde im Plus ist, und ⚠ in Rot, wer 2 Stunden oder mehr im Rückstand ist.

**Überstunden gegen XP:** Bist du im Plus, tauschst du das Guthaben in Erfahrungslevel, **3 Minuten = 1 Level**. `/trigger xp` gibt 1 Level, `/trigger xp set 10` gibt 10 Level. Wie viele gehen, zeigt `/trigger statistik`.

### TMM-Team (ab 1.3.0)

Ist dein Minecraft-Name mit deinem HSMW-GitLab verknüpft, bist du gebannt, solange dir ein überfälliges Issue zugewiesen ist (Regel 6). Issue erledigen oder neuen Termin eintragen lassen, nach spätestens 15 Minuten kommst du wieder rein. Damit es nicht so weit kommt, zeigt dir der Server deine offenen Issues: eine Minute nach dem Einloggen und dann jede Stunde im Chat, überfällige rot. Ein Klick auf die Nummer öffnet das Issue in GitLab.

### Blei (ab 1.3.0)

Blei aus *Create: Going Nuclear* und aus *The Factory Must Grow* ist jetzt dasselbe. Alle Rezepte nehmen beide, Öfen und Mühlen geben TFMG-Blei aus. Altes Going-Nuclear-Blei wandelst du in der **Steinsäge** 1:1 um.

### Grab

Wenn du stirbst, landen deine Sachen in einem **Grabstein** an der Stelle, an der du gestorben bist, statt verstreut auf dem Boden zu liegen. Abbauen, und alles kommt an seinen alten Platz im Inventar zurück, auch im Claim eines anderen Spielers. Sachen aus Curios-Slots (z. B. ein Rucksack auf dem Rücken) landen im normalen Inventar, die legst du danach wieder an. Dazu bekommst du einen **Totenschein** mit den Koordinaten. Achtung: Auch andere Spieler können dein Grab abbauen.

**Kopf als Trophäe:** Wirst du von einem Spieler getötet, fällt zusätzlich dein **Kopf** an der Todesstelle. Den kann der Sieger aufheben und aufstellen. Deine Sachen bleiben im Grab.

### 9. Updates

Wenn der Admin eine neue Version ankündigt:

1. Neue Client-ZIP herunterladen ([Download](https://github.com/M-0-K/createa-colony-server/releases/latest/download/createa-colony-client.zip)) und wie oben **als neues Profil importieren**. Warten, bis alle Mods geladen sind, aber **noch nicht starten**.
2. **Deine Daten mitnehmen:** Beim neuen Profil *⋮ → Open Folder* und dort **`Profil-Update.cmd`** doppelklicken. Das Skript sucht dein zuletzt gespieltes Profil mit diesem Pack und kopiert ins neue:
   - Einzelspieler-Welten, Wegpunkte und Karten (Xaero), Weitsicht-Daten, MineColonies-Baupläne, Create-Schematics, Screenshots, Serverliste
   - **deine Einstellungen:** alles, was du gegenüber dem Pack verändert hast, z. B. Minimap und Weltkarte, Shader-Auswahl und -Optionen, Grafik (Sodium), Distant Horizons, Ton, Tasten, Sprachchat-Mikrofon, eigene Ressourcen- und Shaderpacks
   - selbst hinzugefügte Mods (fragt vorher)

   Was du nicht geändert hast, bekommt den neuen Stand des Packs. Hat das Pack eine Einstellung geändert, die du **auch** geändert hast, fragt das Skript nach (beide Fassungen liegen danach in `Profil-Update-Konflikte`). Am Ende siehst du, was noch von Hand zu tun ist. Das alte Profil verändert das Skript nicht. Das Skript gibt es ab Pack 1.2.1. Von Hand: im alten Profil die Ordner `saves`, `xaero`, `blueprints`, `schematics` und `screenshots` ins neue kopieren.
3. Arbeitsspeicher wieder auf 8192 MB stellen.
4. Neues Profil starten und prüfen, ob alles da ist. Dann das **alte Profil löschen**. Deine Welt auf dem Server ist davon nicht betroffen.

Server und Client müssen **dieselben Mods** haben, sonst lehnt der Server die Verbindung ab („Mod rejections“, „Incompatible mod set“). Meist heißt das: dieselbe Version. Wenn eine ältere weiter passt, steht das in der Release-Notiz.

### 10. Wenn etwas nicht geht

| Problem | Lösung |
|---|---|
| Profil verschwindet direkt nach dem Import / „Initialisieren“ | Die Internetverbindung ist während des Imports kurz abgerissen; CurseForge bricht dann ab und löscht das Profil. Mit stabiler Verbindung (am besten LAN-Kabel, kein VPN-Wechsel) erneut importieren. Den Grund zeigt die Logdatei unter `%APPDATA%\CurseForge\logs` (Suche nach `ImportModpackTask`). |
| Absturz beim Laden oder beim Betreten der Welt, `OutOfMemoryError` | Arbeitsspeicher auf 8192 MB stellen (Schritt 3.5) |
| „You are not white-listed on this server“ | Minecraft-Namen an den Admin schicken |
| „Mod rejections“ / „Incompatible mod set“ / falsche Version | Neueste Client-ZIP importieren |
| „Connection timed out“ | Adresse `mc.mtm-elcetric.uk` prüfen. Ist der Server an? Frag den Admin |
| Ruckeln / wenig FPS | Shader aus (**K**), in *Optionen → Video* die Sichtweite senken. Distant Horizons ausschalten (*Optionen → DH → Enable Rendering* aus) oder dort die LOD-Sichtweite senken |
| Sprachchat: niemand hört dich | Mit **Alt + V** ins Menü: richtiges Mikrofon gewählt? Beim Sprechen die **Feststelltaste** gedrückt halten (oder Sprachaktivierung einschalten). Mikro nicht stumm (**Alt + M**)? Windows: *Einstellungen → Datenschutz → Mikrofon*, Zugriff für Desktop-Apps erlauben |
| Sprachchat: durchgestrichenes Symbol / „nicht verbunden“ | Der Sprachchat-Port des Servers ist nicht erreichbar. Spielen geht trotzdem, sag dem Admin Bescheid |
| Lila-schwarze Blöcke bei Create Radar | Bekannter Fehler im Mod selbst (fehlende Modelle), harmlos |

[Modliste](docs/modlist.md) · Pack-Quelle und Anleitung für Admins: [GitHub](https://github.com/M-0-K/createa-colony-server)
<!-- SPIELER:END -->

## Aufbau des Repos

| Pfad | Inhalt |
|---|---|
| `pack/pack.json` | Name, Version, Minecraft/NeoForge-Version, Server-Adresse |
| `pack/mods.json` | Modliste (CurseForge-Projekt- und Datei-IDs, Seite client/server/both, Abhängigkeiten); erzeugt von `export-pack.ps1` |
| `pack/remove.json`, `pack/add.json` | Mods, die beim Export entfernt bzw. ergänzt werden |
| `pack/sides.json` | Mods, die nur auf den Client (oder nur auf den Server) gehören |
| `pack/keybinds.json` | Änderungen an der Tastenbelegung |
| `pack/overrides/` | Configs: `common/` für beide, `client/` nur für den Client (inkl. `options.txt` mit Tasten) |
| `scripts/export-pack.ps1` | CurseForge-Instanz (Windows) → `pack/` |
| `scripts/build_pack.py` | Kompatibilitätsprüfung + Bau von `dist/*-client-*.zip` und `dist/*-server-*.zip` |
| `scripts/deploy.sh` | Server: Welt sichern, Release holen, Server-Paket bauen, Container (neu) starten |
| `scripts/carryon-clear.sh` | Server: getragenen Carry-On-Block aus einer Spielerdatei entfernen (nach einem Carry-On-Absturz). Ruft `carryon-clear.py` in einem Container auf, ohne `sudo` |
| `docker-compose.yml` | Minecraft (`itzg/minecraft-server`), Backups (`itzg/mc-backup`), Weiterleitung zum VPS (`frpc`, Profil `relay`), DDNS (Profil `ddns`, nur mit öffentlicher IP) |
| `relay/` | frp-Weiterleitung: `frpc.toml` (Heim-Server), `vps/` (frps auf dem VPS mit öffentlicher IP) |
| `docs/` | Spieler-Seite (GitHub Pages), Modliste, Admin-Anleitung |

## Pack ändern und neue Version veröffentlichen

1. In der CurseForge-App die Vorlagen-Instanz ändern (Mods hinzufügen/entfernen/aktualisieren, Configs anpassen) und **einmal starten**, um zu prüfen, dass sie lädt.
2. Exportieren und prüfen (Windows, im Repo-Ordner):
   ```powershell
   ./scripts/export-pack.ps1 -Keybinds
   python scripts/build_pack.py --docs
   ```
   `build_pack.py` bricht ab, wenn eine Pflicht-Abhängigkeit fehlt, eine Version nicht passt, eine harte Inkompatibilität besteht oder ein Server-Mod einen reinen Client-Mod braucht.
   Neue Client-only-Mods in `pack/sides.json` eintragen.
3. Version in `pack/pack.json` erhöhen, dann `python scripts/make_icon.py` (Profilbild mit der neuen Versionsnummer, braucht Pillow: `pip install pillow`) und `python scripts/build_pack.py --docs` (aktualisiert Seite und README). Ohne neues Profilbild bricht `build_pack.py` ab.
4. Committen, Tag setzen und pushen:
   ```powershell
   git commit -am "Pack 1.0.1: ..."
   git tag v1.0.1
   git push origin main --tags
   ```
   Die GitHub Action baut Client- und Server-ZIP und hängt sie ans Release. Die Webseite verlinkt automatisch das neueste Release.
5. Admin: `scripts/deploy.sh` auf dem Server ausführen ([ADMIN.md](docs/ADMIN.md#8-updates-die-welt-bleibt-erhalten)).

**Achtung beim nächsten Export:** v1.4.0 wurde ohne Export gebaut (Einträge in `add.json` und `mods.json` von Hand). Bevor `export-pack.ps1` wieder läuft, braucht die Vorlagen-Instanz: *Create: Going Nuclear* 0.612 und *Isotope Lib* 0.2.0 (sonst fällt das Pack auf 0.512 zurück), `config/sorted.pack.json` und die neue `config/goingnuclear-common.toml` aus `pack/overrides/` (der Export löscht und füllt `overrides/*/config` aus der Instanz). Sorted, Nullscape und Moog's End Structures kommen über `add.json` und müssen nicht in die Instanz.

## Bekannte Punkte (Stand 1.0.2)

- Statisch geprüft: Bei 324 von 326 Pflicht-Abhängigkeiten passen die Versionen, keine Inkompatibilität. Vier Mods geben fälschlich Minecraft `[1.21,1.21.1)` an, laden aber.
- Server-Probelauf (Docker, 2026-11-28): Alle 106 Server-Mods laden aus der CurseForge-API, keiner muss von Hand heruntergeladen werden. Welt erzeugt, `Done`, Healthcheck ok. Ein Update auf eine neue Pack-Version (Mod entfernt) und der Rollback (Mod wieder da) werden beim Neustart übernommen.
- Client-Paket getestet (2026-11-28): Release-ZIP in CurseForge importiert, mit 8 GB gestartet und dem lokalen Testserver beigetreten, Spielen funktioniert. Mit 4 GB stürzt das Spiel beim Betreten der Welt ab.
- Weitere Fehler in den Mods selbst: *Create: Tracks* nutzt ungültige Namen in Tags und Loot-Tabellen, einige Tracks-Blöcke lassen sich deshalb evtl. nicht mit dem passenden Werkzeug abbauen bzw. droppen nichts. *Aeronautics: No Horizon* meldet einen doppelten Eintrag im Kreativmenü (abgefangen). *Sable* kennt zwei Copycat-Blöcke nicht. *Steam 'n' Rails* meldet Loot-Tabellen für Holzarten anderer, nicht installierter Mods.
- Kleinere Fehler in den Mods selbst, nicht durch die Kombination: Create Radar hat leere Modell-Dateien (einige Blöcke ohne Modell), ein paar Rezepte von *CBC: Advanced Technologies*, *Midgard*, *Create Deco* und *Create: Steel Armor Blocks* laden nicht, *CBC: Going Ballistic* kennt einige Munitionsarten von *CBC: Advanced Technologies* nicht.
- *Carry On* 2.2.4.4 (Shift + Rechtsklick mit leerer Hand): Einen Spawner aufzuheben hat den Server abstürzen lassen (2026-11-29, Fehler in Carry On beim Lesen der Blockdaten). Ab 1.0.2 sind Spawner und Trial-Spawner für Carry On gesperrt. Crasht ein anderer Block genauso, kommt er in `forbiddenTiles` in `config/carryon-common.toml`. Aufräumen nach so einem Absturz: [ADMIN.md, Abschnitt 7.1](docs/ADMIN.md#71-server-ist-abgestürzt-z-b-durch-carry-on).
- *Fresh Animations* (Resourcepack) wirkt nur mit den Mods *Entity Model Features* und *Entity Texture Features*, die nicht im Pack sind.
- Alpha- bzw. inoffizielle Mods: Steam 'n' Rails 0.3.0-alpha.2, TaCZ und Citadel (inoffizielle Ports), Create: Going Nuclear. Backups laufen deshalb automatisch alle 6 Stunden.

## Lizenz der Inhalte

Das Repo enthält **keine Mod-Dateien**, nur CurseForge-IDs und Configs. Die Mods lädt CurseForge bzw. der Server direkt bei den Autoren herunter.
