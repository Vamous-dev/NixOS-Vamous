"""ironbeam-nachbar: zeigt, ob Ironbeam auf einem anderen PC im Heimnetz läuft.

Jeder PC ruft alle 10 Sekunden ins Heimnetz (UDP-Broadcast, Port 47811):
"Ironbeam läuft hier / ist mit dem Internet verbunden". Dieser Dienst hört mit,
meldet sich, sobald Ironbeam auf einem anderen PC verbunden ist, und warnt
dringend, wenn Ironbeam auf beiden PCs gleichzeitig läuft.

"Verbunden" heißt: das Ironbeam-Programm hat offene Internet-Verbindungen. Das ist
ein starker Hinweis auf eine Anmeldung, aber kein Beweis (ob du wirklich angemeldet
bist, weiß nur der Ironbeam-Server). Nur lesen, nichts wird verändert.
Der Windows-PC schickt dasselbe mit windows/ironbeam-melder.ps1.
Stand für andere Befehle: $XDG_RUNTIME_DIR/ironbeam-nachbar.json
"""
import glob
import json
import os
import re
import socket
import subprocess
import time

PORT = 47811
ALLE = 10          # Sekunden zwischen zwei Meldungen
VERALTET = 35      # ab so vielen Sekunden ohne Meldung gilt ein PC als weg
WARN_ABSTAND = 300  # dringende Warnung höchstens alle 5 Minuten
ICH = socket.gethostname()
STAND = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "ironbeam-nachbar.json")
MUSTER = re.compile(r"ironbeam[^ /]*\.exe", re.IGNORECASE)


def melden(titel, text, dringend=False):
    befehl = ["notify-send", "-a", "Ironbeam", "-i", "office-chart-line"]
    if dringend:
        befehl += ["-u", "critical"]
    try:
        subprocess.run(befehl + [titel, text], check=False, timeout=10)
    except (OSError, subprocess.SubprocessError):
        pass


def ironbeam_pids():
    pids = []
    for pfad in glob.glob("/proc/[0-9]*/cmdline"):
        try:
            with open(pfad, "rb") as f:
                zeile = f.read().replace(b"\0", b" ").decode("utf-8", "replace")
        except OSError:
            continue
        if MUSTER.search(zeile):
            pids.append(pfad.split("/")[2])
    return pids


def offene_verbindungen():
    """Sockets (inode) mit bestehender Verbindung zu einer Adresse außerhalb des PCs."""
    inodes = set()
    for datei in ("/proc/net/tcp", "/proc/net/tcp6"):
        try:
            with open(datei) as f:
                next(f)
                for zeile in f:
                    teile = zeile.split()
                    ziel, zustand, inode = teile[2], teile[3], teile[9]
                    if zustand != "01":  # 01 = ESTABLISHED
                        continue
                    adresse = ziel.split(":")[0]
                    if adresse in ("0100007F", "00000000000000000000000001000000",
                                   "0000000000000000FFFF00000100007F"):
                        continue  # 127.0.0.1 / ::1
                    inodes.add(inode)
        except OSError:
            pass
    return inodes


def eigener_stand():
    pids = ironbeam_pids()
    verbunden = False
    if pids:
        offen = offene_verbindungen()
        for pid in pids:
            for fd in glob.glob(f"/proc/{pid}/fd/*"):
                try:
                    ziel = os.readlink(fd)
                except OSError:
                    continue
                if ziel.startswith("socket:[") and ziel[8:-1] in offen:
                    verbunden = True
                    break
            if verbunden:
                break
    return {"app": "ironbeam-melder", "pc": ICH, "laeuft": bool(pids), "verbunden": verbunden}


def main():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
    sock.bind(("", PORT))
    sock.settimeout(1.0)
    andere = {}
    letzte_warnung = 0.0
    naechste_meldung = 0.0
    while True:
        jetzt = time.time()
        if jetzt >= naechste_meldung:
            ich = eigener_stand()
            try:
                sock.sendto(json.dumps(ich).encode(), ("255.255.255.255", PORT))
            except OSError:
                pass  # kein Netz: einfach später nochmal
            naechste_meldung = jetzt + ALLE
            # PCs, die sich nicht mehr melden, vergessen
            for pc in [p for p, d in andere.items() if jetzt - d["zeit"] > VERALTET]:
                if andere[pc].get("verbunden"):
                    melden("Ironbeam auf " + pc + " beendet",
                           "Der andere PC meldet kein Ironbeam mehr (oder ist aus).")
                del andere[pc]
            # beide gleichzeitig?
            doppelt = [p for p, d in andere.items() if d.get("laeuft")]
            if ich["laeuft"] and doppelt and jetzt - letzte_warnung > WARN_ABSTAND:
                melden("Ironbeam läuft auf zwei PCs!",
                       "Auch auf " + ", ".join(doppelt) + ". Nur auf einem PC anmelden, "
                       "sonst kann die Sitzung abbrechen.", dringend=True)
                letzte_warnung = jetzt
            try:
                with open(STAND + ".neu", "w") as f:
                    json.dump({"ich": ich, "andere": andere, "zeit": jetzt}, f)
                os.replace(STAND + ".neu", STAND)
            except OSError:
                pass
        try:
            daten, _ = sock.recvfrom(2048)
            nachricht = json.loads(daten.decode("utf-8", "replace"))
        except (socket.timeout, ValueError, OSError):
            continue
        if not isinstance(nachricht, dict) or nachricht.get("app") != "ironbeam-melder":
            continue
        pc = str(nachricht.get("pc", "?"))[:40]
        if pc == ICH:
            continue
        vorher = andere.get(pc, {})
        neu = {"laeuft": bool(nachricht.get("laeuft")),
               "verbunden": bool(nachricht.get("verbunden")), "zeit": time.time()}
        if neu["verbunden"] and not vorher.get("verbunden"):
            melden("Ironbeam ist auf " + pc + " verbunden",
                   "Dort ist Ironbeam offen und online (wahrscheinlich angemeldet).")
        elif vorher.get("laeuft") and not neu["laeuft"]:
            melden("Ironbeam auf " + pc + " geschlossen", "Du kannst dich hier anmelden.")
        andere[pc] = neu


if __name__ == "__main__":
    main()
