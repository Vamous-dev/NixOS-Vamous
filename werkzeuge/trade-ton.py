"""trade-sound: schickt den Ton dieses PCs ZUSÄTZLICH an den Monitor-Ausgang der Elgato,
damit die Trade-Videos am Backup-PC Ton haben. Du hörst weiter ganz normal über dein
Headset (oder was gerade eingestellt ist); es wird nichts umgestellt.

Technik: pw-loopback nimmt das Signal des aktuellen Standard-Ausgangs ab (folgt ihm, wenn du
umschaltest) und spielt es zusätzlich auf dem HDMI/DisplayPort-Ausgang der Elgato ab.
Die Lautstärke deines Headsets ändert das Video nicht.

  trade-sound          Dienst (läuft automatisch)
  trade-sound choose   Ausgang der Elgato von Hand wählen (nur nötig, wenn er nicht
                       automatisch erkannt wird; die Meldung sagt dann Bescheid)
  trade-sound auto     Wahl wieder löschen, automatisch suchen
"""
import json
import os
import shutil
import subprocess
import sys
import time

MUSTER = ("elgato", "4k s", "game capture", "cam link")
WAHL = os.path.expanduser("~/.config/nixos-config/trade-ton-ausgang")


def melden(titel, text):
    print(time.strftime("%H:%M:%S"), f"{titel}: {text}", flush=True)
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "Trade-Aufnahme", titel, text], check=False)


def ausgaenge():
    try:
        roh = subprocess.run(["pactl", "-f", "json", "list", "sinks"], capture_output=True, text=True, timeout=10).stdout
        return json.loads(roh or "[]")
    except (OSError, ValueError, subprocess.SubprocessError):
        return []


def standard():
    try:
        return subprocess.run(["pactl", "get-default-sink"], capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def beschreibung(a):
    port = next((p for p in a.get("ports", []) if p.get("name") == a.get("active_port")), {})
    text = a.get("description", "")
    if port.get("description") and port["description"] not in text:
        text += " – " + port["description"]
    return text


def ist_bild_ausgang(a):
    name = (a.get("name", "") + " " + beschreibung(a)).lower()
    return "hdmi" in name or "displayport" in name


def ziel(liste):
    """Name des Elgato-Ausgangs: von Hand gewählt, sonst automatisch erkannt."""
    try:
        with open(WAHL) as f:
            gewaehlt = f.read().strip()
        if gewaehlt:
            return gewaehlt if any(a.get("name") == gewaehlt for a in liste) else None
    except OSError:
        pass
    for a in liste:
        text = (beschreibung(a) + " " + json.dumps(a.get("properties", {}))).lower()
        if ist_bild_ausgang(a) and any(m in text for m in MUSTER):
            return a["name"]
    return None


def waehlen():
    liste = [a for a in ausgaenge() if ist_bild_ausgang(a)] or ausgaenge()
    if not liste:
        print("Keine Ton-Ausgänge gefunden.")
        return 1
    print("Welcher Ausgang geht zur Elgato? (Monitor-Ausgänge des PCs)\n")
    for i, a in enumerate(liste, 1):
        print(f"  {i}  {beschreibung(a)}")
    print("\nTipp: Bei dem, der zur Elgato geht, steht oft der Name des Monitors dahinter.")
    try:
        nr = int(input("\nNummer eingeben und Enter: ").strip())
        name = liste[nr - 1]["name"]
    except (ValueError, IndexError, EOFError):
        print("Abgebrochen.")
        return 1
    os.makedirs(os.path.dirname(WAHL), exist_ok=True)
    with open(WAHL, "w") as f:
        f.write(name + "\n")
    print(f"Gespeichert. Ton geht ab jetzt zusätzlich an: {beschreibung(liste[nr - 1])}")
    subprocess.run(["systemctl", "--user", "restart", "trade-ton"], check=False)
    return 0


def dienst():
    prozess = None
    aktiv = ""
    gemeldet = ""
    while True:
        liste = ausgaenge()
        name = ziel(liste)
        # Nie in sich selbst zurückspielen (wenn du gerade über den Elgato-Monitor hörst)
        if name and name == standard():
            name = None
        if prozess and (prozess.poll() is not None or name != aktiv):
            prozess.terminate()
            try:
                prozess.wait(timeout=5)
            except subprocess.TimeoutExpired:
                prozess.kill()
            prozess, aktiv = None, ""
        if name and not prozess:
            prozess = subprocess.Popen([
                "pw-loopback", "-n", "trade-ton",
                "--capture-props", '{ stream.capture.sink = true node.description = "Trade-Ton" }',
                "--playback", name,
                "--playback-props", '{ node.dont-reconnect = true node.description = "Trade-Ton" }'])
            aktiv = name
            if gemeldet != name:
                melden("Ton geht auch zur Elgato", "Die Trade-Videos am Backup-PC haben jetzt Ton.")
                gemeldet = name
        elif not name and liste and gemeldet != "fehlt" and not os.path.exists(WAHL):
            melden("Ton zur Elgato: Ausgang nicht erkannt",
                   "Einmal im Terminal  trade-sound choose  eingeben und den Monitor-Ausgang der Elgato wählen.")
            gemeldet = "fehlt"
        time.sleep(10)


if __name__ == "__main__":
    befehl = sys.argv[1] if len(sys.argv) > 1 else ""
    if befehl in ("choose", "waehlen"):
        sys.exit(waehlen())
    if befehl == "auto":
        try:
            os.remove(WAHL)
        except OSError:
            pass
        subprocess.run(["systemctl", "--user", "restart", "trade-ton"], check=False)
        print("Wahl gelöscht, der Elgato-Ausgang wird wieder automatisch gesucht.")
        sys.exit(0)
    try:
        dienst()
    except KeyboardInterrupt:
        pass
