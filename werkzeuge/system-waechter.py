"""system-waechter: meldet sich, wenn der PC zu heiß wird oder Sierra Chart Probleme hat.

Läuft als kleiner Hintergrund-Dienst, sieht alle 20 Sekunden nach und schläft sonst.
Nur lesen, nichts wird verändert. Nur Python-Standardbibliothek.

  Hitze:   CPU-Temperatur ab HITZE_AB Grad (zweimal hintereinander) → Meldung mit dem
           Programm, das gerade am meisten rechnet. Höchstens alle 10 Minuten.
  Sierra:  - beendet/abgestürzt (dringend, wenn dabei eine Position offen war)
           - reagiert nicht mehr (keine Antwort an die Trade-Aufnahme)
           - keine neuen Kursdaten mehr, obwohl sie vorher liefen und der Markt offen ist

Einstellungen über Umgebungsvariablen: HITZE=1/0, HITZE_AB=92, SIERRA=1/0.
"""
import glob
import json
import os
import shutil
import subprocess
import sys
import time

HITZE = os.environ.get("HITZE", "1") == "1"
HITZE_AB = float(os.environ.get("HITZE_AB", "92"))
SIERRA = os.environ.get("SIERRA", "1") == "1"
# Für Tests umstellbar
PROC = os.environ.get("WAECHTER_PROC", "/proc")
SYS = os.environ.get("WAECHTER_SYS", "/sys")
LAUF = os.environ.get("WAECHTER_LAUF", os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
DATEN = os.path.expanduser(os.environ.get(
    "WAECHTER_DATEN", "~/.local/share/wine-sierrachart/drive_c/SierraChart/Data"))
FAKTOR = float(os.environ.get("WAECHTER_FAKTOR", "1"))  # Zeiten teilen (Tests)
TAKT = 20 / FAKTOR


def log(text):
    print(time.strftime("%H:%M:%S"), text, flush=True)


def melden(titel, text, dringend=False, symbol="dialog-warning"):
    log(f"{titel}: {text}")
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "PC-Wächter", "-i", symbol,
                        "-u", "critical" if dringend else "normal", titel, text], check=False)


# ── Hitze ────────────────────────────────────────────────────────────────────
def temperatur():
    """Höchste CPU-Temperatur in Grad, oder None."""
    werte = []
    for ordner in glob.glob(SYS + "/class/hwmon/hwmon*"):
        try:
            with open(ordner + "/name") as f:
                name = f.read().strip()
        except OSError:
            continue
        if name not in ("coretemp", "k10temp", "zenpower"):
            continue
        for datei in glob.glob(ordner + "/temp*_input"):
            try:
                with open(datei) as f:
                    werte.append(int(f.read().strip()) / 1000)
            except (OSError, ValueError):
                pass
    if not werte:
        for datei in glob.glob(SYS + "/class/thermal/thermal_zone*/temp"):
            try:
                with open(datei.replace("/temp", "/type")) as f:
                    if "pkg" not in f.read():
                        continue
                with open(datei) as f:
                    werte.append(int(f.read().strip()) / 1000)
            except (OSError, ValueError):
                pass
    return max(werte) if werte else None


def groesster_verbraucher():
    try:
        aus = subprocess.run(["ps", "-eo", "pcpu,comm", "--sort=-pcpu", "--no-headers"],
                             capture_output=True, text=True, timeout=5).stdout.splitlines()
        teile = aus[0].split(None, 1)
        return f"{teile[1].strip()} ({float(teile[0]):.0f} % CPU)"
    except (OSError, ValueError, IndexError, subprocess.SubprocessError):
        return ""


class Hitze:
    def __init__(self):
        self.treffer = 0
        self.gemeldet = 0.0
        self.heiss = False

    def pruefen(self, jetzt):
        t = temperatur()
        if t is None:
            return
        if t >= HITZE_AB:
            self.treffer += 1
            if self.treffer >= 2 and jetzt - self.gemeldet >= 600 / FAKTOR:
                wer = groesster_verbraucher()
                melden(f"PC wird heiß: {t:.0f} °C",
                       "Ab etwa 97 °C bremst der PC." + (f" Am meisten rechnet gerade: {wer}." if wer else ""),
                       dringend=True, symbol="temperature-warm")
                self.gemeldet, self.heiss = jetzt, True
        else:
            self.treffer = 0
            if self.heiss and t <= HITZE_AB - 10:
                melden("PC ist wieder kühl", f"{t:.0f} °C", symbol="temperature-normal")
                self.heiss = False


# ── Sierra Chart ─────────────────────────────────────────────────────────────
def sierra_laeuft():
    for eintrag in os.listdir(PROC):
        if not eintrag.isdigit():
            continue
        try:
            with open(f"{PROC}/{eintrag}/cmdline", "rb") as f:
                zeile = f.read(400).lower()
        except OSError:
            continue
        if b"sierrachart_64.exe" in zeile or b"sierrachart.exe" in zeile:
            return True
    return False


def dtc_stand():
    """Was die Trade-Aufnahme zuletzt gesehen hat: (Zeit der letzten Antwort, offene Positionen)."""
    try:
        with open(LAUF + "/sierra-dtc.json") as f:
            d = json.load(f)
        return float(d.get("antwort", 0)), int(d.get("offen", 0))
    except (OSError, ValueError):
        return 0.0, 0


def gewollt_beendet(jetzt):
    try:
        return jetzt - os.path.getmtime(LAUF + "/sierra-gewollt-beendet") < 120 / FAKTOR
    except OSError:
        return False


def neueste_kursdaten():
    neu = 0.0
    try:
        with os.scandir(DATEN) as it:
            for e in it:
                if e.name.endswith(".scid"):
                    neu = max(neu, e.stat().st_mtime)
    except OSError:
        pass
    return neu


def markt_offen(jetzt):
    """Futures (CME): zu von Freitag 17 Uhr bis Sonntag 18 Uhr New York, täglich Pause 17–18 Uhr."""
    try:
        from zoneinfo import ZoneInfo
        from datetime import datetime
        ny = datetime.fromtimestamp(jetzt, ZoneInfo("America/New_York"))
    except Exception:  # noqa: BLE001 – ohne Zeitzonen-Daten lieber nicht warnen
        return False
    minute = ny.hour * 60 + ny.minute
    tag = ny.weekday()  # Montag = 0
    if tag == 5 or (tag == 4 and minute >= 16 * 60 + 50) or (tag == 6 and minute < 18 * 60 + 10):
        return False
    return not (16 * 60 + 50 <= minute < 18 * 60 + 10)


class Sierra:
    def __init__(self):
        self.lief = False
        self.seit = 0.0          # läuft seit
        self.antwortete = False  # hat seit dem Start schon einmal geantwortet
        self.haengt = False
        self.fluss_seit = 0.0    # Kursdaten kommen ununterbrochen seit
        self.fluss_dauer = 0.0
        self.stockt = False

    def pruefen(self, jetzt):
        laeuft = sierra_laeuft()
        antwort, offen = dtc_stand()
        if not laeuft:
            if self.lief and not gewollt_beendet(jetzt):
                if offen > 0 and jetzt - antwort < 300 / FAKTOR:
                    melden("Sierra Chart ist weg, Position war offen!",
                           "Sierra Chart läuft nicht mehr. Bitte sofort neu starten und die Position prüfen.",
                           dringend=True)
                else:
                    melden("Sierra Chart wurde beendet", "Falls das ein Absturz war: im Dock neu starten.")
            self.__init__()
            return
        if not self.lief:
            self.lief, self.seit = True, jetzt
        # reagiert nicht: die Trade-Aufnahme bekam schon Antworten, jetzt keine mehr
        if antwort >= self.seit:
            self.antwortete = True
        if self.antwortete:
            stumm = jetzt - antwort > 45 / FAKTOR
            if stumm and not self.haengt:
                melden("Sierra Chart reagiert nicht",
                       "Seit 45 Sekunden keine Antwort." + (" Eine Position ist offen!" if offen > 0 else ""),
                       dringend=True)
                self.haengt = True
            elif not stumm and self.haengt:
                melden("Sierra Chart reagiert wieder", "", symbol="dialog-information")
                self.haengt = False
        # keine Kursdaten: nur wenn sie vorher mindestens 10 Minuten am Stück liefen
        alter = jetzt - neueste_kursdaten()
        if alter < 60 / FAKTOR:
            if not self.fluss_seit:
                self.fluss_seit = jetzt
            self.fluss_dauer = jetzt - self.fluss_seit
            if self.stockt:
                melden("Kursdaten laufen wieder", "", symbol="dialog-information")
                self.stockt = False
        else:
            self.fluss_seit = 0.0
            if (alter > 180 / FAKTOR and self.fluss_dauer >= 600 / FAKTOR and not self.stockt
                    and markt_offen(jetzt)):
                melden("Sierra Chart: keine neuen Kursdaten",
                       "Seit 3 Minuten kam nichts mehr an. Datenverbindung prüfen (File → Reconnect).",
                       dringend=True)
                self.stockt = True
                self.fluss_dauer = 0.0


def main():
    hitze, sierra = Hitze(), Sierra()
    log(f"Wächter läuft (Hitze {'ab %.0f °C' % HITZE_AB if HITZE else 'aus'}, Sierra {'an' if SIERRA else 'aus'})")
    while True:
        jetzt = time.time()
        try:
            if HITZE:
                hitze.pruefen(jetzt)
            if SIERRA:
                sierra.pruefen(jetzt)
        except Exception as fehler:  # noqa: BLE001 – der Wächter soll nie abstürzen
            log(f"Fehler: {fehler!r}")
        time.sleep(TAKT)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
