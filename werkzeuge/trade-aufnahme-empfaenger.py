"""trade-aufnahme-empfaenger: Backup-PC mit NixOS nimmt das Bild der Elgato auf,
solange am Trading-PC ein Trade offen ist.

Der Trading-PC ruft jede Sekunde ins Heimnetz (UDP-Broadcast, Port 47812), ob ein Trade
offen ist und wie das Video heißen soll (werkzeuge/trade-aufnahme.py). Dieser Dienst hört
mit, startet und stoppt die Aufnahme der Capture-Karte (ffmpeg) und meldet regelmäßig
zurück, ob er bereit ist und aufnimmt (sofort nach Start/Stopp, sonst alle 10 s, beim Aufnehmen
alle 2 s). Einen Vorlauf (Sekunden vor dem Einstieg) gibt es hier nicht. Dasselbe macht auf Windows
windows/trade-aufnahme-empfaenger.ps1 (dort mit OBS).

Einstellungen über Umgebungsvariablen (alle optional):
  ORDNER=~/Videos/Trades   Zielordner
  GERAET=                  z. B. /dev/video2; leer = Elgato/Capture-Karte suchen
  GROESSE=                 z. B. 2560x1440; leer = was die Karte liefert
  BILDRATE=30
  ENCODER=libx264          z. B. h264_vaapi (Intel/AMD) oder h264_nvenc (Nvidia)
"""
import glob
import json
import os
import shutil
import signal
import socket
import subprocess
import time

PORT = 47812
ORDNER = os.path.expanduser(os.environ.get("ORDNER", ""))
GERAET = os.environ.get("GERAET", "")
GROESSE = os.environ.get("GROESSE", "")
BILDRATE = os.environ.get("BILDRATE", "30")
ENCODER = os.environ.get("ENCODER", "libx264")
STILLE_MAX = 600   # so lange ohne Nachricht vom Trading-PC: Aufnahme sicherheitshalber beenden
ICH = socket.gethostname()
KARTEN = ("elgato", "4k s", "game capture", "cam link", "capture")


def log(text):
    print(time.strftime("%H:%M:%S"), text, flush=True)


def melden(titel, text, dringend=False):
    log(f"{titel}: {text}")
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "Trade-Aufnahme", "-u", "critical" if dringend else "normal",
                        titel, text], check=False)


def ordner():
    if ORDNER:
        return ORDNER
    try:
        vid = subprocess.run(["xdg-user-dir", "VIDEOS"], capture_output=True, text=True, timeout=5).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        vid = ""
    if not vid or vid == os.path.expanduser("~"):
        vid = os.path.expanduser("~/Videos")
    return os.path.join(vid, "Trades")


def karte():
    """(Video-Gerät, ALSA-Ton oder None) der Capture-Karte."""
    video = GERAET
    if not video:
        for pfad in sorted(glob.glob("/sys/class/video4linux/video*")):
            try:
                with open(os.path.join(pfad, "name")) as f:
                    name = f.read().strip().lower()
                with open(os.path.join(pfad, "index")) as f:
                    if f.read().strip() != "0":
                        continue  # nur der Bild-Kanal, nicht die Metadaten
            except OSError:
                continue
            if any(k in name for k in KARTEN):
                video = "/dev/" + os.path.basename(pfad)
                break
    ton = None
    try:
        with open("/proc/asound/cards") as f:
            for zeile in f:
                if "[" in zeile and any(k in zeile.lower() for k in KARTEN):
                    ton = "hw:CARD=" + zeile.split("[")[0].split()[1]
                    break
    except (OSError, IndexError):
        pass
    return video, ton


class Aufnahme:
    def __init__(self):
        self.prozess = None
        self.pfad = None
        self.name = ""

    def laeuft(self):
        return self.prozess is not None and self.prozess.poll() is None

    def starten(self, name):
        video, ton = karte()
        if not video:
            raise RuntimeError("Keine Elgato/Capture-Karte gefunden")
        ziel = ordner()
        os.makedirs(ziel, exist_ok=True)
        self.pfad = os.path.join(ziel, f".trade-laeuft-{int(time.time())}.mp4")
        befehl = ["ffmpeg", "-hide_banner", "-loglevel", "warning", "-f", "v4l2", "-framerate", BILDRATE]
        if GROESSE:
            befehl += ["-video_size", GROESSE]
        befehl += ["-i", video]
        if ton:
            befehl += ["-f", "alsa", "-i", ton]
        if ENCODER.endswith("_vaapi"):
            befehl += ["-vaapi_device", "/dev/dri/renderD128", "-vf", "format=nv12,hwupload"]
        befehl += ["-c:v", ENCODER]
        if ENCODER == "libx264":
            befehl += ["-preset", "veryfast", "-crf", "23"]
        if ton:
            befehl += ["-c:a", "aac", "-b:a", "160k"]
        # Fragmentiertes MP4: bleibt auch bei Stromausfall abspielbar
        befehl += ["-movflags", "+frag_keyframe+empty_moov", self.pfad]
        with open(os.path.join(ziel, ".trade-aufnahme.log"), "a") as protokoll:
            self.prozess = subprocess.Popen(befehl, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                            stderr=protokoll)
        time.sleep(2)
        if not self.laeuft():
            self.prozess = None
            raise RuntimeError("Aufnahme startet nicht (Details: Videos/Trades/.trade-aufnahme.log)")
        self.name = name

    def stoppen(self):
        if not self.prozess:
            return None
        self.prozess.send_signal(signal.SIGINT)
        try:
            self.prozess.wait(timeout=60)
        except subprocess.TimeoutExpired:
            self.prozess.kill()
        self.prozess = None
        pfad, name, self.name = self.pfad, self.name, ""
        if not pfad or not os.path.exists(pfad):
            return None
        for nr in range(1, 100):
            ziel = os.path.join(os.path.dirname(pfad), (name if nr == 1 else f"{name}-{nr}") + ".mp4")
            if not os.path.exists(ziel):
                os.rename(pfad, ziel)
                return ziel
        return pfad


def main():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
    sock.bind(("", PORT))
    sock.settimeout(0.5)
    aufnahme = Aufnahme()
    fehler = ""
    letzte_nachricht = 0.0
    gesendet = 0.0
    trading_pc = None     # IP des Trading-PCs (zusätzlich direkt antworten)
    fehlgeschlagen = ""   # Name, dessen Start schon scheiterte (nicht jede Sekunde neu versuchen)
    melden("Trade-Aufnahme-Empfänger bereit", "Wartet auf Trades vom Trading-PC")

    while True:
        try:
            daten, von = sock.recvfrom(4096)
            m = json.loads(daten.decode("utf-8", "replace"))
        except (socket.timeout, ValueError, OSError):
            m = None
        if isinstance(m, dict) and m.get("app") == "trade-aufnahme":
            letzte_nachricht, trading_pc = time.time(), von[0]
            name = str(m.get("name", ""))[:80].replace("/", "_")
            if m.get("offen") and name:
                if aufnahme.laeuft() and aufnahme.name != name:
                    melden("Aufnahme gespeichert", str(aufnahme.stoppen()))
                if not aufnahme.laeuft() and name != fehlgeschlagen:
                    try:
                        aufnahme.starten(name)
                        fehler, gesendet = "", 0.0
                        melden("Aufnahme läuft", name)
                    except (OSError, RuntimeError) as f:
                        fehler, fehlgeschlagen = str(f), name
                        melden("Trade-Aufnahme: Problem", fehler, dringend=True)
            elif not m.get("offen"):
                if aufnahme.laeuft():
                    melden("Flat – Aufnahme gespeichert", str(aufnahme.stoppen()))
                    gesendet = 0.0
                fehlgeschlagen = fehler = ""  # beim nächsten Trade neu versuchen
        if aufnahme.prozess is not None and not aufnahme.laeuft():
            fehler = "Aufnahme ist abgebrochen (Details: Videos/Trades/.trade-aufnahme.log)"
            melden("Trade-Aufnahme: Problem", fehler, dringend=True)
            aufnahme.stoppen()
        if aufnahme.laeuft() and time.time() - letzte_nachricht > STILLE_MAX:
            melden("Trading-PC meldet sich nicht mehr", "Aufnahme nach 10 Minuten beendet: " + str(aufnahme.stoppen()))

        if time.time() - gesendet >= (2 if aufnahme.laeuft() else 10):
            gesendet = time.time()
            video, _ = karte()
            try:
                frei = shutil.disk_usage(os.path.dirname(ordner()) or "/").free // 1_000_000_000
            except OSError:
                frei = None
            if aufnahme.laeuft():
                fehler = ""
            if not video and not aufnahme.laeuft():
                fehler = "Elgato nicht gefunden"
            elif fehler == "Elgato nicht gefunden":
                fehler = ""
            status = {"app": "trade-aufnahme-empfaenger", "pc": ICH, "bereit": not fehler,
                      "aufnahme": aufnahme.laeuft(), "name": aufnahme.name, "fehler": fehler,
                      "frei_gb": frei}
            for ziel in ("255.255.255.255", trading_pc):
                if ziel:
                    try:
                        sock.sendto(json.dumps(status).encode(), (ziel, PORT))
                    except OSError:
                        pass


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
