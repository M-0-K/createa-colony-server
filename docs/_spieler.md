# Mitspielen: {{NAME}}

| | |
|---|---|
| **Server-Adresse** | `{{SERVER}}` |
| **Pack-Version** | {{VERSION}} |
| **Minecraft** | {{MC}} mit NeoForge {{LOADER}} |
| **Arbeitsspeicher fürs Spiel** | {{RAM_GB}} GB |

**[⬇ Modpack herunterladen (Client-ZIP, Version {{VERSION}})]({{DOWNLOAD}})** · [alle Versionen]({{RELEASES}})

## 1. Was du brauchst

- **Minecraft Java Edition** (gekauft, mit Microsoft-Konto)
- **CurseForge-App**: <https://www.curseforge.com/download/app>. Java und Minecraft-Launcher bringt sie selbst mit.
- PC mit **mindestens 16 GB RAM**; davon bekommt das Spiel {{RAM_GB}} GB. Etwa 3 GB freier Speicherplatz.
- Dein **Minecraft-Name auf der Whitelist**: Tritt unserem **[Discord](https://discord.gg/NSD2YJgmfk)** bei und poste ihn dort in *#whitelist*, sonst kommst du nicht auf den Server. Sobald der Admin dich eingetragen hat, bekommst du die Rolle *Spieler* und siehst alle Kanäle.

## 2. Modpack herunterladen

Lade oben die **Client-ZIP** herunter. **Nicht entpacken.** Die ZIP enthält keine Mods, sondern nur die Liste, die CurseForge dann selbst herunterlädt, plus Einstellungen und Tastenbelegung.

## 3. In CurseForge importieren

1. CurseForge öffnen und links **Minecraft** wählen.
2. Oben rechts **„+ Create Custom Profile“** (Benutzerdefiniertes Profil erstellen) anklicken.
3. Im Fenster unten auf **„Import“** klicken und die heruntergeladene ZIP auswählen.
4. Warten, bis alle Mods geladen sind (je nach Internet ein paar Minuten).
5. **Arbeitsspeicher einstellen:** Beim Profil auf **⋮ → Profile Options** gehen, „Use System Memory Settings“ ausschalten und **{{RAM_MB}} MB** einstellen.
   Mit weniger stürzt das Spiel beim Betreten der Welt ab (`OutOfMemoryError`).
6. **Play** drücken. Der erste Start dauert 2–5 Minuten.

> Lieber **Prism Launcher**? Dort geht es über *Instanz hinzufügen → Importieren → ZIP-Datei*. Prism meldet manchmal Mods, die man im Browser selbst herunterladen muss; folge dann dem angezeigten Link.

## 4. Auf den Server

**Mehrspieler → Server hinzufügen** → Adresse **`{{SERVER}}`** → Fertig → Beitreten.

Beim ersten Betreten lädt die Welt eine Weile, das ist bei so vielen Mods normal.

## 5. Tastenbelegung

Das Pack bringt eine aufgeräumte Tastenbelegung mit, damit sich keine Tasten doppelt belegen. Geändert gegenüber dem Standard:

{{KEYS_TABLE}}

Gleiche Tasten, die nur in verschiedenen Situationen wirken (z. B. TaCZ-Tasten nur mit Waffe in der Hand, TFMG-Tasten nur im Fahrzeug, JEI-Tasten nur im Rezeptfenster), sind absichtlich so.
Ändern kannst du alles unter *Optionen → Steuerung → Tastenbelegung*; dort zeigt Minecraft die Taste so an, wie sie auf deiner Tastatur heißt.

**Shader:** Iris ist dabei, mit BSL und Complementary Reimagined. **K** schaltet Shader an und aus, **Shift + K** öffnet die Auswahl. Bei Rucklern als Erstes die Shader ausschalten.

## 6. Updates

Wenn der Admin eine neue Version ankündigt:

1. Neue Client-ZIP herunterladen ([Download]({{DOWNLOAD}})) und wie oben **als neues Profil importieren**.
2. Arbeitsspeicher wieder auf {{RAM_MB}} MB stellen.
3. Altes Profil löschen. Deine Welt liegt auf dem Server, da geht nichts verloren.

Server und Client müssen **dieselbe Version** haben, sonst lehnt der Server die Verbindung ab („Mod rejections“, „Incompatible mod set“).

## 7. Wenn etwas nicht geht

| Problem | Lösung |
|---|---|
| Profil verschwindet direkt nach dem Import / „Initialisieren“ | Die Internetverbindung ist während des Imports kurz abgerissen; CurseForge bricht dann ab und löscht das Profil. Mit stabiler Verbindung (am besten LAN-Kabel, kein VPN-Wechsel) erneut importieren. Den Grund zeigt die Logdatei unter `%APPDATA%\CurseForge\logs` (Suche nach `ImportModpackTask`). |
| Absturz beim Laden oder beim Betreten der Welt, `OutOfMemoryError` | Arbeitsspeicher auf {{RAM_MB}} MB stellen (Schritt 3.5) |
| „You are not white-listed on this server“ | Minecraft-Namen an den Admin schicken |
| „Mod rejections“ / „Incompatible mod set“ / falsche Version | Neueste Client-ZIP importieren |
| „Connection timed out“ | Adresse `{{SERVER}}` prüfen. Ist der Server an? Frag den Admin |
| Ruckeln / wenig FPS | Shader aus (**K**), in *Optionen → Video* die Sichtweite senken, in den Distant-Horizons-Einstellungen die LOD-Sichtweite senken |
| Lila-schwarze Blöcke bei Create Radar | Bekannter Fehler im Mod selbst (fehlende Modelle), harmlos |

[Modliste]({{DOCS}}modlist.md) · Pack-Quelle und Anleitung für Admins: [GitHub]({{REPO_URL}})
