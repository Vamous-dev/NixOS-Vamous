# Liste der installierten Android-Apps (Waydroid) für das Android-Menü neben der Uhr.
#
#   android-apps            gibt die Apps als JSON aus (Name, Paket, Symbol-Datei)
#   android-apps open PAKET startet die App (Android fährt dafür hoch, falls nötig)
#   android-apps store      öffnet den Play Store (neue Apps holen)
#   android-apps setup      Android einmalig einrichten (wie kindle-setup)
#   android-apps menu       das Menü als kleines Fenster (Dock-Symbol "Android-Apps").
#                           Nochmal klicken schließt es wieder.
#
# Waydroid legt für jede Android-App eine Datei waydroid.<paket>.desktop an
# (~/.local/share/applications) und das Logo unter ~/.local/share/waydroid/data/icons.
# Die bleiben auch liegen, wenn Android schläft. Darum muss Android zum Anzeigen
# NICHT laufen, nur zum Starten einer App.
# HIER MUSST DU NICHTS ÄNDERN.
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
DATEN = Path(os.environ.get("XDG_DATA_HOME", HOME / ".local/share"))
EINTRAEGE = DATEN / "applications"
SYMBOLE = DATEN / "waydroid/data/icons"
KINDLE = "com.amazon.kindle"
KINDLE_MERKER = HOME / ".local/state/nixos-config/kindle-eingerichtet"
STORE = "com.android.vending"

# Android-eigene Programme (Einstellungen, Dateien, Uhr ...) nicht zeigen.
# Der Play Store steht immer als LETZTE Kachel da (zum Installieren neuer Apps).
VERSTECKT = {
    STORE,
    "com.android.settings", "com.android.documentsui", "com.android.gallery3d",
    "com.android.contacts", "com.android.calendar", "com.android.deskclock",
    "com.android.camera2", "com.android.messaging", "com.android.dialer",
    "com.android.email", "com.android.music", "com.android.calculator2",
    "com.android.quicksearchbox", "com.android.inputmethod.latin",
    "com.android.traceur", "com.android.stk", "com.android.fmradio",
    "com.android.soundrecorder", "com.android.webview",
    "com.google.android.gms", "com.google.android.googlequicksearchbox",
    "com.google.android.setupwizard", "com.google.android.gsf",
    "org.lineageos.etar", "org.lineageos.jelly", "org.lineageos.eleven",
    "org.lineageos.recorder", "org.lineageos.aperture", "org.lineageos.glimpse",
    "org.lineageos.updater", "org.lineageos.twelve",
}


# Eigene Ausblend-Liste aus einstellungen.nix (androidAusblenden): Namen wie im Menü
# ("Kontakte") oder Paketnamen ("com.google.android.contacts"), Groß/klein egal.
AUSBLENDEN = {x.strip().lower() for x in os.environ.get("ANDROID_AUSBLENDEN", "").split("|") if x.strip()}


def lesen(datei):
    werte = {}
    try:
        for zeile in datei.read_text(errors="replace").splitlines():
            if zeile.startswith("[") and werte:
                break  # nur der Hauptabschnitt, nicht die "Actions"
            if "=" in zeile and not zeile.startswith("#"):
                k, v = zeile.split("=", 1)
                werte.setdefault(k.strip(), v.strip())
    except OSError:
        pass
    return werte


def apps():
    gefunden = {}
    for datei in sorted(EINTRAEGE.glob("waydroid.*.desktop")):
        paket = datei.name[len("waydroid."):-len(".desktop")]
        if paket in VERSTECKT or paket.startswith("org.lineageos."):
            continue
        werte = lesen(datei)
        if werte.get("NoDisplay", "").lower() == "true" or werte.get("Hidden", "").lower() == "true":
            continue
        symbol = werte.get("Icon", "")
        if not symbol.startswith("/") or not Path(symbol).is_file():
            symbol = str(SYMBOLE / f"{paket}.png")
        if not Path(symbol).is_file():
            symbol = ""
        name = werte.get("Name") or paket
        if paket.lower() in AUSBLENDEN or name.lower() in AUSBLENDEN:
            continue
        gefunden[paket] = {"paket": paket, "name": name, "symbol": symbol}
    # Kindle ist eingerichtet, Android hat aber noch keinen Eintrag geschrieben
    if KINDLE not in gefunden and KINDLE_MERKER.exists():
        logo = SYMBOLE / f"{KINDLE}.png"
        gefunden[KINDLE] = {"paket": KINDLE, "name": "Kindle", "symbol": str(logo) if logo.is_file() else ""}
    liste = sorted(gefunden.values(), key=lambda a: a["name"].lower())
    logo = SYMBOLE / f"{STORE}.png"
    liste.append({"paket": STORE, "name": "Play Store", "symbol": str(logo) if logo.is_file() else "", "store": True})
    return liste


FENSTER = ["plasmawindowed", "org.nixosconfig.android"]


def fenster_zu():
    """Schließt das Menü-Fenster vom Dock (falls offen). True = war offen."""
    return subprocess.run(["pkill", "-f", "^plasmawindowed org.nixosconfig.android"],
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0


def menue():
    if fenster_zu():
        return  # zweiter Klick aufs Dock-Symbol: zu
    if shutil.which(FENSTER[0]):
        starten(FENSTER)
    else:  # GNOME: dort sitzt das Menü oben rechts
        starten(["notify-send", "-a", "Android", "Android-Apps",
                 "Das Android-Menü ist oben rechts (grünes App-Raster)."])


def starten(befehl):
    try:
        subprocess.Popen(befehl, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
    except OSError as fehler:
        sys.exit(f"Konnte {befehl[0]} nicht starten: {fehler}")


def oeffnen(paket):
    if paket == KINDLE:
        starten(["kindle"])  # Kindle hat eigene Einrichtung und Tastatur-Fix
        return
    name = lesen(EINTRAEGE / f"waydroid.{paket}.desktop").get("Name") or paket
    starten(["android-start", paket, name])


def main():
    if len(sys.argv) >= 2 and sys.argv[1] in ("open", "store", "setup"):
        fenster_zu()  # Fenster vom Dock nach dem Klick schließen
    if len(sys.argv) >= 3 and sys.argv[1] == "open":
        paket = sys.argv[2]
        if not all(c.isalnum() or c in "._" for c in paket):
            sys.exit("Ungültiger Paketname")
        oeffnen(paket)
    elif len(sys.argv) >= 2 and sys.argv[1] == "store":
        starten(["android-start", STORE, "Play Store"])
    elif len(sys.argv) >= 2 and sys.argv[1] == "menu":
        menue()
    elif len(sys.argv) >= 2 and sys.argv[1] == "setup":
        starten(["konsole", "-e", "kindle-setup"])
    else:
        print(json.dumps({
            "eingerichtet": Path("/var/lib/waydroid/waydroid.cfg").is_file(),
            "apps": apps(),
        }, ensure_ascii=False))


main()
