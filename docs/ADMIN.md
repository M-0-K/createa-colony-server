---
layout: default
title: Admin-Anleitung
---

# Admin-Anleitung: Server einrichten und betreiben

Diese Anleitung ist für die Person, die den Minecraft-Server als Docker-Container auf dem Ziel-Server (Ubuntu) einrichtet und betreibt. Der Container läuft unabhängig von anderen Containern auf der Maschine: eigenes Compose-Projekt `createa-colony`, eigenes Netz, nach außen nur Port 25565/TCP (Minecraft) und ab v1.1.0 Port 24454/UDP (Sprachchat, Simple Voice Chat).

**Kurzfassung:** Docker installieren → Repo nach `/opt/createa-colony` klonen → `.env` ausfüllen → Weiterleitung auf dem VPS einrichten (Abschnitt 4) → Cloudflare-A-Record `mc` → VPS → `scripts/deploy.sh` → `docker compose logs -f mc` bis `Done`.

**So kommen die Spieler rein:** Der Heim-Server hat keine öffentliche IPv4 (DS-Lite/CGNAT), deshalb ist keine Portfreigabe möglich. Ein VPS mit öffentlicher IP nimmt die Minecraft-Verbindungen an (Container `frps`). Der Heim-Server baut von innen eine verschlüsselte Verbindung zum VPS auf (Container `frpc`, wie cloudflared beim Tunnel). `mc.mtm-elcetric.uk` zeigt per A-Record (graue Wolke) auf den VPS.

```
Spieler ──TCP 25565 + UDP 24454──▶ VPS (frps) ◀══ TLS, Port 7000, vom Heim-Server aufgebaut ══ frpc ──▶ Minecraft-Container
```

---

## Aktueller Stand (2026-12-19): in Betrieb mit v1.3.2, TMM-Wächter scharf. Update auf v1.4.1 offen (Abschnitte 8.8 und 8.9, direkt auf v1.4.1 geht)

| Teil | Stand |
|---|---|
| **VPS (Weiterleitung)** | ✅ eingerichtet: Strato-VPS `31.70.105.70`, Ubuntu 26.04. frps läuft als Container `createa-colony-frps` in `/opt/createa-colony-relay` (Abschnitt 4.1). ufw erlaubt `7000/tcp`, `25565/tcp` und `24454/udp` (Sprachchat). Relay-Dateien für v1.1.0 eingespielt (2026-11-29, alte Fassung in `alt-v1.0/`): **Für v1.1.0 ist der VPS fertig, Schritt 2 in Abschnitt 8.1 entfällt.** Der MQTT-Broker (`vps-broker-mosquitto-1`, Port 8883) läuft unverändert daneben. |
| **Geheimnis `FRP_TOKEN`** | liegt nur auf dem VPS in `/opt/createa-colony-relay/.env`. Für den Heim-Server auslesen: `ssh root@31.70.105.70 'grep ^FRP_TOKEN= /opt/createa-colony-relay/.env'` und die Zeile in die `.env` des Minecraft-Servers übernehmen. |
| **Weiterleitung getestet** | ✅ Ein Test-Server (gleiches Pack, v1.0.1) hat sich per frpc zum VPS verbunden und war über `31.70.105.70:25565` von außen erreichbar. |
| **Client-Pack** | ✅ getestet: Release-ZIP in CurseForge importiert und auf dem Test-Server gespielt. v1.2.0 am 2026-12-01 lokal getestet (Docker-Server mit Update von v1.1.1, Client 1.2.0: Claims, Grab, Karte vom Server, DH-Verbindung). |
| **DNS `mc.mtm-elcetric.uk`** | ✅ A-Record `mc` → `31.70.105.70` (graue Wolke) |
| **Minecraft-Server** | ✅ läuft auf dem Server-PC, per frpc mit dem VPS verbunden. Von außen erreichbar über `mc.mtm-elcetric.uk` und `31.70.105.70` (geprüft 2026-11-28). Whitelist/OPs auf dem Server-PC pflegen (Abschnitt 6), nicht auf dem VPS. |
| **Absturz 2026-11-29 00:02** | ⚠️ Kampfwiener hat einen Spawner mit Carry On aufgehoben (Shift + Rechtsklick), der Server ist abgestürzt (`CarryOnCommon.potionLevel`, Fehler in Carry On 2.2.4.4). Der Spawner steckt in Kampfwieners Spielerdatei, deshalb crasht der Server erneut, sobald er joint. **Lösung: Abschnitt 7.1 einmal durchgehen.** Pack v1.0.2 sperrt Spawner für Carry On. |
| **Absturz 2026-11-29 abends** | ⚠️ Gleicher Fehler mit einer Schublade (Storage Drawers). Lösung wie oben (Abschnitt 7.1); v1.1.1 sperrt Schubladen für Carry On. |
| **Statistik-Datenpaket** | In v1.1.0 fehlten die Funktionen (nur `pack.mcmeta` kam an). Am 2026-11-29 von Hand nachgeladen, alle 10 Zähler da. v1.1.1 bringt das Paket vollständig mit. |

Zugang zum VPS: per SSH-Schlüssel als `root` (Passwort-Login ist abgeschaltet). Wer neu Zugang braucht, lässt seinen öffentlichen Schlüssel in `/root/.ssh/authorized_keys` eintragen.

---

## 1. Voraussetzungen

| | Minimum | Empfohlen |
|---|---|---|
| Betriebssystem | Ubuntu Server 22.04 / 24.04 (andere Linux mit Docker gehen auch) | |
| CPU | 4 Kerne | 6+ Kerne mit hohem Einzelkern-Takt (Minecraft rechnet die Welt größtenteils auf einem Kern) |
| RAM **frei** für diesen Server | 12 GB (10 GB Minecraft + Puffer) | 16 GB |
| Platte | 20 GB | SSD; Welt + Backups wachsen mit der Zeit |
| Netz | Internet; **keine** öffentliche IP nötig (Weiterleitung über den VPS) | Upload ≥ 10 Mbit/s |
| VPS (nur Weiterleitung) | beliebiger kleiner Linux-VPS mit öffentlicher IPv4 und Docker; frps braucht ~50 MB RAM | nahe am Heim-Standort (Ping) |

Prüfen, was frei ist:

```bash
free -h            # Spalte "available"
nproc
df -h /opt
sudo ss -tlnp | grep 25565    # darf nichts ausgeben (Port frei)
```

### Docker installieren (falls noch nicht da)

```bash
# offizielles Docker-Repository (https://docs.docker.com/engine/install/ubuntu/)
sudo apt-get update
sudo apt-get install -y ca-certificates curl git python3
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo $VERSION_CODENAME) stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo usermod -aG docker $USER     # danach einmal ab- und wieder anmelden
docker compose version            # muss v2.x zeigen
```

Läuft Docker schon für andere Anwendungen, nur prüfen: `docker compose version` (v2) und `python3 --version` (≥ 3.8; ist bei Ubuntu Server dabei).

## 2. Zugangsdaten besorgen

1. **frp-Geheimnis** (verbindet Heim-Server und VPS): `openssl rand -hex 32`. Derselbe Wert kommt in beide `.env`-Dateien (`FRP_TOKEN`).
   *Nur bei Variante Portfreigabe statt VPS:* Cloudflare-API-Token für den DDNS-Container: *My Profile → API Tokens → Create Token → Vorlage „Edit zone DNS“*, nur die eine Domain.
2. **RCON-Passwort**: ein langes Zufallspasswort, z. B. `openssl rand -base64 24`. Damit steuern Backup-Container und Admin-Konsole den Server. Es verlässt den Server nicht, der RCON-Port ist nicht nach außen offen.
3. Einen **CurseForge-API-Key** brauchst du normalerweise **nicht**, das Image bringt einen mit. Siehe [Fehler](#7-typische-fehler), falls Downloads mit `403` scheitern.

## 3. Einrichten

```bash
sudo mkdir -p /opt/createa-colony && sudo chown $USER: /opt/createa-colony
git clone https://github.com/M-0-K/createa-colony-server.git /opt/createa-colony
cd /opt/createa-colony
cp .env.example .env
chmod 600 .env
nano .env
```

Die Variablen in `.env`:

| Variable | Bedeutung |
|---|---|
| `MC_DOMAIN` | Name, unter dem die Spieler verbinden, hier `mc.mtm-elcetric.uk`. Die Domain muss bei Cloudflare liegen. |
| `COMPOSE_PROFILES` | `relay` = Weiterleitung über den VPS (unser Setup). `ddns` = Portfreigabe + Cloudflare-DDNS (nur mit öffentlicher IPv4). |
| `FRP_SERVER` | IP-Adresse (oder Hostname) des VPS |
| `FRP_TOKEN` | Geheimnis aus Schritt 2.1, identisch mit der VPS-`.env` |
| `FRP_SERVER_PORT`, `FRP_PUBLIC_PORT` | `7000` (Verbindung Heim → VPS) und `25565` (Spieler → VPS); nur ändern, wenn auf dem VPS belegt |
| `CLOUDFLARE_API_TOKEN` | nur Variante `ddns` |
| `MC_PORT` | Port des Servers im Heimnetz (LAN-Spieler können direkt `<Server-IP>` nutzen), Standard `25565` |
| `MC_MEMORY` | Arbeitsspeicher für Minecraft, Standard `10G`; nicht unter `8G` |
| `RCON_PASSWORD` | Passwort aus Schritt 2.2 (Pflicht) |
| `MC_WHITELIST` | Minecraft-Namen, die rein dürfen, kommagetrennt: `Alice,Bob` |
| `MC_OPS` | Admins im Spiel (dürfen `/gamemode`, `/tp` usw.), kommagetrennt |
| `MC_DIFFICULTY` | Schwierigkeit (`peaceful`/`easy`/`normal`/`hard`) |
| `MC_VIEW_DISTANCE`, `MC_SIMULATION_DISTANCE` | Sicht- und Simulationsweite in Chunks (10 / 8); kleiner = weniger Last |
| `BACKUP_INTERVAL`, `BACKUP_KEEP_DAYS` | Backup alle `6h`, aufbewahren `7` Tage |

`.env` steht in `.gitignore` und darf **nie** ins Repo (das Repo ist öffentlich).

**Serverliste (Text und Icon)** stehen nicht in `.env`, sondern im Repo: der Text als `MOTD` in `docker-compose.yml`, das Icon als `assets/server-icon.png` (neu zeichnen mit `python3 scripts/make_icon.py`). Sie kommen mit jedem Update über `scripts/deploy.sh` mit. Eine alte Zeile `MC_MOTD=…` in `.env` wird nicht mehr gelesen und kann raus.

**Regeln** für Spieler: [docs/REGELN.md](REGELN.md). Vorlage für den Discord-Server: [docs/DISCORD.md](DISCORD.md).

## 4. Netzwerk: Weiterleitung über den VPS

### 4.1 VPS vorbereiten (einmalig)

Auf dem VPS laufen evtl. schon andere Dienste (z. B. ein MQTT-Broker). frps braucht nur zwei freie TCP-Ports und einen UDP-Port und stört sonst nichts. Erst nachsehen:

```bash
ssh <benutzer>@<vps>
docker compose version                      # Docker da? Sonst wie in Abschnitt 1 installieren
sudo ss -tlnp | grep -E ':(7000|25565)\b'   # muss leer sein, sonst andere Ports in .env wählen
sudo ss -ulnp | grep -E ':24454\b'          # muss leer sein (Sprachchat)
sudo ufw status                             # Firewall aktiv?
```

frps einrichten. Es braucht nur den Ordner `relay/vps` aus dem Repo:

```bash
sudo mkdir -p /opt/createa-colony-relay && sudo chown $USER: /opt/createa-colony-relay
cd /opt/createa-colony-relay
for f in docker-compose.yml frps.toml .env.example; do
  curl -fsSLO "https://raw.githubusercontent.com/M-0-K/createa-colony-server/main/relay/vps/$f"
done
cp .env.example .env && chmod 600 .env
nano .env                                   # FRP_TOKEN eintragen (gleicher Wert wie auf dem Heim-Server)
docker compose up -d
docker compose logs frps | tail -3          # "frps started successfully"
```

Ports in der Firewall öffnen, sowohl auf dem VPS als auch in der Firewall beim Anbieter, falls es eine gibt (z. B. Hetzner Cloud Firewall, Oracle Security List):

```bash
sudo ufw allow 7000/tcp      # Heim-Server → VPS (frp, TLS + Token)
sudo ufw allow 25565/tcp     # Spieler → VPS
sudo ufw allow 24454/udp     # Sprachchat (Simple Voice Chat) → VPS
```

### 4.2 Heim-Server verbinden

In der `.env` des Minecraft-Servers `COMPOSE_PROFILES=relay`, `FRP_SERVER=<VPS-IP>` und `FRP_TOKEN` setzen. `scripts/deploy.sh` startet dann den Container `createa-colony-frpc` mit. Prüfen:

```bash
docker compose logs relay | tail -5         # "login to server success", "[minecraft] start proxy success"
                                            # und "[voicechat] start proxy success"
```

### 4.3 DNS bei Cloudflare

Cloudflare-Dashboard → `mtm-elcetric.uk` → *DNS → Records → Add record*:

| Type | Name | IPv4 address | Proxy status |
|---|---|---|---|
| `A` | `mc` | *IP des VPS* | **DNS only (graue Wolke)** |

- Die **orange Wolke (Proxy) darf nicht an sein**, weil Cloudflare-Proxy und Cloudflare Tunnel kein Minecraft-Protokoll durchlassen.
- **Keine „Published application“ bzw. Tunnel-Route für `mc` anlegen.** Die würde einen eigenen DNS-Eintrag auf den Tunnel setzen, und normale Minecraft-Clients kommen darüber nicht rein. Der vorhandene Tunnel für die Web-Apps (Grafana usw.) bleibt unverändert.
- Liegt `FRP_PUBLIC_PORT` nicht auf 25565, zusätzlich einen SRV-Eintrag `_minecraft._tcp.mc` → `mc.mtm-elcetric.uk`, Port = `FRP_PUBLIC_PORT` anlegen. Dann reicht den Spielern weiterhin die Adresse ohne Port.

Prüfen (von irgendwo):

```bash
dig +short mc.mtm-elcetric.uk     # muss die VPS-IP zeigen, keine Cloudflare-IP (104.x / 172.6x.x)
```

Dann von außen (Handy-Hotspot) mit `mc.mtm-elcetric.uk` verbinden, oder auf <https://mcsrvstat.us> prüfen.

Hinweis: Über die Weiterleitung sieht der Minecraft-Server bei allen Spielern die Adresse des frpc-Containers statt ihrer echten IP. Für einen Freundes-Server mit Whitelist ist das egal, nur IP-Bans gehen nicht.

### 4.4 Alternative: Portfreigabe (nur mit öffentlicher IPv4)

Ohne VPS, wenn der Anschluss eine öffentliche IPv4 hat: `COMPOSE_PROFILES=ddns`, `CLOUDFLARE_API_TOKEN` setzen, im Router TCP 25565 und UDP 24454 (Sprachchat) auf den Server freigeben (Fritz!Box: *Internet → Freigaben → Portfreigabe*). Der DDNS-Container hält dann `mc.<domain>` (graue Wolke) auf der aktuellen Heim-IP.

### 4.5 Sprachchat freischalten (einmalig, für v1.1.0)

Ab v1.1.0 hat das Pack **Simple Voice Chat**. Sprache läuft per UDP auf Port **24454**, getrennt von Minecraft. Der Client nimmt die Server-Adresse (`mc.mtm-elcetric.uk`) und den Port aus der Server-Config, deshalb muss der VPS genau 24454/UDP weiterreichen. Bestehendes Setup einmal nachziehen:

**Auf dem VPS** (zuerst, sonst lehnt frps den neuen Port ab):

```bash
cd /opt/createa-colony-relay
for f in docker-compose.yml frps.toml; do
  curl -fsSLO "https://raw.githubusercontent.com/M-0-K/createa-colony-server/main/relay/vps/$f"
done
sudo ufw allow 24454/udp
docker compose up -d                        # frps neu starten (Minecraft ist dabei kurz weg)
```

Gibt es beim Anbieter eine eigene Firewall, dort ebenfalls UDP 24454 freigeben. Die `.env` auf dem VPS braucht keine Änderung (Standard `FRP_VOICE_PORT=24454`).

**Auf dem Heim-Server:** `scripts/deploy.sh` wie bei jedem Update (Abschnitt 8). Danach:

```bash
docker compose logs relay | grep voicechat  # "[voicechat] start proxy success"
docker compose logs mc | grep -i voice      # Meldung, dass der Voice-Chat-Server auf Port 24454 gestartet ist
```

**Im Spiel prüfen:** Taste **V** öffnet das Sprachchat-Menü. Steht dort „Sprachchat nicht verfügbar“ bzw. ein durchgestrichenes Symbol über der Hotbar, kommt UDP nicht durch: VPS-Firewall, `[voicechat]`-Zeile im relay-Log und Server-Log prüfen. Minecraft selbst läuft davon unabhängig weiter.

## 5. Erster Start

```bash
cd /opt/createa-colony
scripts/deploy.sh
docker compose logs -f mc
```

`deploy.sh` holt das neueste Release-Tag, prüft das Pack (`build_pack.py`), baut `dist/server.zip`, lädt die Images und startet die Container.

Der erste Start lädt NeoForge und rund 110 Mods von CurseForge und erzeugt die Welt. Das dauert **5–15 Minuten**. Fertig ist er bei:

```
[Server thread/INFO] [minecraft/DedicatedServer]: Done (93.123s)! For help, type "help"
```

Danach: `docker compose ps` zeigt `healthy`. Aus dem LAN mit `<Server-IP>` verbinden, von außen (z. B. Handy-Hotspot am Laptop) mit `mc.<domain>`. Zusätzlich prüft <https://mcsrvstat.us> von außen.

## 6. Betrieb

| Aufgabe | Befehl (im Ordner `/opt/createa-colony`) |
|---|---|
| Server-Konsole (Befehle ohne `/`) | `docker compose exec mc rcon-cli` |
| Spieler auf die Whitelist | `docker compose exec mc rcon-cli whitelist add NAME` |
| Spieler zum OP machen | `docker compose exec mc rcon-cli op NAME` |
| Wer ist online? | `docker compose exec mc rcon-cli list` |
| Log ansehen | `docker compose logs -f --tail 200 mc` |
| Neustart | `docker compose restart mc` |
| Stoppen / Starten | `docker compose stop` / `docker compose up -d` |
| Lag untersuchen | `docker compose exec mc rcon-cli spark profiler start --timeout 120`, nach 2 Minuten erscheint ein Link mit dem Ergebnis |
| Welt vorab generieren (weniger Lag beim Erkunden) | siehe Abschnitt 6.7 |
| Leistung jetzt (TPS, ms pro Tick, was ServerCore gerade gedrosselt hat) | `docker compose exec mc rcon-cli spark tps` und `… servercore status` |
| Ressourcen | `docker stats createa-colony-mc` |

Whitelist und OPs aus `.env` werden bei jedem Start gesetzt. Was du per Befehl hinzufügst, bleibt ebenfalls erhalten.

### 6.1 Claims und Chunk-Loader (Open Parties and Claims, ab v1.1.0)

Spieler sichern Gebiete selbst und halten Chunks geladen. Das geht im Spiel über das OPAC-Menü (Taste Komma) oder per Befehl:

| Befehl | Wofür |
|---|---|
| `/oclaims` | Chunks beanspruchen, freigeben, als Forceload markieren |
| `/oparties` | Partys (Gruppen) verwalten |
| `/opac` | Admin- und Config-Befehle (nicht `/openpac-…`) |

- **Was Claims schützen (ab v1.2.0):** Kisten, Fässer, Öfen, Trichter usw. und Abbauen/Setzen sind für Fremde gesperrt. **Für alle frei** sind Türen, Falltüren, Zauntore, Hebel, Knöpfe, Betten, Werkbänke, Netherportale und Gräber (Abbauen erlaubt, sonst käme niemand an sein Grab im Claim eines anderen). Party-Mitglieder dürfen alles. Abbauen/Setzen kann jeder Besitzer für seine Claims selbst freigeben (*My Player Config* → *Allow Blocks By Players* und *Allow Item Use*). Dann sind dort aber auch seine Kisten offen.
- **Server-Config:** `data/config/openpartiesandclaims-server.toml`. Quelle ist `pack/overrides/server/config/` (nur die geänderten Werte: frei benutzbare Blöcke, was Spieler selbst einstellen dürfen). Die Datei wird bei jedem Update überschrieben, der Server ergänzt die übrigen Werte mit den Standards (`maxPlayerClaims` 500, `maxPlayerClaimForceloads` 10). Ändern also im Repo, nicht auf dem Server.
- **Standardwerte für Spieler:** `data/world/serverconfig/openpartiesandclaims-default-player-config.toml`, ebenfalls aus `pack/overrides/server/world/serverconfig/` und bei jedem Update überschrieben (darin u. a. `offlineForceload = true`, damit Chunk-Loader auch ohne Spieler online laufen, und Netherportale für alle). Optionen, die Spieler selbst einstellen dürfen, wirken nur bei neuen Spielern: Wer schon gespielt hat, hat eine eigene Kopie in `data/world/data/openpartiesandclaims/player-configs/`. Was alle betreffen soll, gehört deshalb in die Server-Config (wie Türen und Portale).
- **Lag durch Forceloads:** Mit spark prüfen (Abschnitt 6, „Lag untersuchen“). Liegt es an geladenen Chunks, `maxPlayerClaimForceloads` in der Server-Config senken und `docker compose restart mc` ausführen.

### 6.2 Spielzeit und Tode (Datenpaket, ab v1.1.0)

Das Server-Paket bringt das Datenpaket `world/datapacks/createa-statistik` mit (Quelle: `pack/overrides/server/world/datapacks/`). Es läuft nur auf dem Server, die Spieler brauchen dafür nichts. Beim ersten Start aktiviert Minecraft es von selbst.

- **Tab-Liste:** Spielzeit als „X h Y min“ (alle 10 Sekunden aktualisiert). **Seitenleiste:** Tode. `/trigger statistik` zeigt jedem Spieler seine Werte im Chat.
- Gezählt wird erst ab dem ersten Start mit dem Datenpaket. Ältere Werte aus `world/stats` übernimmt Minecraft nicht.
- Die Anzeige wird nur beim allerersten Laden gesetzt. Danach kannst du sie dauerhaft ändern, z. B. Seitenleiste aus: `docker compose exec mc rcon-cli scoreboard objectives setdisplay sidebar`. Wieder an: `… setdisplay sidebar cs_tode`.
- Abschalten: `docker compose exec mc rcon-cli datapack disable "file/createa-statistik"`.

### 6.3 Gräber (GraveStone Mod, ab v1.2.0)

Beim Tod legt die Mod einen Grabstein mit dem Inventar an und gibt dem Spieler einen Totenschein (Koordinaten, Liste der Sachen). Carry On kann Gräber nicht aufheben (`gravestone:*` in `forbiddenTiles`). In Claims sind Gräber für alle abbaubar (`break$gravestone:gravestone` in der OPAC-Server-Config). Beim Abbauen kommt alles an seinen Platz zurück, nur Curios-Gegenstände landen im normalen Inventar.

- **Sachen verloren** (z. B. Grab zerstört, kein Platz für ein Grab): Jeder Tod wird mit einer ID gespeichert. Als OP mit Shift + Rechtsklick auf den Totenschein bekommst du den fertigen Befehl, sonst steht die ID im Log (`docker compose logs mc | grep 'death ID'`). Dann `docker compose exec mc rcon-cli restore <Spieler> <ID> add`.
- **Einstellungen:** `data/config/gravestone-server.toml` (legt die Mod beim ersten Start an, liegt nicht im Pack). Standard: Jeder darf jedes Grab abbauen (`only_owners_can_break = false`).

### 6.4 Sozialstunden (Datenpaket, ab v1.3.0)

Regel 5: pro 15 h Spielzeit 1 h Sozialdienst im Spawn-Dorf. Das steckt im selben Datenpaket (`createa:sozial/…`), für Spieler gibt es `/trigger dienst` (Stempeluhr) und `/trigger statistik` (Konto).

- **Rechnung:** fällig = (Spielzeit seit Einführung − Zeit im Dienst) ÷ 15. Konto = geleistet (Dienst + Gutschriften) − fällig. Wer vor 1.3.0 gespielt hat, startet mit 0. Alles intern in Ticks: **72000 = 1 h**, 1200 = 1 min.
- **Gezählt** wird nur, wer eingestempelt ist, im Dorfbereich (Oberwelt) steht und sich in den letzten 2 Minuten umgeschaut hat. Ausloggen, Dorf verlassen oder Dimension wechseln stempelt aus.
- **Tab-Liste:** Team `ehrenbuerger` (★ gold) ab +1 h, Team `rueckstand` (⚠ rot) ab −2 h. Spieler im Rückstand werden beim Einloggen und stündlich erinnert. **Ab −5 h entscheidest du** (Regel 5), das Datenpaket bannt nicht selbst.

**Dorfbereich festlegen.** Ab Werk ist ein Platzhalter gesetzt: ±80 Blöcke um den Spawn (X −730 bis −570, Z −1469 bis −1309). Zum Ausmessen an zwei gegenüberliegende Ecken des Dorfs stellen, mit F3 X und Z ablesen und dann:

```bash
docker compose exec mc rcon-cli 'function createa:sozial/bereich_setzen {x1:-730,z1:-1469,x2:-570,z2:-1309}'
docker compose exec mc rcon-cli data get storage createa:sozial bereich   # prüfen
```

Die Ecken dürfen in beliebiger Reihenfolge stehen, die Höhe zählt nicht. Der Bereich ist in der Welt gespeichert und bleibt bei Updates erhalten.

**Befehle für Admins**

| Was | Befehl (im Spiel mit `/`, sonst über `rcon-cli`) |
|---|---|
| Konto aller Spieler, die online sind (im Spiel) | `function createa:sozial/liste` |
| Konto eines Spielers in Minuten | `scoreboard players get NAME cs_konto` |
| Alle Konten in der Seitenleiste, auch offline (Minuten) | `scoreboard objectives setdisplay sidebar cs_konto` (zurück: `… setdisplay sidebar cs_tode`) |
| 1 h gutschreiben (z. B. großes Dorfprojekt) | `scoreboard players add NAME cs_sozial 72000` |
| 30 min abziehen (z. B. AFK-Trick) | `scoreboard players remove NAME cs_sozial 36000` |
| Gegen XP getauscht (Ticks, 3600 = 1 Level) | `scoreboard players get NAME cs_soz_xp` |
| Konto auf null setzen | `scoreboard players operation NAME cs_soz_basis = NAME cs_zeit` und `scoreboard players set NAME cs_sozial 0`, `… cs_soz_dienst 0`, `… cs_soz_xp 0` |

`cs_konto` wird nur aktualisiert, während der Spieler online ist (alle 10 Sekunden). Gutschriften wirken auch für Spieler, die offline sind; die Meldung „hat eine Sozialstunde geleistet“ kommt dann beim nächsten Einloggen.

**Überstunden gegen XP:** `/trigger xp` (1 Level) bzw. `/trigger xp set N`. 3 min Guthaben = 1 Level, nur Guthaben über null. Die getauschte Zeit steht in `cs_soz_xp` und wird vom Konto abgezogen, „geleistet“ (`cs_sozial`) bleibt.

**Weitere Befehle im selben Datenpaket:** `/trigger hilfe` zeigt allen Spielern die Befehle und Tasten (klickbar), ein Hinweis darauf kommt beim Einloggen. Wer von einem Spieler getötet wird, lässt seinen **Kopf** an der Todesstelle fallen (Zähler `cs_pvp_tod`, Loot-Tabelle `createa:kopf`); die übrigen Sachen bleiben im Grab.

### 6.5 Ein Blei für alle (Datenpaket `createa-blei`, ab v1.3.0)

*Create: The Factory Must Grow* und *Create: Going Nuclear* bringen beide Blei mit. Das Datenpaket macht TFMG-Blei zum einzigen: Die Going-Nuclear-Rezepte nehmen jedes Blei (`c:ingots/lead` usw.) und geben TFMG-Blei aus, Going-Nuclear-Bleierz droppt TFMG-Rohblei und entsteht **in neuen Chunks** nicht mehr. Altbestände wandeln Spieler in der Steinsäge 1:1 um. Das Paket wird mit `scripts/make_blei.py` aus den Mod-Jars erzeugt: **Nach einem Update von TFMG oder Going Nuclear neu erzeugen** und committen (Aufruf steht im Skript).

Ab v1.4.0 (Going Nuclear 0.612) nehmen die Going-Nuclear-Rezepte von sich aus jedes Blei. Das Paket ersetzt nur noch die Rezepte, die Blei ausgeben, die Loot-Tabellen der Erze und den Biome-Modifier `goingnuclear:lead_ore` (Pfad `data/goingnuclear/neoforge/biome_modifier/`). Bis 0.512 lagen die Biome-Modifier der Mod in `data/neoforge/biome_modifier/`, einem Ordner, den NeoForge nicht liest: Going-Nuclear-Bleierz, Uran und radioaktive Höhlen sind in der bisherigen Welt **nie entstanden**. Das lag an der Mod, nicht am Paket. Dessen damalige Abschaltung (`data/neoforge/neoforge/biome_modifier/lead_ore.json`) traf eine ID, die es gar nicht gab, und hatte keine Wirkung. Ab 0.612 entstehen Uran-Lagerstätten und radioaktive Höhlen in neuen Chunks, das Bleierz unterdrückt das Paket weiter.

### 6.6 TMM-Wächter: Bann bei überfälligen Issues (ab v1.3.0)

Regel 6: Wer im TMM-Team ist und verknüpft wurde, ist gebannt, solange ihm in GitLab ein Issue der Gruppe `tmm-racedeveloping` zugewiesen ist, dessen Fälligkeitsdatum vor heute liegt. Das erledigt der Container `createa-colony-tmm-waechter` (`tmm-waechter/waechter.py`) alle 15 Minuten per RCON. Er hebt nur Banns auf, die er selbst gesetzt hat (`tmm/gebannt.json`). Banns von dir bleiben unberührt, auch wenn das Issue erledigt ist.

**Issue-Liste im Chat (ab v1.3.1):** Wer verknüpft und online ist, bekommt etwa eine Minute nach dem Einloggen und danach jede Stunde seine offenen Issues der Gruppe in den Chat: höchstens 8, überfällige rot zuerst, jedes anklickbar (öffnet GitLab), dazu „fällig TT.MM.“ (gelb ab 3 Tagen vorher). Wer keine offenen Issues hat, bekommt nichts. Abstand über `TMM_ERINNERUNG` in `.env` (Sekunden, `0` = aus). Die Liste kommt auch mit `TMM_MODUS=protokoll`.

**Einrichten (einmalig):**

1. In GitLab (`git.hs-mittweida.de`) ein Token mit dem Recht **`read_api`** anlegen, das die Gruppe `tmm-racedeveloping` lesen darf (Personal Access Token eines Mitglieds oder Group Access Token mit Rolle *Reporter*).
2. In `/opt/createa-colony/.env`: `TMM_GITLAB_TOKEN=…` eintragen und `tmm` zu den Profilen hinzufügen, z. B. `COMPOSE_PROFILES=relay,tmm`. Zum Ausprobieren erst `TMM_MODUS=protokoll` (bannt nicht, schreibt nur ins Log).
3. Verknüpfung anlegen, eine Zeile pro Person, `gitlab-benutzername = MC-Name`:
   ```bash
   mkdir -p tmm && cp tmm-waechter/verknuepfung.beispiel.txt tmm/verknuepfung.txt && nano tmm/verknuepfung.txt
   ```
   Den GitLab-Benutzernamen zeigt das Profil (`@name`). Wer nicht in der Datei steht, wird nie gebannt. Die Datei bleibt nur auf dem Server, das Repo ist öffentlich.
4. Starten und prüfen:
   ```bash
   docker compose up -d tmm-waechter
   docker compose logs -f tmm-waechter   # "N offene Issues bei M Verknuepfungen, K Spieler ueberfaellig: ..."
   ```
   Stimmt das Log, `TMM_MODUS=bannen` setzen und `docker compose up -d tmm-waechter`.

**Im Betrieb:** Die Verknüpfung liest der Wächter bei jedem Lauf neu, ein Neustart ist nicht nötig. Jemanden vorzeitig entbannen geht nicht dauerhaft: Ist das Issue noch überfällig, bannt der nächste Lauf wieder. Dafür das Fälligkeitsdatum in der Spec verschieben oder das Issue schließen lassen. Issues mit bestimmten Labels ausnehmen: `TMM_IGNORIER_LABELS=Backlog,on hold` in `.env`. Abschalten: `tmm` aus `COMPOSE_PROFILES` nehmen und `docker compose stop tmm-waechter`. Von ihm gesetzte Banns hebst du dann mit `rcon-cli pardon NAME` selbst auf (Liste in `tmm/gebannt.json`).

**Fehler im Log:** `HTTPError 401` = Token falsch oder abgelaufen. `404` = Gruppe falsch oder Token darf sie nicht sehen. `URLError` = der Server-PC erreicht `git.hs-mittweida.de` nicht. Bei Fehlern ändert der Wächter nichts an den Banns.

### 6.7 Performance: Lag beim Erkunden (ab v1.3.0)

**Woher der Lag kommt.** Gemessen am 2026-12-04 mit 5 Spielern: Der Server-Thread lief bei ~98 % eines Kerns, die Oberwelt brauchte 40 bis 66 ms pro Tick (erlaubt sind 50). Ohne Spieler: ~3 % CPU. Teuer ist vor allem **neues Gelände**. Ein Testlauf mit v1.3.0 (16 Kerne) erzeugt im Dschungel rund 19 Chunks pro Sekunde und braucht dafür schon fast den ganzen Tick. Wer mit Elytra oder Luftschiff in unbekanntes Gebiet fliegt, verlangt bei Sichtweite 10 schnell 30 bis 40 neue Chunks pro Sekunde, und mehrere Spieler in verschiedenen Richtungen addieren sich. Dschungel ist besonders teuer: riesige Bäume (Tectonic, Oh The Trees You'll Grow), Minen mit Spinnen-Spawnern und Loren voller Kisten, viele Tiere. Beim Fällen werfen die Blätter (Fast Leaf Decay) Hunderte Setzlinge auf einmal ab.

**Was v1.3.0 dagegen tut (nur auf dem Server):**

- **Lithium** beschleunigt die Spiellogik (Kollisionen, KI, Chunk-Zugriffe). Mit Sable kollidierende Teile schaltet Lithium beim Start selbst ab („Force-disabling mixin … added by mods [sable]“ im Log ist normal).
- **ServerCore** (`pack/overrides/server/config/servercore/`): Liegt der Tick im Schnitt über 45 ms, senkt es nacheinander die Tick-Distanz für Chunks (8→5), die Mob-Obergrenze (100→60 %), die Simulationsweite (8→5) und zuletzt die Sichtweite (10→6). Geht die Last zurück, stellt es alles wieder hoch. Dazu: höchstens 32 Tiere einer Art im Umkreis von 64 Blöcken lassen sich züchten, Spawner zählen zur Mob-Obergrenze, Items und XP-Kugeln fallen in größerem Umkreis zusammen, Dorfbewohner in 1×1-Zellen ticken seltener. Die *Activation Range* von ServerCore bleibt **aus**, sie würde Create-Contraptions, Luftschiffe und Kolonisten ausbremsen. Was gerade gedrosselt ist: `rcon-cli servercore status`.
- **Chunks asynchron speichern** (`SYNC_CHUNK_WRITES: "false"` in `docker-compose.yml`): Das Schreiben neuer Chunks hält den Server-Thread nicht mehr an.
- **Distant Horizons** auf dem Server gebremst: Echtzeit-Updates nur noch 96 statt 256 Chunks um jeden Spieler, Weitsicht-Daten bis 512 statt 4096 Chunks, weniger Anfragen pro Sekunde.

**Was am meisten bringt: die Welt vorab generieren.** Dann muss beim Spielen kaum noch Gelände entstehen, und Distant Horizons hat mehr Daten für die Weitsicht. Am besten nachts:

```bash
docker compose exec mc rcon-cli chunky world minecraft:overworld
docker compose exec mc rcon-cli chunky center -650 -1389     # Spawn
docker compose exec mc rcon-cli chunky radius 4000           # 8000 x 8000 Blöcke, ca. 250 000 Chunks
docker compose exec mc rcon-cli chunky start
docker compose exec mc rcon-cli chunky progress              # Stand und Restzeit
```

Pausieren mit `chunky pause`, weiter mit `chunky continue` (auch nach einem Neustart). Chunky nimmt sich nur die freie Zeit im Tick, spielen geht nebenbei, ist aber zäher. Rechne mit mehreren Stunden und einigen GB mehr in `data/world` und in den Backups. Danach lohnt eine **Weltgrenze** knapp innerhalb des generierten Bereichs, damit niemand mehr neues Gelände erzeugt: `rcon-cli worldborder center -650 -1389` und `rcon-cli worldborder set 7800`. Die Grenze ist eine Spielregel-Entscheidung (Wildnis ab 1000 Blöcken bleibt), deshalb ist sie nicht voreingestellt.

**Wenn es trotzdem laggt:** während des Lags `rcon-cli spark profiler start --timeout 120` und den Link aus dem Ergebnis an Moritz schicken. Darin steht, welche Mod und welcher Ort die Zeit braucht. Typische Funde: eine Farm mit sehr vielen Tieren (`/mobcaps`, ServerCore), eine riesige Create-Anlage in einem Chunk-Loader, viele Kolonien. Weitere Stellschrauben, alle in `pack/overrides/server/config/servercore/config.yml`: `target-mspt` niedriger (drosselt früher), `min`-Werte der dynamischen Einstellungen. Die Werte `VIEW_DISTANCE`/`SIMULATION_DISTANCE` in `.env` sind die Obergrenzen.

### 6.8 Das End (Nullscape und Moog's End Structures, ab v1.4.0)

*Nullscape* ersetzt das Gelände des End (schwebende Inseln, Bögen, Höhlen), *Moog's End Structures* setzt rund 25 Bauwerke dazu. Beide sind reine Server-Mods (nur Daten, keine neuen Blöcke), die Spieler brauchen sie nicht. Nullscape macht das End 384 statt 256 Blöcke hoch und stellt End-Städte weiter auseinander (Abstand 26 statt 20 Chunks). Neues Gelände entsteht nur in Chunks, die noch nie generiert wurden. Bis v1.3.2 hat niemand das End betreten, deshalb gilt es dort überall. Waren doch schon Chunks da, gibt es an ihrem Rand eine harte Kante zum neuen Gelände.

- **Vor dem Update prüfen**, ob das End schon Chunks hat: `ls data/world/DIM1/region 2>/dev/null | wc -l`. 0 oder Fehler heißt: nichts generiert, alles gut. Sonst vor dem Update nachfragen, ob dort jemand gebaut hat. Wenn nicht: Server stoppen, Backup, `mv data/world/DIM1 backups/DIM1-vor-v1.4.0`, dann das Update. Der Drachenkampf beginnt dann neu.
- **Last:** Elytra-Flüge erzeugen im End schnell viel neues Gelände. Vorgenerieren geht wie in Abschnitt 6.7, mit `chunky world minecraft:the_end`, `chunky center 0 0` und `chunky radius 3000`.

### 6.9 Gepanzerte Elytra (Datenpaket `createa-elytra`, ab v1.4.1)

Eigenes Datenpaket, nur Server. Liegen eine Elytra und ein Vanilla-Brustpanzer als Items auf einem Amboss, wird daraus alle 10 Ticks eine Elytra mit der Rüstung des Panzers (Werte fest je Material in `werte.mcfunction`) und den Verzauberungen beider Teile. Der Panzer steckt vollständig in `custom_data.createa_elytra.brust` und kommt auf einem Schleifstein unverändert zurück, die Elytra bekommt ihre alten Verzauberungen wieder. Bekannte Grenzen: Die Elytra nutzt sich durch Treffer nicht ab (Minecraft beschädigt nur echte Rüstungsteile), Verzauberungen, die erst nach dem Panzern dazukommen, gehen beim Trennen verloren. Abschalten: `docker compose exec mc rcon-cli datapack disable "file/createa-elytra"`.

## 7. Typische Fehler

| Meldung im Log | Ursache und Lösung |
|---|---|
| `Mods Need Download` / `need to be downloaded manually` | Ein Mod-Autor erlaubt keine automatischen Downloads. Die angezeigten Dateien im Browser von CurseForge laden, nach `/opt/createa-colony/downloads/` kopieren (z. B. mit `scp`), dann `docker compose up -d`. |
| `403` / `Unauthorized` bei CurseForge-Downloads | Eigenen API-Key anlegen (<https://console.curseforge.com>, kostenlos). In `.env` `CF_API_KEY='$2a$10$...'` eintragen (einfache Anführungszeichen!) und in `docker-compose.yml` unter `mc.environment` die Zeile `CF_API_KEY: ${CF_API_KEY}` ergänzen. |
| `OutOfMemoryError` / Container startet ständig neu | `MC_MEMORY` erhöhen, und der Host braucht ~2 GB mehr als `MC_MEMORY`. `free -h` prüfen. |
| `Address already in use` / Port belegt | Anderer Dienst auf 25565: `MC_PORT=25566` setzen und Router-Freigabe anpassen. Dann muss im SRV-Eintrag oder in der Adresse `mc.<domain>:25566` stehen. |
| Spieler: `Connection timed out` | `dig mc.mtm-elcetric.uk` = VPS-IP (graue Wolke)? `docker compose logs relay` zeigt „start proxy success“? Auf dem VPS `docker compose logs frps` und Firewall (Ports 25565 + 7000, auch beim Anbieter)? Läuft `mc` (`docker compose ps`)? |
| `relay`: `login to the server failed` / Token-Fehler | `FRP_TOKEN` in beiden `.env` gleich? Port 7000 am VPS erreichbar (`nc -vz <vps> 7000`)? |
| Spieler: `Mod rejections` / `Incompatible mod set` | Spieler hat eine andere Pack-Version. Er soll die Client-ZIP des Releases importieren, das auf dem Server läuft (`git describe --tags`). |
| `Can't keep up! Is the server overloaded?` | Gelegentlich normal. Dauerhaft: Spark-Profil machen (s. o.), `MC_VIEW_DISTANCE`/`MC_SIMULATION_DISTANCE` senken, Welt mit Chunky vorgenerieren. |

### 7.1 Server ist abgestürzt (z. B. durch Carry On)

Woran man es erkennt: `docker compose ps` zeigt `mc` als `unhealthy`, oder der Container startet ständig neu. Im Log steht `Encountered an unexpected exception`, der Bericht liegt in `data/crash-reports/`. Die Welt wird beim Absturz noch gespeichert („All dimensions are saved“), es geht also nichts verloren.

```bash
cd /opt/createa-colony
ls -t data/crash-reports | head -3              # neuester Bericht
docker compose logs --tail 200 mc | grep -B2 -A12 'unexpected exception'
```

**Absturz durch Carry On** (im Bericht steht `tschipp.carryon`): Der getragene Block ist in der Spielerdatei gespeichert, der Server crasht also bei jedem Join dieses Spielers erneut. Ein einfacher Neustart reicht deshalb nicht. Bei gestopptem Server den Carry-On-Eintrag entfernen:

```bash
cd /opt/createa-colony
docker compose stop mc
git fetch --tags && git -c advice.detachedHead=false checkout "refs/tags/$(git tag -l 'v*' --sort=-v:refname | head -n1)"
scripts/carryon-clear.sh Kampfwiener    # Name des Spielers, der etwas getragen hat
scripts/deploy.sh                       # sichert die Welt, baut das Pack, startet den Server
```

- Das Skript ändert nur den Carry-On-Eintrag. Inventar, Position und Fortschritt bleiben, der getragene Block ist danach weg. Vorher legt es eine Kopie `backups/carryon-clear/<uuid>.dat.vor-carryon-clear-…` an (bis v1.1.0 lag die Kopie in `data/world/playerdata/` und hat die Backups blockiert, siehe Abschnitt 9). Ohne Namen prüft es alle Spieler.
- **Kein `sudo` nötig.** Die Weltdateien gehören dem Container-Benutzer (UID 1000), darum läuft die Bearbeitung in einem kurzen Python-Container (`python:3.12-alpine`, wird beim ersten Mal geladen). Läuft der Server noch, bricht das Skript ab.
- Ältere Stände ohne `carryon-clear.sh` (v1.0.2): `sudo python3 scripts/carryon-clear.py Kampfwiener`.
- Bis das erledigt ist, können alle anderen nach `docker compose restart mc` normal spielen. Nur der betroffene Spieler darf nicht joinen.

**Anderer Absturz:** Erst `docker compose restart mc`. Kommt er wieder, den Crash-Bericht sichern und das Mod suchen, das darin ganz oben unter `at TRANSFORMER/<mod>@…` steht.

## 8. Updates (die Welt bleibt erhalten)

Neue Pack-Versionen erscheinen als **Release-Tag** (`v1.0.2` …) im Repo; die Spieler laden dazu die passende Client-ZIP.

**Wo die Welt liegt:** Alles, was zum Spielstand gehört, liegt in `/opt/createa-colony/data/`: die Welt `data/world` (mit Nether, End und Spielerdaten), dazu `whitelist.json`, `ops.json` und `server.properties`. Der Container ist nur das Programm. Ihn zu löschen, neu zu bauen oder ein neues Image zu ziehen, lässt `data/` unberührt. Ein Update tauscht nur Mods und Configs aus.

**Update in einem Schritt:**

```bash
cd /opt/createa-colony
scripts/deploy.sh             # neuestes Tag
docker compose logs -f mc     # warten bis "Done (...)! For help, type "help""
```

Was `deploy.sh` dabei macht:

1. **Sichert die Welt** nach `backups/`: über den Backup-Container, wenn der Server läuft. Läuft er nicht (z. B. nach einem Absturz), hält das Skript ihn an und packt `data/world` direkt nach `backups/vor-update-<Zeit>.tgz`. Das erledigt ein kurzer `alpine`-Container, deshalb braucht es kein `sudo`, obwohl die Weltdateien UID 1000 gehören. Nur bei sehr großen Welten und eigenem frischem Backup: `SKIP_BACKUP=1 scripts/deploy.sh`.
2. Holt das Tag und prüft das Pack (bricht bei Fehlern ab, bevor etwas am Server passiert).
3. Startet die Container und **startet den Server neu, wenn sich das Pack geändert hat**. Beim Stoppen speichert der Server die Welt (`stop_grace_period: 2m`).

Ein bestimmtes Tag oder **Rollback** auf das vorige:

```bash
git tag -l 'v*' --sort=-v:refname   # vorhandene Versionen
scripts/deploy.sh v1.0.1
```

**Nie machen**, denn damit ist die Welt weg:

- `data/` löschen oder verschieben, oder den Repo-Ordner löschen bzw. neu klonen, ohne `data/` mitzunehmen
- `git clean -fdx` im Repo-Ordner (löscht alle nicht versionierten Dateien, also auch `data/`, `backups/` und `.env`)

Harmlos sind dagegen `docker compose down`, `docker compose down -v`, `docker compose pull` und `docker system prune`: Die Welt ist ein normaler Ordner auf dem Server-PC, kein Docker-Volume.

Beim Wechsel der Pack-Version ersetzt der Container die Mods passend zum neuen Server-Paket. Dafür sorgt `CF_FORCE_SYNCHRONIZE: "true"` in `docker-compose.yml`, nicht entfernen: Ohne die Einstellung meldet das Image „already installed“ und behält die alten Mods. Configs aus dem Pack überschreiben bei jedem Start die in `data/config/`. Configs deshalb nicht auf dem Server von Hand ändern, sondern im Pack. Wurden Mods entfernt, verschwinden deren Blöcke aus der Welt. Deshalb das Backup vorher.

Die Docker-Images (`itzg/minecraft-server:java21` usw.) aktualisiert `deploy.sh` mit `docker compose pull`.

### 8.1 Checkliste: Update auf v1.1.0

v1.1.0 bringt Claims/Chunk-Loader (Open Parties and Claims), Fast Leaf Decay, Sprachchat (Simple Voice Chat), das Statistik-Datenpaket und enthält alle Korrekturen aus v1.0.2. **Neu ist ein zweiter Port (24454/UDP) für den Sprachchat**, deshalb zuerst der VPS, dann der Server-PC.

1. **Spieler vorwarnen:** Der Server ist ca. 5–15 Minuten weg, danach brauchen alle die neue Client-ZIP 1.1.0.
2. **VPS** (`ssh root@31.70.105.70`), Abschnitt 4.5 (✅ am 2026-11-29 erledigt):
   ```bash
   cd /opt/createa-colony-relay
   for f in docker-compose.yml frps.toml; do
     curl -fsSLO "https://raw.githubusercontent.com/M-0-K/createa-colony-server/main/relay/vps/$f"
   done
   sudo ufw allow 24454/udp
   docker compose up -d && docker compose logs frps | tail -3
   ```
3. **Server-PC** (`/opt/createa-colony`). Falls v1.0.2 noch nicht drauf war und Kampfwiener seit dem Absturz nicht mehr joinen konnte: vorher Abschnitt 7.1 (Carry-On-Daten entfernen). Dann:
   ```bash
   cd /opt/createa-colony
   git status                                  # muss sauber sein
   git fetch --tags origin
   git checkout refs/tags/v1.1.0               # erst das neue deploy.sh holen ("detached HEAD" ist normal)
   scripts/deploy.sh v1.1.0                    # sichert die Welt, baut das Pack, startet neu
   docker compose logs -f mc                   # warten bis "Done (...)"
   ```
   **Warum erst auschecken:** Sonst läuft das alte `deploy.sh` und ersetzt sich mitten im Lauf selbst durch die neue Fassung (Bash liest Skripte stückweise, das kann schiefgehen). Das alte aus v1.0.1 startet den Server nach dem Pack-Wechsel außerdem nicht neu.
4. **Prüfen:**
   ```bash
   docker compose ps                                  # mc "healthy", relay "Up"
   docker compose logs relay | grep -E 'minecraft|voicechat'   # beide "start proxy success"
   docker compose logs mc | grep -i voice             # Voice-Chat-Server auf Port 24454 gestartet
   ```
   Im Spiel (mit Client 1.1.0) **Alt + V** drücken: Das Menü öffnet sich, das Symbol über der Hotbar ist nicht durchgestrichen.
5. **Wenn etwas schiefgeht:** `scripts/deploy.sh v1.0.2` stellt die alte Version wieder her (die Welt bleibt). Geht nur der Sprachchat nicht, kann der Server trotzdem laufen: VPS-Firewall und `relay`-Log prüfen (Abschnitt 4.5).

### 8.2 Checkliste: Update auf v1.1.1

v1.1.1 ist ein reines Korrektur-Update: Carry On kann keine Schubladen (Storage Drawers) mehr aufheben, das Statistik-Datenpaket ist vollständig, und `deploy.sh` erkennt fehlgeschlagene Backups. **Die Mods sind unverändert**, Spieler mit Client 1.1.0 können weiter verbinden. VPS und Ports bleiben, wie sie sind.

1. **Steckt noch ein getragener Block in einer Spielerdatei** (Server stürzt beim Join ab)? Dann zuerst Abschnitt 7.1. Danach die alte Sicherungskopie aus `playerdata` holen, sonst scheitern die Backups:
   ```bash
   docker run --rm -v "$PWD/data:/data" -v "$PWD/backups:/backups" alpine sh -c 'mv /data/world/playerdata/*.vor-carryon-clear-* /backups/' 2>/dev/null || true
   ```
2. **Update** (`/opt/createa-colony`):
   ```bash
   cd /opt/createa-colony
   git status                                  # muss sauber sein
   git fetch --tags origin
   git checkout refs/tags/v1.1.1               # erst das neue deploy.sh holen
   scripts/deploy.sh v1.1.1                    # sichert die Welt, baut das Pack, startet neu
   docker compose logs -f mc                   # warten bis "Done (...)"
   ```
3. **Prüfen:**
   ```bash
   docker compose exec mc rcon-cli function createa:laden       # "Executed ..." statt "Unknown function"
   grep -c 'storagedrawers:\*' data/config/carryon-common.toml   # 1
   ```
   Im Spiel: `/trigger statistik` zeigt die eigenen Werte. Shift + Rechtsklick auf eine Schublade hebt sie nicht mehr auf.
4. **Rollback:** `scripts/deploy.sh v1.1.0` (die Welt bleibt).

### 8.3 Checkliste: Update auf v1.2.0

v1.2.0 holt Weitsicht und Karte auf den Server. **Distant Horizons läuft jetzt auch auf dem Server**, mit `distantGeneratorMode = PRE_EXISTING_ONLY`: Der Server baut LODs nur aus Chunks, die schon generiert sind, und erzeugt keine neuen. Die DH-Daten liegen in `data/world/`, sind also in den Backups. **Xaero's Maps: Multiplayer+** (braucht *Kotlin for Forge* und *YACL*) speichert erkundete Kartenteile in `data/world/xmmp/` und verteilt sie beim Joinen; Wegpunkte bleiben lokal bei den Spielern. Höhlen werden bewusst nicht synchronisiert (`syncCaves = false` in `pack/overrides/server/config/xmmp-server.toml`), sonst schaltet die Mod die Höhlen-Ebenen der Weltkarte ab. Außerdem neu: **GraveStone Mod** (Abschnitt 6.3), und **Claims sind offener**: Türen, Netherportale, Betten und Werkbänke sind für alle frei, Kisten bleiben geschützt (Abschnitt 6.1). Dafür bringt das Pack die OPAC-Server-Config (`pack/overrides/server/config/`) und die Standard-Spielerconfig (`pack/overrides/server/world/serverconfig/`) jetzt mit, sie überschreiben die Dateien auf dem Server. *Xaero's Minimap* und *World Map* sind aktualisiert (26.6.0 / 1.47.0), mit den alten Versionen konnte Multiplayer+ keine Karte herunterladen. **Neue Mods**: Alle Spieler müssen die Client-ZIP 1.2.0 neu importieren. VPS und Ports bleiben, wie sie sind.

v1.2.0 enthält alles aus v1.1.1. Läuft der Server noch mit v1.1.0, Abschnitt 8.2 überspringen und nur dessen Schritt 1 vorher erledigen (getragener Block in einer Spielerdatei, alte `playerdata`-Sicherung wegräumen).

1. **Update** (`/opt/createa-colony`):
   ```bash
   cd /opt/createa-colony
   git status                                  # muss sauber sein
   git fetch --tags origin
   git checkout refs/tags/v1.2.0
   scripts/deploy.sh v1.2.0                    # sichert die Welt, baut das Pack, startet neu
   docker compose logs -f mc                   # warten bis "Done (...)"
   ```
2. **Prüfen:**
   ```bash
   docker compose logs mc | grep -i -E 'distant|xmmp' | head   # beide Mods geladen, keine Exceptions
   grep syncCaves data/config/xmmp-server.toml                 # syncCaves = false
   ls data/config/xmmp-server.toml.bak 2>/dev/null             # darf es nicht geben (sonst Config verworfen)
   grep -c 'break\$gravestone' data/config/openpartiesandclaims-server.toml   # 1 (Türen, Portale, Gräber frei)
   ls data/config/openpartiesandclaims-server-*.bak 2>/dev/null   # neue .bak = Config wurde korrigiert, melden
   ls data/mods | grep -i xaero                                # worldmap 1.47.0, minimap 26.6.0, xmmp 1.2.4
   grep -c 'gravestone:\*' data/config/carryon-common.toml     # 1
   ```
   Im Spiel (mit Client 1.2.0, DH-Rendering an): Im F3-Bildschirm steht bei Distant Horizons nicht mehr „Server Does Not Support DH“. Ein Stück laufen, dann an einem zweiten PC joinen: Der Weg ist auf der Karte. Im Claim eines anderen Spielers (nicht in seiner Party): Tür und Netherportal gehen, Kiste und Abbauen nicht. Sterben: Ein Grab steht da, und Abbauen gibt alles zurück, auch im Claim eines anderen.
3. **Optional vorgenerieren** (nachts), damit DH mehr hat, woraus es LODs bauen kann:
   ```bash
   docker compose exec mc rcon-cli chunky radius 2000
   docker compose exec mc rcon-cli chunky start
   docker compose exec mc rcon-cli chunky progress
   ```
   Pause mit `chunky pause`, weiter mit `chunky continue`. Welt und Backups wachsen dadurch deutlich. Auf der Karte erscheinen Gebiete trotzdem erst, wenn jemand dort war.
4. **Zu viel CPU:** `docker compose exec mc rcon-cli spark profiler start --timeout 120` (Abschnitt 6). Ist DH die Ursache, in `pack/overrides/common/config/DistantHorizons.toml` `playerBandwidthLimit` oder `maxSyncOnLoadRequestDistance` senken (neues Release). Notfalls DH in `pack/sides.json` wieder auf `client` stellen.
5. **Rollback:** `scripts/deploy.sh v1.1.1` (die Welt bleibt; `data/world/xmmp/` und die DH-Datenbank bleiben ungenutzt liegen). Die OPAC-Dateien in `data/config/` und `data/world/serverconfig/` behalten den Stand von 1.2.0, Türen und Portale bleiben also frei.

### 8.4 Checkliste: Update auf v1.2.1

v1.2.1 ändert nur den Client: Im Client-Pack liegt `Profil-Update.cmd` (übernimmt Welten, Karten und Einstellungen aus dem alten CurseForge-Profil, siehe Spieler-Anleitung Abschnitt 9) sowie `Profil-Update-Referenz.json` und `servers.dat`. Die Referenz erzeugt `build_pack.py` aus den Release-Tags: Prüfsummen der Pack-Configs und die Tastenbelegung jeder Version. Daran erkennt das Skript, was ein Spieler selbst geändert hat. Ohne Tags (flacher Clone) kennt sie nur die aktuelle Version, deshalb holen die Workflows mit `fetch-depth: 0`. Lokal vor dem Bauen: `git fetch --tags`. `servers.dat` trägt `serverAddress` aus `pack.json` als Server ein. **Mods und Server-Configs sind unverändert**, das Server-Paket unterscheidet sich nur in der Versionsnummer. Server 1.2.0 und Client 1.2.1 passen zusammen, ein Server-Update ist nicht nötig.

Wer den Server trotzdem auf den Stand bringen will: wie in Abschnitt 8.3, Schritt 1, mit `v1.2.1`. Der Server startet dabei einmal neu. **Rollback:** `scripts/deploy.sh v1.2.0`.

### 8.5 Checkliste: Update auf v1.3.0

v1.3.0 bringt die Sozialstunden mit Stempeluhr und XP-Tausch (Abschnitt 6.4), `/trigger hilfe`, den Spielerkopf bei PvP-Tod, ein einheitliches Blei (Abschnitt 6.5), den TMM-Wächter (Abschnitt 6.6, optional) und Performance-Änderungen (Abschnitt 6.7: Lithium und ServerCore nur auf dem Server, asynchrones Speichern, Distant Horizons gebremst). Dazu das Profil-Update-Skript aus v1.2.1. **Die Mods der Spieler sind unverändert**, Client 1.2.x kann weiter verbinden. VPS und Ports bleiben, wie sie sind.

1. **Update** (`/opt/createa-colony`):
   ```bash
   cd /opt/createa-colony
   git status                                  # muss sauber sein
   git fetch --tags origin
   git checkout refs/tags/v1.3.0
   scripts/deploy.sh v1.3.0                    # sichert die Welt, baut das Pack, startet neu
   docker compose logs -f mc                   # warten bis "Done (...)"
   ```
   `docker-compose.yml` hat sich geändert (`SYNC_CHUNK_WRITES`, neuer Dienst `tmm-waechter`), `deploy.sh` übernimmt das.
2. **Prüfen:**
   ```bash
   docker compose exec mc rcon-cli datapack list enabled        # file/createa-statistik und file/createa-blei
   docker compose exec mc rcon-cli function createa:sozial/laden    # "Running function ..." statt "Unknown function"
   docker compose exec mc rcon-cli servercore status            # ServerCore läuft
   docker compose logs mc | grep -c "Lithium"                   # > 0
   grep sync-chunk-writes data/server.properties                # sync-chunk-writes=false
   ```
   Kommt bei `function` „Unknown function“, hat das Update die Datenpakete in der bestehenden Welt nicht ersetzt. Dann `pack/overrides/server/world/datapacks/createa-statistik` und `createa-blei` nach `data/world/datapacks/` kopieren und `docker compose exec mc rcon-cli reload`.
3. **Dorfbereich ausmessen** und setzen (Abschnitt 6.4). Bis dahin gilt der Platzhalter ±80 Blöcke um den Spawn.
4. **Im Spiel:** `/trigger hilfe` zeigt die Übersicht. Im Dorf `/trigger dienst`: Die grüne Bossbar erscheint, nochmal `/trigger dienst` stempelt aus. Test für den XP-Tausch: `rcon-cli scoreboard players add NAME cs_sozial 36000` (30 min), dann `/trigger xp set 10`.
5. **Vorgenerieren** über Nacht (Abschnitt 6.7).
6. **TMM-Wächter** nur, wenn Token und Verknüpfung da sind (Abschnitt 6.6). Ohne `tmm` in `COMPOSE_PROFILES` startet er nicht.
7. **Rollback:** `scripts/deploy.sh v1.2.1` (die Welt bleibt). Die Datenpakete bleiben dann in der Welt liegen. Blei-Umleitung abschalten: `rcon-cli datapack disable "file/createa-blei"`.

### 8.6 Checkliste: Update auf v1.3.1

v1.3.1 ändert nur den TMM-Wächter: Verknüpfte Spieler bekommen ihre offenen Issues eine Minute nach dem Einloggen und dann stündlich in den Chat (Abschnitt 6.6, `TMM_ERINNERUNG`). **Mods, Datenpakete und Configs sind unverändert**, das Pack unterscheidet sich nur in der Versionsnummer. Client 1.2.x und 1.3.0 verbinden weiter.

1. **Update:** wie in Abschnitt 8.5, Schritt 1, mit `v1.3.1`. Der Server startet dabei einmal kurz neu.
2. **TMM-Wächter einschalten** (Abschnitt 6.6): Token in `.env`, `tmm` in `COMPOSE_PROFILES`, erst `TMM_MODUS=protokoll`, dann:
   ```bash
   docker compose up -d tmm-waechter
   docker compose logs -f tmm-waechter    # "N offene Issues bei M Verknuepfungen, ..."
   ```
3. **Rollback:** `scripts/deploy.sh v1.3.0`.

### 8.7 Checkliste: Update auf v1.3.2

v1.3.2 repariert den TMM-Wächter: Minecraft nimmt als Bann-Grund höchstens 256 Zeichen, die Gründe von v1.3.1 waren länger, daher scheiterte jeder Bann („Chat message was too long“). Der Wächter merkte die Spieler trotzdem in `tmm/gebannt.json`. Jetzt ist der Grund kürzer (Projekt#Nummer, Titel gekürzt, Link) und gemerkt wird nur ein Bann, der geklappt hat. Einen falsch gemerkten Spieler bannt der nächste Lauf richtig, von Hand ist nichts zu tun. **Mods, Datenpakete und Configs sind unverändert.**

1. **Update:** wie in Abschnitt 8.5, Schritt 1, mit `v1.3.2`. Der Server startet einmal kurz neu. Den Wächter startet `deploy.sh` **nicht** neu (seine Einstellungen sind gleich), daher danach: `docker compose restart tmm-waechter`.
2. **Prüfen:** `docker compose logs --tail 20 tmm-waechter` zeigt „bannen NAME (...): Banned NAME: ...“, `docker compose exec mc rcon-cli banlist players` die Banns.
3. **Rollback:** `scripts/deploy.sh v1.3.1`.

### 8.8 Checkliste: Update auf v1.4.0

v1.4.0 bringt *Sorted* (Kisten sortieren, nur Client), ein neues End (Abschnitt 6.8, nur Server) und *Create: Going Nuclear* 0.612 mit der neuen Pflicht-Bibliothek *Isotope Lib*. **Neue Mods auf beiden Seiten:** Alle Spieler müssen die Client-ZIP 1.4.0 importieren, Client 1.3.x kommt nicht mehr auf den Server. VPS und Ports bleiben, wie sie sind.

1. **End prüfen** (Abschnitt 6.8): `ls data/world/DIM1/region 2>/dev/null | wc -l`.
2. **Update:** wie in Abschnitt 8.5, Schritt 1, mit `v1.4.0`. Den TMM-Wächter danach mit `docker compose restart tmm-waechter` neu starten, falls er läuft.
3. **Prüfen:**
   ```bash
   docker compose logs mc | grep -iE "nullscape|isotope|goingnuclear" | head     # Mods geladen
   docker compose exec mc rcon-cli datapack list enabled                         # file/createa-blei weiter dabei
   ls data/config/goingnuclear-common.toml.bak* 2>/dev/null                      # leer: Config passt zur neuen Version
   ```
   Im Spiel: ins End gehen (oder `rcon-cli execute in minecraft:the_end run tp NAME 0 80 300`). Hinter der Hauptinsel sieht das Gelände anders aus als in Vanilla.
4. **Rollback:** `scripts/deploy.sh v1.3.2`. Achtung: Was in v1.4.0 im End generiert wurde, bleibt Nullscape-Gelände. Neue Going-Nuclear-Blöcke (Control Desk, Anzeigen …) verschwinden beim Rollback aus der Welt.

### 8.9 Checkliste: Update auf v1.4.1

v1.4.1 bringt das Datenpaket *Gepanzerte Elytra* (Abschnitt 6.9, nur Server) und im Client-Paket ein Profilbild mit Versionsnummer. **Die Mods sind unverändert**, Spieler mit Client 1.4.0 können weiter verbinden. Wer noch auf v1.3.2 ist, geht direkt auf v1.4.1 und arbeitet dabei die Checkliste 8.8 ab (mit `v1.4.1` statt `v1.4.0`).

1. **Update:** `scripts/deploy.sh v1.4.1`, danach `docker compose restart tmm-waechter`.
2. **Prüfen:** `docker compose exec mc rcon-cli datapack list enabled` nennt `file/createa-elytra` (neben `createa-statistik` und `createa-blei`). Fehlt es, wie in 8.5 beschrieben nach `data/world/datapacks/` kopieren und `rcon-cli reload`.
3. **Rollback:** `scripts/deploy.sh v1.4.0`, dann `rcon-cli datapack disable "file/createa-elytra"`. Schon gepanzerte Elytren behalten ihre Rüstung, lassen sich aber nicht mehr trennen.

## 9. Backups

- Automatisch alle `BACKUP_INTERVAL` (Standard 6 h) nach `/opt/createa-colony/backups/` als `.tgz`, `BACKUP_KEEP_DAYS` Tage lang. Wenn niemand online ist, pausiert der Backup-Container.
- Sofort: `scripts/backup-now.sh`
- Am besten zusätzlich den Ordner `backups/` auf eine andere Maschine kopieren, z. B. per nächtlichem `rsync`.
- **Backups prüfen:** `docker compose logs backup | grep -iE 'failed|error'` muss leer bleiben, und `ls -lt backups | head -3` muss frische Dateien zeigen. Der Backup-Container meldet Fehler nur im Log. `deploy.sh` prüft das ab v1.1.1 selbst und sichert notfalls direkt.
- **„tar: … Permission denied“ / „Backup failed“:** Im Weltordner liegt eine Datei, die der Backup-Container nicht lesen darf. Bekannter Fall: die Sicherungskopie von `carryon-clear` aus v1.0.2 in `data/world/playerdata/`. Weg damit (einmalig, braucht `sudo`):
  ```bash
  sudo mv data/world/playerdata/*.vor-carryon-clear-* backups/
  docker compose exec -T backup backup now   # jetzt ohne "Backup failed"
  ```

**Wiederherstellen:**

```bash
cd /opt/createa-colony
ls -lt backups | head                     # gewünschtes Backup aussuchen
docker compose stop mc
mkdir -p /tmp/restore && tar -xzf backups/<DATEI>.tgz -C /tmp/restore
ls /tmp/restore                           # enthält u. a. den Ordner world
mv data/world data/world.kaputt-$(date +%F)
mv /tmp/restore/world data/world
docker compose up -d mc
```

## 10. Umzug auf einen anderen Server

```bash
# alter Server
cd /opt/createa-colony && docker compose down
tar -czf ~/createa-colony-umzug.tgz data .env backups
# neuer Server: Docker installieren (Schritt 1), dann
git clone https://github.com/M-0-K/createa-colony-server.git /opt/createa-colony
tar -xzf ~/createa-colony-umzug.tgz -C /opt/createa-colony
cd /opt/createa-colony && scripts/deploy.sh
```

Mit VPS-Weiterleitung muss sonst nichts geändert werden, denn der neue Server verbindet sich selbst zum VPS. Bei Variante Portfreigabe: Router-Freigabe umstellen; der DDNS-Container trägt die neue IP ein.

## Was läuft da eigentlich?

| Container | Image | Aufgabe |
|---|---|---|
| `createa-colony-mc` | `itzg/minecraft-server:java21` | NeoForge-Server. Lädt die Mods aus dem Manifest in `dist/server.zip` von CurseForge. Welt und Configs liegen in `./data`. |
| `createa-colony-backup` | `itzg/mc-backup` | Backups über RCON (speichert vorher die Welt) |
| `createa-colony-frpc` | `fatedier/frpc` | Verbindung zum VPS, reicht Spieler-Verbindungen an `mc` weiter (nur mit `COMPOSE_PROFILES=relay`) |
| `createa-colony-frps` (auf dem VPS) | `fatedier/frps` | Nimmt auf dem VPS Port 25565/TCP und 24454/UDP (Sprachchat) an (Ordner `relay/vps`) |
| `createa-colony-tmm-waechter` | `python:3.13-alpine` | Bannt verknüpfte TMM-Mitglieder mit überfälligen GitLab-Issues und entbannt sie danach (nur mit Profil `tmm`, Abschnitt 6.6) |
| `createa-colony-ddns` | `favonia/cloudflare-ddns` | Nur Variante Portfreigabe: hält `mc.<domain>` auf der aktuellen öffentlichen IP (`COMPOSE_PROFILES=ddns`) |

Welche Mods auf dem Server landen, bestimmt allein das Server-Paket. Client-Mods (Sodium, Iris, Distant Horizons usw.) fehlen dort absichtlich, siehe [`pack/sides.json`](https://github.com/M-0-K/createa-colony-server/blob/main/pack/sides.json).
