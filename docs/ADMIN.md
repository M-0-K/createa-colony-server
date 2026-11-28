---
layout: default
title: Admin-Anleitung
---

# Admin-Anleitung: Server einrichten und betreiben

Diese Anleitung ist für die Person, die den Minecraft-Server als Docker-Container auf dem Ziel-Server (Ubuntu) einrichtet und betreibt. Der Container läuft unabhängig von anderen Containern auf der Maschine: eigenes Compose-Projekt `createa-colony`, eigenes Netz, nach außen nur Port 25565/TCP.

**Kurzfassung:** Docker installieren → Repo nach `/opt/createa-colony` klonen → `.env` ausfüllen → Weiterleitung auf dem VPS einrichten (Abschnitt 4) → Cloudflare-A-Record `mc` → VPS → `scripts/deploy.sh` → `docker compose logs -f mc` bis `Done`.

**So kommen die Spieler rein:** Der Heim-Server hat keine öffentliche IPv4 (DS-Lite/CGNAT), deshalb ist keine Portfreigabe möglich. Ein VPS mit öffentlicher IP nimmt die Minecraft-Verbindungen an (Container `frps`). Der Heim-Server baut von innen eine verschlüsselte Verbindung zum VPS auf (Container `frpc`, wie cloudflared beim Tunnel). `mc.mtm-elcetric.uk` zeigt per A-Record (graue Wolke) auf den VPS.

```
Spieler ──TCP 25565──▶ VPS (frps) ◀══ TLS, Port 7000, vom Heim-Server aufgebaut ══ frpc ──▶ Minecraft-Container
```

---

## Aktueller Stand (2026-11-28): in Betrieb

| Teil | Stand |
|---|---|
| **VPS (Weiterleitung)** | ✅ eingerichtet: Strato-VPS `31.70.105.70`, Ubuntu 26.04. frps läuft als Container `createa-colony-frps` in `/opt/createa-colony-relay` (Abschnitt 4.1). ufw erlaubt `7000/tcp` und `25565/tcp`. Der MQTT-Broker (`vps-broker-mosquitto-1`, Port 8883) läuft unverändert daneben. |
| **Geheimnis `FRP_TOKEN`** | liegt nur auf dem VPS in `/opt/createa-colony-relay/.env`. Für den Heim-Server auslesen: `ssh root@31.70.105.70 'grep ^FRP_TOKEN= /opt/createa-colony-relay/.env'` und die Zeile in die `.env` des Minecraft-Servers übernehmen. |
| **Weiterleitung getestet** | ✅ Ein Test-Server (gleiches Pack, v1.0.1) hat sich per frpc zum VPS verbunden und war über `31.70.105.70:25565` von außen erreichbar. |
| **Client-Pack** | ✅ getestet: Release-ZIP in CurseForge importiert und auf dem Test-Server gespielt |
| **DNS `mc.mtm-elcetric.uk`** | ✅ A-Record `mc` → `31.70.105.70` (graue Wolke) |
| **Minecraft-Server** | ✅ läuft auf dem Server-PC (Pack v1.0.1), per frpc mit dem VPS verbunden. Von außen erreichbar über `mc.mtm-elcetric.uk` und `31.70.105.70` (geprüft 2026-11-28). Whitelist/OPs auf dem Server-PC pflegen (Abschnitt 6), nicht auf dem VPS. |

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
| `MC_MOTD`, `MC_DIFFICULTY` | Text in der Serverliste, Schwierigkeit (`peaceful`/`easy`/`normal`/`hard`) |
| `MC_VIEW_DISTANCE`, `MC_SIMULATION_DISTANCE` | Sicht- und Simulationsweite in Chunks (10 / 8); kleiner = weniger Last |
| `BACKUP_INTERVAL`, `BACKUP_KEEP_DAYS` | Backup alle `6h`, aufbewahren `7` Tage |

`.env` steht in `.gitignore` und darf **nie** ins Repo (das Repo ist öffentlich).

## 4. Netzwerk: Weiterleitung über den VPS

### 4.1 VPS vorbereiten (einmalig)

Auf dem VPS laufen evtl. schon andere Dienste (z. B. ein MQTT-Broker). frps braucht nur zwei freie TCP-Ports und stört sonst nichts. Erst nachsehen:

```bash
ssh <benutzer>@<vps>
docker compose version                      # Docker da? Sonst wie in Abschnitt 1 installieren
sudo ss -tlnp | grep -E ':(7000|25565)\b'   # muss leer sein, sonst andere Ports in .env wählen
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
```

### 4.2 Heim-Server verbinden

In der `.env` des Minecraft-Servers `COMPOSE_PROFILES=relay`, `FRP_SERVER=<VPS-IP>` und `FRP_TOKEN` setzen. `scripts/deploy.sh` startet dann den Container `createa-colony-frpc` mit. Prüfen:

```bash
docker compose logs relay | tail -3         # "login to server success" und "start proxy success"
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

Ohne VPS, wenn der Anschluss eine öffentliche IPv4 hat: `COMPOSE_PROFILES=ddns`, `CLOUDFLARE_API_TOKEN` setzen, im Router TCP 25565 auf den Server freigeben (Fritz!Box: *Internet → Freigaben → Portfreigabe*). Der DDNS-Container hält dann `mc.<domain>` (graue Wolke) auf der aktuellen Heim-IP.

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
| Welt vorab generieren (weniger Lag beim Erkunden) | `docker compose exec mc rcon-cli chunky radius 3000` und `chunky start` (läuft im Hintergrund, Status: `chunky progress`) |
| Ressourcen | `docker stats createa-colony-mc` |

Whitelist und OPs aus `.env` werden bei jedem Start gesetzt. Was du per Befehl hinzufügst, bleibt ebenfalls erhalten.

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

## 8. Updates

Neue Pack-Versionen erscheinen als **Release-Tag** (`v1.0.1` …) im Repo; die Spieler laden dazu die passende Client-ZIP.

```bash
cd /opt/createa-colony
scripts/backup-now.sh         # Sicherheit vor dem Update
scripts/deploy.sh             # neuestes Tag
docker compose logs -f mc
```

Ein bestimmtes Tag oder **Rollback** auf das vorige:

```bash
git tag -l 'v*' --sort=-v:refname   # vorhandene Versionen
scripts/deploy.sh v1.0.0
```

Nach einem Wechsel der Pack-Version ersetzt der Container beim Start die Mods passend zum neuen Server-Paket. Dafür sorgt `CF_FORCE_SYNCHRONIZE: "true"` in `docker-compose.yml`, nicht entfernen: Ohne die Einstellung meldet das Image „already installed“ und behält die alten Mods. Die Welt bleibt. Wurden Mods entfernt, verschwinden deren Blöcke aus der Welt. Deshalb vorher das Backup.

Die Docker-Images (`itzg/minecraft-server:java21` usw.) aktualisiert `deploy.sh` mit `docker compose pull`.

## 9. Backups

- Automatisch alle `BACKUP_INTERVAL` (Standard 6 h) nach `/opt/createa-colony/backups/` als `.tgz`, `BACKUP_KEEP_DAYS` Tage lang. Wenn niemand online ist, pausiert der Backup-Container.
- Sofort: `scripts/backup-now.sh`
- Am besten zusätzlich den Ordner `backups/` auf eine andere Maschine kopieren, z. B. per nächtlichem `rsync`.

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
| `createa-colony-frps` (auf dem VPS) | `fatedier/frps` | Nimmt auf dem VPS Port 25565 an (Ordner `relay/vps`) |
| `createa-colony-ddns` | `favonia/cloudflare-ddns` | Nur Variante Portfreigabe: hält `mc.<domain>` auf der aktuellen öffentlichen IP (`COMPOSE_PROFILES=ddns`) |

Welche Mods auf dem Server landen, bestimmt allein das Server-Paket. Client-Mods (Sodium, Iris, Distant Horizons usw.) fehlen dort absichtlich, siehe [`pack/sides.json`](https://github.com/M-0-K/createa-colony-server/blob/main/pack/sides.json).
