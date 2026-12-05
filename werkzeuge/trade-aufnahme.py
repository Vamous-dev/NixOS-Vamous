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

Dateiname: Tag.Monat.Jahr_Stunde:Minute_Trade-Nr, z. B. 1.4.26_20:41_Trade-1.mp4
(Startzeit des Trades, Nummer zählt pro Tag ab 1).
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


def dateiname(start, endung, ordner):
    """1.4.26_20:41_Trade-1 – Trade-Nummer zählt pro Tag (aus vorhandenen Dateien)."""
    t = time.localtime(start)
    datum = f"{t.tm_mday}.{t.tm_mon}.{t.tm_year % 100:02d}"
    muster = re.compile(re.escape(datum) + r"_[^_]+_Trade-(\d+)(?:\.|$)")
    nr = 1 + max((int(m.group(1)) for f in os.listdir(ordner) if (m := muster.match(f))), default=0)
    return os.path.join(ordner, f"{datum}_{t.tm_hour:02d}{ZEIT_TRENNER}{t.tm_min:02d}_Trade-{nr}{endung}")


def zaehlt(konto):
    if KONTEN and konto not in KONTEN:
        return False
    if SIM_IGNORIEREN and konto.lower().startswith("sim"):
        return False
    return True


def main():
    obs = Aufnahme()
    positionen = {}       # (Konto, Symbol, ID) -> Menge
    schnappschuss = {}    # wird bei vollständiger Abfrage aufgebaut
    aufnahme_seit = None
    flat_seit = None
    dtc = None
    letzte_abfrage = letzter_herzschlag = 0.0
    anfrage_nr = 0
    getrennt_gemeldet = False
    melden("Trade-Aufnahme bereit", f"Videos landen in {ORDNER}")

    while True:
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
                typ = m.get("Type")
                if typ == 2 and m.get("Result") not in (1, None):
                    raise ConnectionError(f"Anmeldung abgelehnt: {m.get('ResultText')}")
                if typ == 307:
                    raise ConnectionError(f"Positionsabfrage abgelehnt: {m.get('RejectText')} "
                                          "(Sierra Chart: DTC-Server 'Allow Trading' an?)")
                if typ != 306:
                    continue
                if m.get("RequestID") == anfrage_nr and not m.get("Unsolicited"):
                    if not m.get("NoPositions"):
                        schnappschuss[(m.get("TradeAccount", ""), m.get("Symbol", ""),
                                       m.get("PositionIdentifier", ""))] = float(m.get("Quantity", 0))
                    if m.get("NoPositions") or m.get("MessageNumber", 1) >= m.get("TotalNumberMessages", 1):
                        positionen = schnappschuss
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
        try:
            if offen and aufnahme_seit is None:
                (konto, symbol, _), menge = next(iter(offen.items()))
                obs.starten()
                aufnahme_seit, flat_seit = time.time(), None
                melden("Aufnahme läuft", f"{symbol} {menge:+g} ({konto})")
            elif offen:
                flat_seit = None
            elif aufnahme_seit is not None:
                flat_seit = flat_seit or time.time()
                if time.time() - flat_seit >= NACHLAUF:
                    pfad = obs.stoppen()
                    start, aufnahme_seit = aufnahme_seit, None
                    if pfad and os.path.exists(pfad):
                        time.sleep(1)
                        ziel = dateiname(start, os.path.splitext(pfad)[1], os.path.dirname(pfad))
                        try:
                            os.rename(pfad, ziel)
                        except OSError:  # z. B. exFAT/NTFS-Platte: dort sind ":" verboten
                            ziel = os.path.join(os.path.dirname(ziel), os.path.basename(ziel).replace(":", "."))
                            os.rename(pfad, ziel)
                        pfad = ziel
                    melden("Flat – Aufnahme gespeichert", pfad or "(Pfad unbekannt)")
        except (OSError, ConnectionError, RuntimeError) as fehler:
            melden("Trade-Aufnahme: Aufnahme-Problem", str(fehler), dringend=True)
            time.sleep(3)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
