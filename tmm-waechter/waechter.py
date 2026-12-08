#!/usr/bin/env python3
"""TMM-Waechter: bannt Spieler mit ueberfaelligen TMM-Issues, bis die Issues geschlossen sind,
und schickt verknuepften Spielern im Spiel regelmaessig ihre offenen Issues.

Alle TMM_INTERVALL Sekunden:
1. Fuer jeden verknuepften GitLab-Namen die offenen Issues der Gruppe TMM_GITLAB_GRUPPE
   (mit Untergruppen) holen, die ihm zugewiesen sind.
2. Wer mindestens ein ueberfaelliges Issue hat (faellig vor heute), wird per RCON gebannt
   (Grund nennt das Issue). Wer keins mehr hat, wird entbannt - aber nur, wenn der Waechter
   den Bann selbst gesetzt hat. Banns von Admins (Regelverstoesse) fasst er nie an.
Jede Minute: verknuepfte Spieler, die online sind, bekommen ihre offenen Issues in den Chat,
etwa eine Minute nach dem Einloggen und danach alle TMM_ERINNERUNG Sekunden.

Konfiguration ueber Umgebungsvariablen (docker-compose.yml, .env):
  TMM_GITLAB_URL      https://git.hs-mittweida.de
  TMM_GITLAB_TOKEN    Token mit read_api (Pflicht; ohne Token wartet der Waechter nur)
  TMM_GITLAB_GRUPPE   tmm-racedeveloping
  TMM_IGNORIER_LABELS Komma-Liste: Issues mit einem dieser Labels zaehlen nicht (leer = alle zaehlen)
  TMM_INTERVALL       Sekunden zwischen zwei GitLab-Abfragen (900)
  TMM_ERINNERUNG      Sekunden zwischen zwei Issue-Listen im Chat (3600, 0 = aus)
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
ERINNERUNG = int(E("TMM_ERINNERUNG", "3600"))
TAKT = 60          # Sekunden: so oft wird geschaut, wer online ist
ERST_NACH = 60     # Sekunden nach dem Einloggen bis zur ersten Issue-Liste
MAX_ZEILEN = 8     # Issues pro Liste im Chat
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
def offene_issues(gitlab_name):
    """Offene Issues der Gruppe (mit Untergruppen), die gitlab_name zugewiesen sind.

    Issues mit einem Label aus TMM_IGNORIER_LABELS zaehlen nicht."""
    issues, seite = [], "1"
    gruppe = urllib.parse.quote(GRUPPE, safe="")
    name = urllib.parse.quote(gitlab_name, safe="")
    while seite:
        url = (f"{GITLAB}/api/v4/groups/{gruppe}/issues?state=opened&scope=all"
               f"&assignee_username={name}&include_subgroups=true&per_page=100&page={seite}")
        req = urllib.request.Request(url, headers={"PRIVATE-TOKEN": TOKEN})
        with urllib.request.urlopen(req, timeout=60) as r:
            issues += json.load(r)
            seite = r.headers.get("X-Next-Page", "")
    return [i for i in issues if not IGNORIER & {l.lower() for l in i.get("labels", [])}]


def ueberfaellig(issue, heute=None):
    heute = heute or dt.date.today().isoformat()
    return bool(issue.get("due_date")) and issue["due_date"] < heute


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
        self.s = socket.create_connection((RCON_HOST, RCON_PORT), timeout=60)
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
GRUND_MAX = 256  # Minecraft nimmt beim ban hoechstens 256 Zeichen Grund ("Chat message was too long")


def grund(liste):
    """Bann-Grund, hoechstens GRUND_MAX Zeichen; gekuerzt wird zuerst der Titel."""
    i = liste[0]
    faellig = dt.date.fromisoformat(i["due_date"]).strftime("%d.%m.")
    # nur Projekt und Nummer, der volle Gruppenpfad steht im Link
    ref = (i.get("references", {}).get("full") or f"#{i['iid']}").rsplit("/", 1)[-1]
    weitere = f" +{len(liste) - 1} weitere" if len(liste) > 1 else ""
    vorne = f"TMM-Issue überfällig: {ref} "
    hinten = f" (fällig {faellig}){weitere}. Bann endet automatisch, wenn erledigt."
    link = " " + i["web_url"]
    if len(vorne) + len(hinten) + len(link) + 10 > GRUND_MAX:
        link = ""  # extrem langer Link: lieber ohne
    platz = GRUND_MAX - len(vorne) - len(hinten) - len(link)
    titel = i["title"] if len(i["title"]) <= platz else i["title"][:max(platz - 3, 0)].rstrip() + "..."
    return (vorne + titel + hinten + link)[:GRUND_MAX]


def lauf():
    """GitLab abfragen, bannen/entbannen. Gibt {mc-name klein: [offene Issues]} zurueck."""
    zuordnung = verknuepfung()
    offen = {}  # MC-Name (klein) -> offene Issues, ohne doppelte
    namen = {}  # MC-Name (klein) -> MC-Name wie in der Verknuepfung
    for gl, mc in zuordnung.items():
        liste = offen.setdefault(mc.lower(), [])
        namen[mc.lower()] = mc
        bekannt = {i["id"] for i in liste}
        liste += [i for i in offene_issues(gl) if i["id"] not in bekannt]
    heute = dt.date.today().isoformat()
    soll = {}  # MC-Name -> Liste ueberfaelliger Issues
    for schluessel, liste in offen.items():
        faellig = [i for i in liste if ueberfaellig(i, heute)]
        if faellig:
            soll[namen[schluessel]] = faellig
    log(f"{sum(len(l) for l in offen.values())} offene Issues bei {len(zuordnung)} Verknuepfungen, "
        f"{len(soll)} Spieler ueberfaellig: {', '.join(sorted(soll)) or '-'}")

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
            antwort = rcon.befehl(f"ban {mc} {grund(liste)}").strip()
            if not antwort.startswith("Banned"):
                # nicht als gebannt merken, naechster Lauf versucht es erneut
                log(f"FEHLER bannen {mc} ({', '.join(refs)}): {antwort}")
                continue
            log(f"bannen {mc} ({', '.join(refs)}): {antwort}")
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
    return offen


# --- Issue-Liste im Chat ------------------------------------------------------------------
def online(rcon):
    """Spieler, die online sind: {name klein: name}. Antwort von "list":
    "There are 2 of a max of 20 players online: Anna, Bob" """
    text = rcon.befehl("list")
    teil = text.split(":", 1)[1] if ":" in text else ""
    return {n.lower(): n for n in (t.strip() for t in teil.split(",")) if MC_NAME.match(n)}


def tellraw(rcon, name, teile):
    # RCON nimmt hoechstens 1446 Bytes pro Befehl; die Zeilen sind dafuer gekuerzt
    befehl = f"tellraw {name} " + json.dumps(["", *teile], ensure_ascii=False)
    if len(befehl.encode("utf-8")) > 1400:
        befehl = f"tellraw {name} " + json.dumps(["", *teile[:2]], ensure_ascii=False)
    rcon.befehl(befehl)


def issue_zeile(i, heute):
    # Projekt und Nummer (z. B. hub-core#45), der volle Pfad steht im Tooltip
    ref = (i.get("references", {}).get("full") or f"#{i['iid']}").rsplit("/", 1)[-1]
    titel = i["title"] if len(i["title"]) <= 40 else i["title"][:37] + "..."
    teile = [{"text": " • ", "color": "dark_gray"},
             {"text": ref, "color": "aqua", "underlined": True,
              "clickEvent": {"action": "open_url", "value": i["web_url"]},
              "hoverEvent": {"action": "show_text",
                             "contents": (i.get("references", {}).get("full") or ref) + " öffnen"}},
             {"text": " " + titel, "color": "white"}]
    if i.get("due_date"):
        tag = dt.date.fromisoformat(i["due_date"])
        rest = (tag - dt.date.fromisoformat(heute)).days
        if rest < 0:
            text, farbe = f" überfällig seit {tag:%d.%m.}", "red"
        elif rest == 0:
            text, farbe = " fällig heute", "gold"
        else:
            text, farbe = f" fällig {tag:%d.%m.}", "yellow" if rest <= 3 else "gray"
        teile.append({"text": text, "color": farbe})
    return teile


def issues_senden(rcon, name, liste):
    heute = dt.date.today().isoformat()
    # ueberfaellige zuerst, dann nach Faelligkeit, Issues ohne Datum zum Schluss
    liste = sorted(liste, key=lambda i: (i.get("due_date") or "9999-12-31", i.get("iid", 0)))
    n = len(liste)
    tellraw(rcon, name, [{"text": f"— Deine offenen TMM-Issues ({n}) —", "color": "gold", "bold": True}])
    for i in liste[:MAX_ZEILEN]:
        tellraw(rcon, name, issue_zeile(i, heute))
    if n > MAX_ZEILEN:
        tellraw(rcon, name, [{"text": f" … und {n - MAX_ZEILEN} weitere: ", "color": "gray"},
                             {"text": "alle in GitLab", "color": "aqua", "underlined": True,
                              # das Dashboard zeigt ab Werk die Issues, die einem selbst zugewiesen sind
                              "clickEvent": {"action": "open_url", "value": f"{GITLAB}/dashboard/issues"}}])
    if any(ueberfaellig(i, heute) for i in liste):
        tellraw(rcon, name, [{"text": " Überfällige Issues bedeuten Bann (Regel 6).", "color": "red"}])


def erinnern(offen, letzte, jetzt, alle=False):
    """Schickt online-Spielern mit offenen Issues ihre Liste.

    letzte: {name klein: Zeitpunkt der letzten Liste}; wer offline ist, faellt heraus und
    bekommt nach dem naechsten Einloggen nach ERST_NACH Sekunden wieder eine Liste."""
    rcon = Rcon()
    try:
        da = online(rcon)
        for schluessel in [s for s in letzte if s not in da]:
            del letzte[schluessel]
        for schluessel, name in sorted(da.items()):
            liste = offen.get(schluessel)
            if not liste:
                continue
            if schluessel not in letzte:
                letzte[schluessel] = jetzt - ERINNERUNG + ERST_NACH
            if alle or jetzt - letzte[schluessel] >= ERINNERUNG:
                issues_senden(rcon, name, liste)
                letzte[schluessel] = jetzt
                log(f"Issue-Liste an {name} ({len(liste)} offen)")
    finally:
        rcon.schliessen()


def main():
    log(f"TMM-Waechter: Gruppe {GRUPPE} auf {GITLAB}, Modus {MODUS}, GitLab alle {INTERVALL} s, "
        f"Issue-Liste im Chat {'alle ' + str(ERINNERUNG) + ' s' if ERINNERUNG else 'aus'}")
    if MODUS not in ("bannen", "protokoll"):
        sys.exit(f"TMM_MODUS muss 'bannen' oder 'protokoll' sein, nicht '{MODUS}'")
    einmal = "--einmal" in sys.argv
    offen, letzte, naechste_abfrage = {}, {}, 0.0
    while True:
        jetzt = time.monotonic()
        if not TOKEN:
            if jetzt >= naechste_abfrage:
                log("TMM_GITLAB_TOKEN fehlt in .env - Waechter wartet")
                naechste_abfrage = jetzt + INTERVALL
        else:
            if jetzt >= naechste_abfrage:
                naechste_abfrage = jetzt + INTERVALL
                try:
                    offen = lauf()
                except Exception as fehler:  # naechster Lauf versucht es erneut
                    log(f"FEHLER: {type(fehler).__name__}: {fehler}")
                    if einmal:
                        raise
            if ERINNERUNG > 0:
                try:
                    erinnern(offen, letzte, jetzt, alle=einmal)
                except Exception as fehler:
                    log(f"FEHLER Issue-Liste: {type(fehler).__name__}: {fehler}")
                    if einmal:
                        raise
        if einmal:
            break
        time.sleep(TAKT)


if __name__ == "__main__":
    main()
