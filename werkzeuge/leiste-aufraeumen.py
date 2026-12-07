"""Symbole neben der Uhr (KDE-Systembereich) dauerhaft aufräumen.

Aufruf (von dock-reset):
  leiste-aufraeumen.py pruefen PLAN.json   ermittelt, was zu tun ist, gibt Text aus;
                                           letzte Zeile AENDERUNG oder GLEICH
  leiste-aufraeumen.py schreiben PLAN.json schreibt den Plan in die Plasma-Konfiguration
                                           (nur aufrufen, während plasmashell beendet ist)

Umgebung: LEISTE_NAMEN (JSON-Liste aus leisteAusblenden), LEISTE_RAUS (JSON-Liste
von Miniprogrammen, die ganz aus dem Systembereich sollen).

Warum so: Plasma hält seine Einstellungen im Speicher und schreibt sie beim Beenden
zurück. Änderungen per Plasma-Skript gingen dadurch verloren. Darum wird die Datei
direkt bearbeitet, während plasmashell kurz aus ist.

Programme mit eigenem Symbol (Bitwarden, Claude, Ferdium ...) werden über ihre
Kennung abgeschaltet ("disabledStatusNotifiers"): Dann zeigt Plasma sie gar nicht,
auch nicht im Pfeil-Menü. Electron-Programme melden alle "chrome_status_icon_1";
Plasma 6.8 unterscheidet sie als "chrome_status_icon_1@<Programm>", genau wie hier.
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

DATEI = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "plasma-org.kde.plasma.desktop-appletsrc"


def busctl(*args):
    try:
        r = subprocess.run(["busctl", "--user", "-j", *args], capture_output=True, text=True, timeout=5)
        if r.returncode != 0:
            return None
        return json.loads(r.stdout).get("data")
    except Exception:
        return None


def eigenschaft(dienst, pfad, name):
    wert = busctl("get-property", dienst, pfad, "org.kde.StatusNotifierItem", name)
    return wert if isinstance(wert, str) else ""


def programmname(pid):
    """Wie Plasma: .asar-Pfad im Aufruf → dessen Ordnername, sonst /proc/PID/comm."""
    try:
        teile = Path(f"/proc/{pid}/cmdline").read_bytes().split(b"\0")
        for t in teile:
            if t.endswith(b".asar"):
                return Path(t.decode(errors="replace")).parent.name, b" ".join(teile).decode(errors="replace")
        befehl = b" ".join(teile).decode(errors="replace")
    except OSError:
        befehl = ""
    try:
        return Path(f"/proc/{pid}/comm").read_text().strip(), befehl
    except OSError:
        return "", befehl


def symbole():
    """Alle Programme, die gerade ein Symbol neben der Uhr haben."""
    eintraege = busctl("get-property", "org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher",
                       "org.kde.StatusNotifierWatcher", "RegisteredStatusNotifierItems") or []
    liste = []
    for e in eintraege:
        dienst, _, pfad = e.partition("/")
        pfad = "/" + pfad if pfad else "/StatusNotifierItem"
        kennung = eigenschaft(dienst, pfad, "Id")
        titel = eigenschaft(dienst, pfad, "Title")
        pid = busctl("call", "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
                     "GetConnectionUnixProcessID", "s", dienst)
        pid = pid[0] if isinstance(pid, list) and pid else None
        prog, befehl = programmname(pid) if pid else ("", "")
        plasma_id = kennung
        if kennung.startswith("chrome_status_icon_") and prog:
            plasma_id = f"{kennung}@{prog}"
        if kennung.startswith("dropbox-client-"):
            plasma_id = "dropbox-client-PID"
        liste.append({"id": plasma_id, "kennung": kennung, "titel": titel, "programm": prog, "befehl": befehl})
    return liste


def gesucht(s, namen):
    felder = [s["kennung"], s["titel"], s["programm"]]
    befehl = s["befehl"].lower()
    for n in namen:
        k = n.lower()
        if any(k in f.lower() for f in felder if f):
            return n
        if f"/{k}" in befehl or f"-{k}" in befehl or f".{k}" in befehl:
            return n
    return None


# ── KDE-Konfigurationsdatei (Gruppen wie [Containments][12][General]) ──

def lesen():
    gruppen, reihenfolge, aktuell = {}, [], None
    for zeile in DATEI.read_text(encoding="utf-8", errors="replace").splitlines():
        if zeile.strip().startswith("[") and zeile.strip().endswith("]"):
            zeile = zeile.strip()
            aktuell = zeile
            if aktuell not in gruppen:
                gruppen[aktuell] = []
                reihenfolge.append(aktuell)
        elif aktuell is not None:
            gruppen[aktuell].append(zeile)
        else:
            gruppen.setdefault("", []).append(zeile)
            if "" not in reihenfolge:
                reihenfolge.insert(0, "")
    return gruppen, reihenfolge


def wert(zeilen, schluessel):
    for z in zeilen:
        if z.startswith(schluessel + "="):
            return [x for x in z[len(schluessel) + 1:].split(",") if x]
    return []


def setzen(zeilen, schluessel, liste):
    neu = f"{schluessel}={','.join(liste)}"
    for i, z in enumerate(zeilen):
        if z.startswith(schluessel + "="):
            zeilen[i] = neu
            return
    # vor den Leerzeilen am Gruppenende einfügen
    i = len(zeilen)
    while i > 0 and zeilen[i - 1] == "":
        i -= 1
    zeilen.insert(i, neu)


def systray_gruppen(gruppen):
    """Einstellungs-Gruppen ([...][General]) aller Systembereiche.

    Plasma 6.8: Der Symbolbereich ist selbst ein Miniprogramm in der Leiste,
    [Containments][P][Applets][A] mit plugin=org.kde.plasma.systemtray; seine
    Einstellungen stehen in [Containments][P][Applets][A][General], seine eigenen
    Miniprogramme in [Containments][P][Applets][A][Applets][N].
    Ältere Plasma-Versionen: eigener Bereich [Containments][N] mit
    plugin=org.kde.plasma.private.systemtray."""
    ergebnis = []
    for g, zeilen in gruppen.items():
        if not g.startswith("[Containments]"):
            continue
        plug = {z.strip().replace(" ", "") for z in zeilen}
        if "plugin=org.kde.plasma.systemtray" in plug and re.fullmatch(r"\[Containments\]\[\d+\]\[Applets\]\[\d+\]", g):
            ergebnis.append(g + "[General]")
        elif "plugin=org.kde.plasma.private.systemtray" in plug and re.fullmatch(r"\[Containments\]\[\d+\]", g):
            ergebnis.append(g + "[General]")
    return ergebnis


def aufbau(gruppen):
    """Nur zur Fehlersuche: Gruppen und plugin=-Zeilen, nichts Persönliches."""
    zeilen = []
    for g, inhalt in gruppen.items():
        if g.startswith("[Containments]") and g.count("][") <= 5:
            plug = [z for z in inhalt if z.strip().startswith("plugin=")]
            zeilen.append(f"   {g} {' '.join(plug)}")
    return "\n".join(zeilen[:60])


def anwenden(plan, gruppen, reihenfolge):
    """Wendet den Plan an. Gibt True zurück, wenn sich etwas ändert."""
    geaendert = False
    raus = plan["raus"]

    def ist_raus(x):
        return x in raus or re.search(r"contact", x, re.I)

    for g in systray_gruppen(gruppen):
        if g not in gruppen:
            gruppen[g] = [""]
            reihenfolge.append(g)
        z = gruppen[g]
        alt = {k: wert(z, k) for k in ("shownItems", "hiddenItems", "extraItems", "knownItems", "disabledStatusNotifiers")}
        neu = {k: list(v) for k, v in alt.items()}
        weg = set(plan["verstecken"]) | set(plan["abschalten"])
        neu["shownItems"] = [x for x in alt["shownItems"] if x not in weg and not ist_raus(x)]
        neu["hiddenItems"] = alt["hiddenItems"] + [x for x in plan["verstecken"] if x not in alt["hiddenItems"]]
        neu["disabledStatusNotifiers"] = alt["disabledStatusNotifiers"] + [
            x for x in plan["abschalten"] if x not in alt["disabledStatusNotifiers"]]
        neu["extraItems"] = [x for x in alt["extraItems"] if not ist_raus(x)]
        # knownItems behalten, damit Plasma ein entferntes Miniprogramm nicht neu einschaltet
        for x in plan["raus"]:
            if x not in neu["knownItems"]:
                neu["knownItems"].append(x)
        for k in neu:
            if neu[k] != alt[k]:
                setzen(z, k, neu[k])
                geaendert = True
        # eingebettete Miniprogramme, die raus sollen, ganz entfernen
        basis = g[: -len("[General]")]
        for a in [x for x in list(gruppen) if x.startswith(basis + "[Applets][")]:
            m = re.match(re.escape(basis + "[Applets][") + r"(\d+)\]$", a)
            if a in gruppen and m and any(ist_raus(p.strip()[len("plugin="):]) for p in gruppen[a] if p.strip().startswith("plugin=")):
                nummer = m.group(1)
                vorne = f"{basis}[Applets][{nummer}]"
                for x in [x for x in list(gruppen) if x == vorne or x.startswith(vorne + "[")]:
                    del gruppen[x]
                    reihenfolge.remove(x)
                geaendert = True
    # Miniprogramme, die raus sollen, aber direkt in der Leiste stehen (früher landeten
    # z. B. Proton-Menü und Co. dort, weil Plasma 6.8 keinen eigenen Systembereich mehr hat)
    for a in [x for x in list(gruppen) if re.fullmatch(r"\[Containments\]\[\d+\]\[Applets\]\[\d+\]", x)]:
        if a not in gruppen:
            continue
        plugins = [p.strip()[len("plugin="):] for p in gruppen[a] if p.strip().startswith("plugin=")]
        if not any(x in raus for x in plugins):
            continue
        for x in [x for x in list(gruppen) if x == a or x.startswith(a + "[")]:
            del gruppen[x]
            reihenfolge.remove(x)
        m = re.fullmatch(r"(\[Containments\]\[\d+\])\[Applets\]\[(\d+)\]", a)
        allg = m.group(1) + "[General]"
        if allg in gruppen:
            z = gruppen[allg]
            for i, zeile in enumerate(z):
                if zeile.startswith("AppletOrder="):
                    ids = [x for x in zeile[len("AppletOrder="):].split(";") if x and x != m.group(2)]
                    z[i] = "AppletOrder=" + ";".join(ids)
        geaendert = True
    return geaendert


def speichern(gruppen, reihenfolge):
    teile = []
    for g in reihenfolge:
        if g:
            teile.append(g)
        teile.extend(gruppen[g])
    text = "\n".join(teile)
    if not text.endswith("\n"):
        text += "\n"
    tmp = DATEI.with_suffix(".nixos-tmp")
    tmp.write_text(text, encoding="utf-8")
    tmp.replace(DATEI)


def main():
    modus, planpfad = sys.argv[1], Path(sys.argv[2])
    if modus == "pruefen":
        namen = json.loads(os.environ.get("LEISTE_NAMEN", "[]"))
        raus = json.loads(os.environ.get("LEISTE_RAUS", "[]"))
        laufend = symbole()
        abschalten, gefunden = [], []
        for s in laufend:
            n = gesucht(s, namen)
            if n:
                abschalten.append(s["id"])
                gefunden.append(s["id"])
        # Miniprogramme (org.kde.plasma.battery ...) ins Pfeil-Menü
        verstecken = [n for n in namen if "." in n]
        plan = {"verstecken": verstecken, "abschalten": abschalten, "raus": raus}
        planpfad.write_text(json.dumps(plan))
        if laufend:
            print("Symbole neben der Uhr gerade:")
            for s in laufend:
                print(f"   {s['titel'] or s['kennung']}  ({s['id']})")
        if gefunden:
            print("Ausgeblendet (auch wenn sie laufen): " + ", ".join(gefunden))
        if not DATEI.exists():
            print("GLEICH")
            return
        gruppen, reihenfolge = lesen()
        anzahl = len(systray_gruppen(gruppen))
        if anzahl == 0:
            print(f"Kein Systembereich in {DATEI} gefunden. Aufbau der Datei:")
            print(aufbau(gruppen))
            print("FEHLER")
            return
        print("AENDERUNG" if anwenden(plan, gruppen, reihenfolge) else "GLEICH")
    elif modus == "schreiben":
        plan = json.loads(planpfad.read_text())
        gruppen, reihenfolge = lesen()
        if anwenden(plan, gruppen, reihenfolge):
            speichern(gruppen, reihenfolge)
            print("GESCHRIEBEN")
        else:
            print("GLEICH")


if __name__ == "__main__":
    main()
