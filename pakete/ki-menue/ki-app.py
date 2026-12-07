#!/usr/bin/env python3
# ki-app: startet deine KI-Assistenten (für das KI-Menü neben der Uhr und das Dock).
#   ki-app              Liste als JSON (für das Menü)
#   ki-app open ID      öffnet die KI: echte App, wenn installiert, sonst das
#                       schlanke KI-Fenster (eigenes Profil, getrennt von Brave)
#   ki-app menu         das Menü als kleines Fenster (Dock-Symbol "KI").
#                       Nochmal klicken schließt es wieder.
#   ki-app list-text    Liste zum Lesen im Terminal
#
# Welche KIs drin sind, steht in einstellungen.nix (kiListe).
# Läuft nur kurz beim Klick, nichts im Hintergrund.
# HIER MUSST DU NICHTS ÄNDERN.
import json
import os
import shlex
import shutil
import subprocess
import sys
from pathlib import Path

LISTE = os.environ.get("KI_LISTE", "")
FENSTER = ["plasmawindowed", "org.nixosconfig.ki"]


def laden():
    try:
        return json.loads(Path(LISTE).read_text()).get("kis", [])
    except (OSError, ValueError):
        return []


def art(ki):
    befehl = shlex.split(ki.get("app") or "")
    return "app" if befehl and shutil.which(befehl[0]) else "fenster"


def starten(befehl):
    try:
        subprocess.Popen(befehl, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
    except OSError as fehler:
        sys.exit(f"Konnte {befehl[0]} nicht starten: {fehler}")


def fenster_zu():
    """Schließt das Menü-Fenster vom Dock (falls offen). True = war offen."""
    return subprocess.run(["pkill", "-f", "^plasmawindowed org.nixosconfig.ki( |$)"],
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0


def menue():
    if fenster_zu():
        return  # zweiter Klick aufs Dock-Symbol: zu
    if shutil.which(FENSTER[0]):
        starten(FENSTER)
    else:  # GNOME: dort sitzt das Menü oben rechts
        starten(["notify-send", "-a", "KI", "KI-Menü",
                 "Das KI-Menü ist oben rechts (Symbol mit der Schrift AI)."])


def oeffnen(ki_id):
    for ki in laden():
        if ki["id"] == ki_id:
            if art(ki) == "app":
                starten(shlex.split(ki["app"]))
            else:
                starten(["ki-fenster", LISTE, ki["id"]])
            return
    sys.exit(f"Unbekannte KI: {ki_id}. Erlaubt: " + ", ".join(k["id"] for k in laden()))


def main():
    befehl = sys.argv[1] if len(sys.argv) >= 2 else "json"
    if befehl == "open" and len(sys.argv) >= 3:
        fenster_zu()  # Fenster vom Dock nach dem Klick schließen
        oeffnen(sys.argv[2])
    elif befehl == "menu":
        menue()
    elif befehl in ("list-text", "list", "liste"):
        for ki in laden():
            print(f"{ki['id']:<12} {ki['name']:<14} {'echte App' if art(ki) == 'app' else 'KI-Fenster'}")
    else:
        kis = [{"id": k["id"], "name": k["name"], "zeichen": k["zeichen"], "farbe": k["farbe"],
                "art": art(k)} for k in laden()]
        print(json.dumps({"kis": kis}, ensure_ascii=False))


if __name__ == "__main__":
    main()
