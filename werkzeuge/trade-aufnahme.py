"""trade-aufnahme: Nimmt den Bildschirm auf, solange in Sierra Chart eine Position offen ist.

Quelle:   Sierra Chart DTC-Server (nur 127.0.0.1, JSON), liest NUR Positionen, sendet nie Orders.
Aufnahme: gpu-screen-recorder (läuft unsichtbar, kein Fenster, keine Nachfrage).
Nur Python-Standardbibliothek, keine Zusatzpakete.

Einstellungen über Umgebungsvariablen (alle optional):
  SC_PORT=11099            DTC-Port in Sierra Chart
  ORDNER=~/Videos/Trades   Zielordner
  NACHLAUF=5               Sekunden, die nach "flat" noch weiter aufgenommen wird
  KONTEN=                  nur diese Konten (Komma-getrennt), leer = alle
  SIM_IGNORIEREN=0         1 = Sim-Konten (Sim1, Sim2 ...) nicht aufnehmen
  BILDSCHIRM=haupt         Monitor-Anschluss (z. B. DP-1) oder "haupt" = Hauptmonitor
  BILDRATE=30              Bilder pro Sekunde
  ZEIT_TRENNER=:           Zeichen zwischen Stunde und Minute im Dateinamen
  ORT=trading-pc           wo aufgenommen wird: trading-pc | backup-pc | beide
  RUECKFALL=0              1 = ist der Backup-PC aus oder nimmt nicht auf, nimmt dieser PC auf
  VORLAUF=0                1 = Backup-PC hält die letzten 30 s im Speicher und speichert sie beim Einstieg

Backup-PC (ORT=backup-pc oder beide): Dieser PC ruft ins Heimnetz (UDP-Broadcast, Port 47812),
ob gerade ein Trade offen ist und wie das Video heißen soll: sofort bei jeder Änderung, sonst
alle 10 Sekunden als Lebenszeichen (im Trade alle 2 Sekunden). Eine Nachricht ist ~150 Byte.
Der Backup-PC (Windows: windows/trade-aufnahme-empfaenger.ps1 mit OBS und der Elgato,
NixOS: werkzeuge/trade-aufnahme-empfaenger.py) startet und stoppt dann dort die Aufnahme
und meldet genauso oft zurück, ob er bereit ist und aufnimmt. Kommt keine Antwort, gibt es eine dringende Meldung
(mit RUECKFALL=1 nimmt dann dieser PC selbst auf).

Dateiname: Tag.Monat.Jahr_Stunde:Minute_Trade-Nr, z. B. 1.4.26_20:41_Trade-1.mp4
(Startzeit des Trades, Nummer zählt pro Tag ab 1).

Trade-Tagebuch: pro abgeschlossenem Trade eine Zeile JSON in ORDNER/trades.jsonl
(Symbol, Long/Short, Menge, Einstieg/Ausstieg mit Zeit, Dauer, Ticks, $, bester und
schlechtester Moment, Video-Pfad). Die Befehls-Notiz zeigt das im Tab "Trades".
Bleibt nur auf diesem PC (nicht im Config-Repo).
"""
import json
import os
import re
import shutil
import signal
import socket
import struct
import subprocess
import sys
import time

SC_PORT = int(os.environ.get("SC_PORT", "11099"))
ORDNER = os.path.expanduser(os.environ.get("ORDNER", "~/Videos/Trades"))
NACHLAUF = float(os.environ.get("NACHLAUF", "5"))
KONTEN = {k.strip() for k in os.environ.get("KONTEN", "").split(",") if k.strip()}
SIM_IGNORIEREN = os.environ.get("SIM_IGNORIEREN", "0") == "1"
BILDSCHIRM = os.environ.get("BILDSCHIRM", "haupt")
BILDRATE = int(os.environ.get("BILDRATE", "30"))
ZEIT_TRENNER = os.environ.get("ZEIT_TRENNER", ":")
ORT = os.environ.get("ORT", "trading-pc")
RUECKFALL = os.environ.get("RUECKFALL", "0") == "1"
VORLAUF = os.environ.get("VORLAUF", "0") == "1"
NETZ_PORT = 47812
ANTWORT_FRIST = 12.0   # so lange darf der Backup-PC zum Bestätigen des Starts brauchen
WEG_NACH = 35.0        # ohne Rückmeldung so lange gilt der Backup-PC als aus (er meldet sich alle 10 s)
WEG_IM_TRADE = 10.0    # während er aufnimmt, meldet er sich alle 2 s
ABFRAGE_ALLE = 2.0  # Sekunden zwischen vollständigen Positionsabfragen (Sicherheitsnetz)


def log(text):
    print(time.strftime("%H:%M:%S"), text, flush=True)


def melden(titel, text, dringend=False):
    log(f"{titel}: {text}")
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "Trade-Aufnahme", "-u", "critical" if dringend else "normal",
                        titel, text], check=False)


# ── Aufnahme mit gpu-screen-recorder (ohne Fenster, ohne Nachfrage) ─────────────
def bildschirm():
    """Anschluss des Aufnahme-Monitors (z. B. DP-1). Standard: Hauptmonitor laut KDE."""
    if BILDSCHIRM and BILDSCHIRM != "haupt":
        return BILDSCHIRM
    try:
        daten = json.loads(subprocess.run(["kscreen-doctor", "-j"], capture_output=True, text=True, timeout=10).stdout)
        aktiv = [o for o in daten.get("outputs", []) if o.get("enabled")]
        aktiv.sort(key=lambda o: o.get("priority") or 99)
        if aktiv:
            return aktiv[0]["name"]
    except (OSError, ValueError, subprocess.TimeoutExpired, KeyError):
        pass
    return "screen"


class Aufnahme:
    def __init__(self):
        self.prozess = None
        self.pfad = None

    def starten(self):
        if self.prozess and self.prozess.poll() is None:
            return
        os.makedirs(ORDNER, exist_ok=True)
        self.pfad = os.path.join(ORDNER, f".trade-laeuft-{int(time.time())}.mp4")
        with open(os.path.join(ORDNER, ".trade-aufnahme.log"), "a") as protokoll:
            self.prozess = subprocess.Popen(
                ["gpu-screen-recorder", "-w", bildschirm(), "-f", str(BILDRATE), "-a", "default_output",
                 "-c", "mp4", "-o", self.pfad],
                stdout=subprocess.DEVNULL, stderr=protokoll)
        time.sleep(2)
        if self.prozess.poll() is not None:
            self.prozess = None
            raise RuntimeError("Aufnahme startet nicht (Details: Videos/.trade-aufnahme.log)")

    def stoppen(self):
        if not self.prozess:
            return None
        self.prozess.send_signal(signal.SIGINT)
        try:
            self.prozess.wait(timeout=60)
        except subprocess.TimeoutExpired:
            self.prozess.kill()
        self.prozess = None
        return self.pfad


# ── Sierra Chart DTC-Client (JSON) ─────────────────────────────────────────────
class DTC:
    def __init__(self):
        self.s = socket.create_connection(("127.0.0.1", SC_PORT), timeout=5)
        # Kodierung JSON anfordern (diese eine Nachricht ist laut DTC-Standard binär)
        self.s.sendall(struct.pack("<HHii4s", 16, 6, 8, 2, b"DTC\0"))
        antwort = self._genau(16)
        groesse, typ, _, kodierung = struct.unpack("<HHii", antwort[:12])
        if typ != 7 or kodierung != 2:
            raise ConnectionError(f"Sierra Chart lehnt JSON ab (Typ {typ}, Kodierung {kodierung})")
        self.puffer = b""
        self.senden({"Type": 1, "ProtocolVersion": 8, "HeartbeatIntervalInSeconds": 10,
                     "ClientName": "trade-aufnahme"})

    def _genau(self, n):
        d = b""
        while len(d) < n:
            t = self.s.recv(n - len(d))
            if not t:
                raise ConnectionError("Sierra Chart hat die Verbindung getrennt")
            d += t
        return d

    def senden(self, obj):
        self.s.sendall(json.dumps(obj).encode() + b"\0")

    def nachrichten(self, warten):
        self.s.settimeout(warten)
        try:
            t = self.s.recv(65536)
            if not t:
                raise ConnectionError("Sierra Chart hat die Verbindung getrennt")
            self.puffer += t
        except socket.timeout:
            pass
        while b"\0" in self.puffer:
            roh, self.puffer = self.puffer.split(b"\0", 1)
            if roh.strip():
                yield json.loads(roh)


# ── Trade-Tagebuch ─────────────────────────────────────────────────────────────
class Tagebuch:
    """Sammelt pro Position Einstieg, Ausführungen und Extremwerte und schreibt beim
    Schließen eine Zeile nach ORDNER/trades.jsonl. Nur lesen, nie handeln."""

    def __init__(self):
        self.laufend = {}     # (Konto, Symbol, ID) -> Daten des offenen Trades
        self.fertig = []      # geschlossen, wartet auf den Video-Pfad
        self.fills = set()    # schon gezählte Ausführungen
        self.kontrakt = {}    # Symbol -> (Tick-Größe, $ pro Tick)
        self.anfragen = {}    # RequestID -> Symbol
        self.naechste = 100000
        self.datei = os.path.join(ORDNER, "trades.jsonl")

    def position(self, schluessel, m, dtc):
        menge = float(m.get("Quantity", 0))
        t = self.laufend.get(schluessel)
        if abs(menge) > 1e-9:
            if t is None:
                t = self.laufend[schluessel] = {
                    "konto": schluessel[0], "symbol": schluessel[1], "start": time.time(),
                    "richtung": 1 if menge > 0 else -1, "menge": 0.0, "einstieg": None,
                    "hoch": None, "tief": None, "gv": None, "ausf": [], "rein": []}
                symbol = schluessel[1]
                if symbol not in self.kontrakt and dtc is not None:
                    self.naechste += 1
                    nr = self.naechste
                    self.anfragen[nr] = symbol
                    dtc.senden({"Type": 506, "RequestID": nr, "Symbol": symbol,
                                "Exchange": m.get("Exchange", "")})
            t["menge"] = max(t["menge"], abs(menge))
            if m.get("AveragePrice"):
                t["einstieg"] = float(m["AveragePrice"])
            for feld, ziel in (("HighPriceDuringPosition", "hoch"), ("LowPriceDuringPosition", "tief")):
                if m.get(feld):
                    t[ziel] = float(m[feld])
            if m.get("OpenProfitLoss") is not None:
                t["gv"] = float(m["OpenProfitLoss"])
        elif t is not None:
            self.schliessen(schluessel)

    def abgleichen(self, positionen):
        """Trades schließen, die in der vollständigen Abfrage nicht mehr offen sind."""
        for schluessel in list(self.laufend):
            if abs(positionen.get(schluessel, 0.0)) < 1e-9:
                self.schliessen(schluessel)

    def ausfuehrung(self, m):
        """OrderUpdate (301) mit Ausführung: für Ausstiegspreis und Zeit."""
        if m.get("OrderUpdateReason") not in (4, 5) or not m.get("LastFillQuantity"):
            return
        kennung = m.get("LastFillExecutionID") or (m.get("ServerOrderID"), m.get("LastFillDateTime"), m.get("FilledQuantity"))
        if kennung in self.fills:
            return
        self.fills.add(kennung)
        seite = 1 if m.get("BuySell") == 1 else -1
        for (konto, symbol, _), t in self.laufend.items():
            if symbol == m.get("Symbol") and (not m.get("TradeAccount") or konto == m.get("TradeAccount")):
                ziel = "rein" if seite == t["richtung"] else "ausf"
                t[ziel].append((float(m.get("LastFillPrice", 0)), float(m["LastFillQuantity"]), time.time()))
                break

    def kontraktdaten(self, m):
        symbol = self.anfragen.pop(m.get("RequestID"), m.get("Symbol"))
        tick, wert = m.get("MinPriceIncrement"), m.get("CurrencyValuePerIncrement")
        if symbol and tick and wert:
            self.kontrakt[symbol] = (float(tick), float(wert))

    def schliessen(self, schluessel):
        t = self.laufend.pop(schluessel)
        ende = time.time()
        r, ein = t["richtung"], t["einstieg"]
        tick, wert = self.kontrakt.get(t["symbol"], (None, None))
        zeile = {
            "id": f"{int(t['start'])}-{t['symbol']}", "konto": t["konto"], "symbol": t["symbol"],
            "richtung": "Long" if r > 0 else "Short", "menge": t["menge"],
            "start": int(t["start"]), "ende": int(ende), "dauer": int(ende - t["start"]),
            "einstieg": ein, "ausstieg": None, "ticks": None, "dollar": None,
            "besterTicks": None, "schlechtesterTicks": None, "video": "",
        }
        if t["ausf"]:
            menge = sum(q for _, q, _ in t["ausf"])
            zeile["ausstieg"] = round(sum(p * q for p, q, _ in t["ausf"]) / menge, 6)
            zeile["ende"] = int(t["ausf"][-1][2])
            zeile["dauer"] = int(zeile["ende"] - t["start"])
        if ein is not None and tick:
            if t["ausf"]:
                # Ticks pro Kontrakt (Durchschnitt), $ über alle Teil-Ausstiege
                zeile["ticks"] = round((zeile["ausstieg"] - ein) * r / tick, 1)
                zeile["dollar"] = round(sum((p - ein) * r * q for p, q, _ in t["ausf"]) / tick * wert, 2)
            if t["hoch"] is not None and t["tief"] is not None:
                beste, schlechteste = (t["hoch"], t["tief"]) if r > 0 else (t["tief"], t["hoch"])
                zeile["besterTicks"] = round((beste - ein) * r / tick, 1)
                zeile["schlechtesterTicks"] = round((schlechteste - ein) * r / tick, 1)
        if zeile["dollar"] is None and t["gv"] is not None:
            zeile["dollar"] = round(t["gv"], 2)  # letzter offener Gewinn als Näherung
        self.fertig.append(zeile)

    def speichern(self, video):
        """Fertige Trades mit Video-Pfad ins Tagebuch schreiben."""
        if not self.fertig:
            return
        os.makedirs(ORDNER, exist_ok=True)
        heute = time.strftime("%Y-%m-%d")
        nr = 0
        try:
            with open(self.datei) as f:
                for z in f:
                    try:
                        if time.strftime("%Y-%m-%d", time.localtime(json.loads(z)["start"])) == heute:
                            nr += 1
                    except (ValueError, KeyError, TypeError):
                        pass
        except OSError:
            pass
        with open(self.datei, "a") as f:
            for zeile in self.fertig:
                nr += 1
                zeile["nr"], zeile["video"] = nr, video or ""
                f.write(json.dumps(zeile, ensure_ascii=False) + "\n")
        log(f"Tagebuch: {len(self.fertig)} Trade(s) gespeichert")
        self.fertig = []


def video_name(start):
    """1.4.26_20:41_Trade-1 (ohne Endung). Die Nummer zählt pro Tag: höchste Nummer der
    Videos hier im Ordner bzw. Zahl der heutigen Trades im Tagebuch, plus 1 (so stimmt sie
    auch, wenn die Videos auf dem Backup-PC liegen)."""
    t = time.localtime(start)
    datum = f"{t.tm_mday}.{t.tm_mon}.{t.tm_year % 100:02d}"
    muster = re.compile(re.escape(datum) + r"_[^_]+_Trade-(\d+)(?:\.|$)")
    try:
        dateien = os.listdir(ORDNER)
    except OSError:
        dateien = []
    nr = max((int(m.group(1)) for f in dateien if (m := muster.match(f))), default=0)
    heute = time.strftime("%Y-%m-%d", t)
    try:
        with open(os.path.join(ORDNER, "trades.jsonl")) as f:
            zahl = 0
            for z in f:
                try:
                    if time.strftime("%Y-%m-%d", time.localtime(json.loads(z)["start"])) == heute:
                        zahl += 1
                except (ValueError, KeyError, TypeError):
                    pass
        nr = max(nr, zahl)
    except OSError:
        pass
    return f"{datum}_{t.tm_hour:02d}{ZEIT_TRENNER}{t.tm_min:02d}_Trade-{nr + 1}"


def ablegen(pfad, name):
    """Fertige Aufnahme in ihren endgültigen Namen umbenennen (nie überschreiben)."""
    ordner, endung = os.path.dirname(pfad), os.path.splitext(pfad)[1]
    for nr in range(1, 100):
        stamm = name if nr == 1 else f"{name}-{nr}"
        for kandidat in (stamm, stamm.replace(":", ".")):
            ziel = os.path.join(ordner, kandidat + endung)
            if os.path.exists(ziel):
                break
            try:
                os.rename(pfad, ziel)
                return ziel
            except OSError:  # z. B. exFAT/NTFS-Platte: dort sind ":" verboten
                continue
    return pfad


# ── Backup-PC im Heimnetz ──────────────────────────────────────────────────────
class Backup:
    """Sagt dem Backup-PC per Heimnetz-Broadcast, ob ein Trade offen ist, und hört seine
    Rückmeldungen. Nur Status-Meldungen, keine Daten, keine Kurse, keine Konten."""

    def __init__(self):
        self.ich = socket.gethostname()
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
        self.sock.bind(("", NETZ_PORT))
        self.sock.setblocking(False)
        self.status = {}          # letzte Rückmeldung des Backup-PCs
        self.status_zeit = 0.0
        self.gesendet = 0.0
        self.war_da = None        # für Meldungen "Backup-PC da / weg"
        self.adresse = None       # IP des Backup-PCs (zusätzlich direkt anschreiben, falls ein VPN den Rundruf schluckt)
        self.offen, self.name, self.start = False, "", 0.0

    def da(self):
        grenze = WEG_IM_TRADE if self.status.get("aufnahme") else WEG_NACH
        return time.time() - self.status_zeit < grenze

    def bereit(self):
        return self.da() and bool(self.status.get("bereit"))

    def nimmt_auf(self):
        return self.da() and bool(self.status.get("aufnahme")) and self.status.get("name") == self.name

    def trade(self, offen, name="", start=0.0):
        if offen != self.offen or name != self.name:
            self.offen, self.name, self.start = offen, name, start
            self.gesendet = 0.0  # sofort senden

    def tick(self):
        jetzt = time.time()
        if jetzt - self.gesendet >= (2.0 if self.offen else 10.0):
            text = json.dumps({"app": "trade-aufnahme", "pc": self.ich, "offen": self.offen,
                               "name": self.name, "start": int(self.start), "vorlauf": VORLAUF})
            for ziel in ("255.255.255.255", self.adresse):
                if ziel:
                    try:
                        self.sock.sendto(text.encode(), (ziel, NETZ_PORT))
                    except OSError:
                        pass  # kein Netz: gleich nochmal
            self.gesendet = jetzt
        while True:
            try:
                daten, von = self.sock.recvfrom(4096)
                m = json.loads(daten.decode("utf-8", "replace"))
            except (BlockingIOError, InterruptedError):
                break
            except (OSError, ValueError):
                continue
            if isinstance(m, dict) and m.get("app") == "trade-aufnahme-empfaenger":
                self.status, self.status_zeit, self.adresse = m, time.time(), von[0]
        da = self.da()
        if da != self.war_da:
            pc = str(self.status.get("pc", "Backup-PC"))[:40]
            if da:
                melden("Backup-PC bereit" if self.bereit() else "Backup-PC meldet sich",
                       f"{pc}: " + ("Trades werden dort aufgenommen." if self.bereit()
                                    else (self.status.get("fehler") or "noch nicht bereit")))
            elif self.war_da is not None:
                melden("Backup-PC nicht erreichbar",
                       "Er ist aus oder nicht im Heimnetz. " + (
                           "Trades nimmt jetzt dieser PC auf." if RUECKFALL else "Trades werden NICHT aufgenommen!"),
                       dringend=not RUECKFALL)
            self.war_da = da


def zaehlt(konto):
    if KONTEN and konto not in KONTEN:
        return False
    if SIM_IGNORIEREN and konto.lower().startswith("sim"):
        return False
    return True


def main():
    obs = Aufnahme()
    netz = Backup() if ORT in ("backup-pc", "beide") else None
    hier = None           # nimmt dieser PC gerade auf? (Grund als Text)
    name = ""             # Name des laufenden Trade-Videos (ohne Endung)
    backup_gemeldet = False
    buch = Tagebuch()
    positionen = {}       # (Konto, Symbol, ID) -> Menge
    schnappschuss = {}    # wird bei vollständiger Abfrage aufgebaut
    aufnahme_seit = None
    flat_seit = None
    dtc = None
    letzte_abfrage = letzter_herzschlag = 0.0
    anfrage_nr = 0
    getrennt_gemeldet = False
    # Für den PC-Wächter: wann Sierra Chart zuletzt geantwortet hat und ob etwas offen ist
    stand_datei = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "sierra-dtc.json")
    letzte_antwort = stand_geschrieben = 0.0
    if netz is None:
        melden("Trade-Aufnahme bereit", f"Videos landen in {ORDNER}")
    else:
        melden("Trade-Aufnahme bereit", "Aufnahme auf dem Backup-PC" + (
            " und auf diesem PC" if ORT == "beide" else
            (" (ist er aus, nimmt dieser PC auf)" if RUECKFALL else "")))

    def hier_starten(grund):
        nonlocal hier
        if hier is None:
            obs.starten()
            hier = grund

    while True:
        if netz is not None:
            netz.tick()
        try:
            if dtc is None:
                dtc = DTC()
                letzte_abfrage = 0.0
                if getrennt_gemeldet:
                    melden("Trade-Aufnahme", "Wieder mit Sierra Chart verbunden")
                getrennt_gemeldet = False
            jetzt = time.time()
            if jetzt - letzter_herzschlag >= 5:
                dtc.senden({"Type": 3})
                letzter_herzschlag = jetzt
            if jetzt - letzte_abfrage >= ABFRAGE_ALLE:
                anfrage_nr += 1
                schnappschuss = {}
                dtc.senden({"Type": 305, "RequestID": anfrage_nr, "TradeAccount": ""})
                letzte_abfrage = jetzt
            for m in dtc.nachrichten(0.25):
                letzte_antwort = time.time()
                typ = m.get("Type")
                if typ == 2 and m.get("Result") not in (1, None):
                    raise ConnectionError(f"Anmeldung abgelehnt: {m.get('ResultText')}")
                if typ == 307:
                    raise ConnectionError(f"Positionsabfrage abgelehnt: {m.get('RejectText')} "
                                          "(Sierra Chart: DTC-Server 'Allow Trading' an?)")
                if typ == 301:
                    buch.ausfuehrung(m)
                if typ == 507:
                    buch.kontraktdaten(m)
                if typ != 306:
                    continue
                schluessel = (m.get("TradeAccount", ""), m.get("Symbol", ""), m.get("PositionIdentifier", ""))
                if not m.get("NoPositions") and zaehlt(schluessel[0]):
                    buch.position(schluessel, m, dtc)
                if m.get("RequestID") == anfrage_nr and not m.get("Unsolicited"):
                    if not m.get("NoPositions"):
                        schnappschuss[schluessel] = float(m.get("Quantity", 0))
                    if m.get("NoPositions") or m.get("MessageNumber", 1) >= m.get("TotalNumberMessages", 1):
                        positionen = schnappschuss
                        buch.abgleichen(positionen)
                elif not m.get("NoPositions"):
                    positionen[(m.get("TradeAccount", ""), m.get("Symbol", ""),
                                m.get("PositionIdentifier", ""))] = float(m.get("Quantity", 0))
        except (OSError, ConnectionError, ValueError) as fehler:
            if dtc is not None or not getrennt_gemeldet:
                melden("Trade-Aufnahme: Sierra Chart nicht erreichbar", str(fehler),
                       dringend=aufnahme_seit is not None)
                getrennt_gemeldet = True
            dtc = None
            time.sleep(3)  # Aufnahme läuft bewusst weiter, bis wieder sicher "flat" gemeldet wird
            continue

        offen = {k: q for k, q in positionen.items() if abs(q) > 1e-9 and zaehlt(k[0])}
        if time.time() - stand_geschrieben >= 5:
            stand_geschrieben = time.time()
            try:
                with open(stand_datei + ".neu", "w") as f:
                    json.dump({"antwort": letzte_antwort, "offen": len(offen)}, f)
                os.replace(stand_datei + ".neu", stand_datei)
            except OSError:
                pass
        try:
            if offen and aufnahme_seit is None:
                (konto, symbol, _), menge = next(iter(offen.items()))
                aufnahme_seit, flat_seit = time.time(), None
                name, backup_gemeldet = video_name(aufnahme_seit), False
                wo = []
                if netz is not None:
                    netz.trade(True, name, aufnahme_seit)
                    if netz.bereit():
                        wo.append(str(netz.status.get("pc", "Backup-PC")))
                if netz is None or ORT == "beide":
                    hier_starten("eingestellt")
                    wo.append("diesem PC")
                elif not netz.bereit():
                    grund = (netz.status.get("fehler") or "nicht bereit") if netz.da() else "aus oder nicht erreichbar"
                    if RUECKFALL:
                        hier_starten("Rückfall")
                        wo.append("diesem PC")
                    melden("Backup-PC " + grund,
                           "Aufnahme läuft deshalb hier." if RUECKFALL else "Dieser Trade wird NICHT aufgenommen!",
                           dringend=True)
                    backup_gemeldet = True
                if wo:
                    melden("Aufnahme läuft", f"{symbol} {menge:+g} ({konto}) – auf " + " und ".join(wo))
            elif offen:
                flat_seit = None
                # Backup-PC bestätigt den Start nicht oder fällt mitten im Trade aus: Rückfall
                if netz is not None and ORT == "backup-pc" and hier is None and not netz.nimmt_auf() \
                        and time.time() - aufnahme_seit > ANTWORT_FRIST and not backup_gemeldet:
                    grund = (netz.status.get("fehler") or "nimmt nicht auf") if netz.da() else "nicht mehr erreichbar"
                    if RUECKFALL:
                        hier_starten("Rückfall")
                    melden("Backup-PC " + grund,
                           "Aufnahme läuft ab jetzt hier." if RUECKFALL else "Dieser Trade wird NICHT aufgenommen!",
                           dringend=True)
                    backup_gemeldet = True
            elif aufnahme_seit is not None:
                flat_seit = flat_seit or time.time()
                if time.time() - flat_seit >= NACHLAUF:
                    pfad = obs.stoppen() if hier else None
                    aufnahme_seit, hier = None, None
                    if netz is not None:
                        netz.trade(False)
                    if pfad and os.path.exists(pfad):
                        time.sleep(1)
                        pfad = ablegen(pfad, name)
                    video = pfad
                    if not video and netz is not None and not backup_gemeldet:
                        video = "Backup-PC: " + name.replace(":", ".")
                    buch.speichern(video)
                    if video:
                        melden("Flat – Aufnahme gespeichert", video)
                    else:
                        melden("Flat", "Von diesem Trade gibt es kein Video.")
            elif buch.fertig and not buch.laufend:
                buch.speichern("")  # Trade ohne Video (Aufnahme ging nicht)
        except (OSError, ConnectionError, RuntimeError) as fehler:
            melden("Trade-Aufnahme: Aufnahme-Problem", str(fehler), dringend=True)
            time.sleep(3)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
