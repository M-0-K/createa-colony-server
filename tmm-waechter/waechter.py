#!/usr/bin/env python3
"""TMM-Waechter: bannt Spieler mit ueberfaelligen TMM-Issues, bis die Issues geschlossen sind.

Alle TMM_INTERVALL Sekunden:
1. Offene Issues der GitLab-Gruppe TMM_GITLAB_GRUPPE (mit Untergruppen) holen, deren
   Faelligkeitsdatum vor heute liegt (GitLab-Filter due_date=overdue).
2. Zustaendige (assignees) ueber die Verknuepfungsdatei einem Minecraft-Namen zuordnen.
3. Wer mindestens ein ueberfaelliges Issue hat, wird per RCON gebannt (Grund nennt das Issue).
   Wer keins mehr hat, wird entbannt - aber nur, wenn der Waechter den Bann selbst gesetzt hat.
   Banns von Admins (Regelverstoesse) fasst er nie an.

Konfiguration ueber Umgebungsvariablen (docker-compose.yml, .env):
  TMM_GITLAB_URL      https://git.hs-mittweida.de
  TMM_GITLAB_TOKEN    Token mit read_api (Pflicht; ohne Token wartet der Waechter nur)
  TMM_GITLAB_GRUPPE   tmm-racedeveloping
  TMM_IGNORIER_LABELS Komma-Liste: Issues mit einem dieser Labels zaehlen nicht (leer = alle zaehlen)
  TMM_INTERVALL       Sekunden zwischen zwei Laeufen (900)
  TMM_MODUS           bannen | protokoll  (protokoll = nur ins Log schreiben, nichts bannen)
  TMM_VERKNUEPFUNG    /tmm/verknuepfung.txt   Zeilen "gitlab-name = MC-Name", # Kommentar
  TMM_ZUSTAND         /tmm/gebannt.json       vom Waechter gesetzte Banns
  RCON_HOST, RCON_PORT, RCON_PASSWORD

Aufruf: python waechter.py            Dauerbetrieb
        python waechter.py --einmal   ein Lauf, dann Ende (zum Testen)
"""
import datetime as dt
import json
import os
import re
import socket
import struct
import sys
import time
import urllib.parse
import urllib.request

E = os.environ.get
GITLAB = E("TMM_GITLAB_URL", "https://git.hs-mittweida.de").rstrip("/")
TOKEN = E("TMM_GITLAB_TOKEN", "").strip()
GRUPPE = E("TMM_GITLAB_GRUPPE", "tmm-racedeveloping")
IGNORIER = {l.strip().lower() for l in E("TMM_IGNORIER_LABELS", "").split(",") if l.strip()}
INTERVALL = int(E("TMM_INTERVALL", "900"))
MODUS = E("TMM_MODUS", "bannen").strip().lower()
VERKNUEPFUNG = E("TMM_VERKNUEPFUNG", "/tmm/verknuepfung.txt")
ZUSTAND = E("TMM_ZUSTAND", "/tmm/gebannt.json")
RCON_HOST = E("RCON_HOST", "mc")
RCON_PORT = int(E("RCON_PORT", "25575"))
RCON_PASSWORD = E("RCON_PASSWORD", "")
MC_NAME = re.compile(r"^[A-Za-z0-9_]{3,16}$")


def log(*teile):
    print(dt.datetime.now().strftime("%Y-%m-%d %H:%M:%S"), *teile, flush=True)


# --- GitLab -------------------------------------------------------------------------------
def ueberfaellige_issues():
    """Alle offenen, ueberfaelligen Issues der Gruppe (mit Untergruppen)."""
    issues, seite = [], "1"
    gruppe = urllib.parse.quote(GRUPPE, safe="")
    while seite:
        url = (f"{GITLAB}/api/v4/groups/{gruppe}/issues?state=opened&scope=all"
               f"&due_date=overdue&include_subgroups=true&per_page=100&page={seite}")
        req = urllib.request.Request(url, headers={"PRIVATE-TOKEN": TOKEN})
        with urllib.request.urlopen(req, timeout=60) as r:
            issues += json.load(r)
            seite = r.headers.get("X-Next-Page", "")
    heute = dt.date.today().isoformat()
    # GitLab rechnet "overdue" in seiner Zeitzone; zur Sicherheit selbst pruefen: faellig < heute
    return [i for i in issues
            if i.get("due_date") and i["due_date"] < heute
            and not IGNORIER & {l.lower() for l in i.get("labels", [])}]


# --- Verknuepfung GitLab-Name -> MC-Name --------------------------------------------------
def verknuepfung():
    zuordnung = {}
    try:
        with open(VERKNUEPFUNG, encoding="utf-8") as f:
            for nr, zeile in enumerate(f, 1):
                zeile = zeile.split("#", 1)[0].strip()
                if not zeile:
                    continue
                if "=" not in zeile:
                    log(f"WARNUNG {VERKNUEPFUNG}:{nr}: erwartet 'gitlab-name = MC-Name'")
                    continue
                gl, mc = (t.strip() for t in zeile.split("=", 1))
                if not MC_NAME.match(mc):
                    log(f"WARNUNG {VERKNUEPFUNG}:{nr}: '{mc}' ist kein gueltiger MC-Name")
                    continue
                zuordnung[gl.lstrip("@").lower()] = mc
    except FileNotFoundError:
        log(f"WARNUNG {VERKNUEPFUNG} fehlt - niemand ist verknuepft")
    return zuordnung


# --- RCON (Minecraft-Protokoll, ohne Fremdpakete) -----------------------------------------
class Rcon:
    def __init__(self):
        self.s = socket.create_connection((RCON_HOST, RCON_PORT), timeout=15)
        if self._senden(3, RCON_PASSWORD)[0] == -1:
            raise RuntimeError("RCON: Passwort falsch")

    def _senden(self, typ, text):
        daten = text.encode("utf-8")
        self.s.sendall(struct.pack("<iii", len(daten) + 10, 1, typ) + daten + b"\0\0")
        laenge = struct.unpack("<i", self._lesen(4))[0]
        antwort = self._lesen(laenge)
        rid, _ = struct.unpack("<ii", antwort[:8])
        return rid, antwort[8:-2].decode("utf-8", "replace")

    def _lesen(self, n):
        puffer = b""
        while len(puffer) < n:
            teil = self.s.recv(n - len(puffer))
            if not teil:
                raise ConnectionError("RCON-Verbindung getrennt")
            puffer += teil
        return puffer

    def befehl(self, text):
        return self._senden(2, text)[1]

    def schliessen(self):
        self.s.close()


def gebannte(rcon):
    """Namen auf der Bannliste (klein geschrieben).

    Antwort: "There are 2 ban(s):" und je Bann eine Zeile "Name was banned by Quelle: Grund".
    """
    text = rcon.befehl("banlist players")
    return {n.lower() for n in re.findall(r"(?m)^\s*([A-Za-z0-9_]{3,16}) was banned by ", text)}


# --- Zustand ------------------------------------------------------------------------------
def zustand_laden():
    try:
        with open(ZUSTAND, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return {}


def zustand_speichern(z):
    tmp = ZUSTAND + ".neu"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(z, f, ensure_ascii=False, indent=2)
    os.replace(tmp, ZUSTAND)


# --- Ein Lauf -----------------------------------------------------------------------------
def grund(liste):
    i = liste[0]
    faellig = dt.date.fromisoformat(i["due_date"]).strftime("%d.%m.%Y")
    ref = i.get("references", {}).get("full") or f"#{i['iid']}"
    titel = i["title"] if len(i["title"]) <= 60 else i["title"][:57] + "..."
    text = f"TMM-Issue überfällig: {ref} {titel} (fällig {faellig})"
    if len(liste) > 1:
        text += f" und {len(liste) - 1} weitere"
    return text + ". Der Bann endet automatisch, sobald alles erledigt ist. " + i["web_url"]


def lauf():
    issues = ueberfaellige_issues()
    zuordnung = verknuepfung()
    soll = {}  # MC-Name -> Liste ueberfaelliger Issues
    for i in issues:
        for a in i.get("assignees", []):
            mc = zuordnung.get(a["username"].lower())
            if mc:
                soll.setdefault(mc, []).append(i)
    log(f"{len(issues)} ueberfaellige Issues, {len(zuordnung)} Verknuepfungen, "
        f"{len(soll)} Spieler betroffen: {', '.join(sorted(soll)) or '-'}")

    zustand = zustand_laden()  # MC-Name (klein) -> {"name", "seit", "issues"}
    rcon = Rcon()
    try:
        gesperrt = gebannte(rcon)
        for mc, liste in sorted(soll.items()):
            liste.sort(key=lambda i: i["due_date"])
            refs = [i.get("references", {}).get("full") or str(i["id"]) for i in liste]
            if mc.lower() in gesperrt and mc.lower() not in zustand:
                log(f"{mc}: schon von einem Admin gebannt - nichts zu tun")
                continue
            if mc.lower() in zustand and mc.lower() in gesperrt:
                zustand[mc.lower()]["issues"] = refs
                continue
            if MODUS != "bannen":
                log(f"[protokoll] wuerde bannen: {mc} ({', '.join(refs)})")
                continue
            antwort = rcon.befehl(f"ban {mc} {grund(liste)}")
            log(f"bannen {mc} ({', '.join(refs)}): {antwort.strip()}")
            zustand[mc.lower()] = {"name": mc, "seit": dt.datetime.now().isoformat(timespec="seconds"),
                                   "issues": refs}
        betroffen = {mc.lower() for mc in soll}
        for schluessel in sorted(set(zustand) - betroffen):
            name = zustand[schluessel]["name"]
            if MODUS != "bannen":
                log(f"[protokoll] wuerde entbannen: {name}")
                continue
            antwort = rcon.befehl(f"pardon {name}")
            log(f"entbannen {name} (nichts mehr ueberfaellig): {antwort.strip()}")
            del zustand[schluessel]
    finally:
        rcon.schliessen()
    if MODUS == "bannen":
        zustand_speichern(zustand)


def main():
    log(f"TMM-Waechter: Gruppe {GRUPPE} auf {GITLAB}, Modus {MODUS}, alle {INTERVALL} s")
    if MODUS not in ("bannen", "protokoll"):
        sys.exit(f"TMM_MODUS muss 'bannen' oder 'protokoll' sein, nicht '{MODUS}'")
    einmal = "--einmal" in sys.argv
    while True:
        if not TOKEN:
            log("TMM_GITLAB_TOKEN fehlt in .env - Waechter wartet")
        else:
            try:
                lauf()
            except Exception as fehler:  # naechster Lauf versucht es erneut
                log(f"FEHLER: {type(fehler).__name__}: {fehler}")
                if einmal:
                    raise
        if einmal:
            break
        time.sleep(INTERVALL)


if __name__ == "__main__":
    main()
