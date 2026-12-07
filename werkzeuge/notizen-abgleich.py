"""Gleicht den Notizen-Tab der Befehls-Notiz mit EINER Notiz in Standard Notes ab.

Es wird nur die Notiz mit dem Titel "PC-Notizblock" angefasst, nie eine andere,
und es wird nie etwas gelöscht. Haben sich PC und Handy beide geändert, bleiben
beide Fassungen erhalten (untereinander). Jede überschriebene Fassung wird vorher
in ~/.local/state/nixos-config/notizen-sicherung abgelegt.

Aufruf (vom Widget):
  notizen-abgleich status              → {"aktiv": true, "verbunden": true/false}
  notizen-abgleich abgleich <Text>     → {"ok": true, "text": ..., "geaendert": ..., "zeit": ...}
Der Text kommt %XX-kodiert (encodeURIComponent).
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.parse

TITEL = "PC-Notizblock"
SN = os.environ.get("NOTIZEN_SN", "sn")
HOME = os.path.expanduser("~")
SITZUNG = os.environ.get("NOTIZEN_SITZUNG", HOME + "/.config/nixos-config/standardnotes-session")
STAND_ORDNER = os.environ.get("NOTIZEN_STAND", HOME + "/.local/state/nixos-config")
STAND = STAND_ORDNER + "/notizen-abgleich.json"
SICHERUNG = STAND_ORDNER + "/notizen-sicherung"
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


class Fehler(Exception):
    pass


def sn(*args):
    try:
        p = subprocess.run(
            [SN, "--session-file", SITZUNG, "--use-session", *args],
            stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=120,
        )
    except FileNotFoundError:
        raise Fehler("Das Programm sn fehlt.")
    except subprocess.TimeoutExpired:
        raise Fehler("Standard Notes antwortet nicht (Zeit abgelaufen).")
    aus = ANSI.sub("", p.stdout)
    if p.returncode != 0:
        zeilen = [z for z in ANSI.sub("", p.stderr + "\n" + aus).splitlines() if z.strip()]
        raise Fehler(zeilen[-1][:200] if zeilen else "sn ist fehlgeschlagen.")
    return aus


def holen():
    """Text der Notiz in Standard Notes, oder None, wenn es sie noch nicht gibt."""
    aus = sn("get", "note", "--title", TITEL, "--output", "json")
    start = aus.find("{")
    if start < 0:
        if "no matches" in aus or not aus.strip():
            return None
        raise Fehler("Unerwartete Antwort von sn: " + aus.strip()[:120])
    try:
        daten = json.loads(aus[start:])
    except ValueError:
        raise Fehler("Antwort von sn nicht lesbar.")
    treffer = [
        n for n in (daten.get("items") or [])
        if (n.get("content") or {}).get("title") == TITEL
        and not (n.get("content") or {}).get("trashed")
    ]
    if not treffer:
        return None
    if len(treffer) > 1:
        raise Fehler('Es gibt mehrere Notizen namens "%s". Bitte in Standard Notes eine umbenennen.' % TITEL)
    return (treffer[0].get("content") or {}).get("text") or ""


def senden(text, gibt_es):
    ordner = os.environ.get("XDG_RUNTIME_DIR") or None
    fd, pfad = tempfile.mkstemp(prefix="notizblock-", suffix=".txt", dir=ordner)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
        args = ["add", "note", "--title", TITEL, "--file", pfad]
        if gibt_es:
            args.append("--replace")
        sn(*args)
    finally:
        try:
            os.unlink(pfad)
        except OSError:
            pass


def sichern(name, text):
    """Fassung ablegen, bevor sie überschrieben wird. Die neuesten 40 bleiben."""
    if not text or not text.strip():
        return
    try:
        os.makedirs(SICHERUNG, mode=0o700, exist_ok=True)
        with open("%s/%s-%s.txt" % (SICHERUNG, time.strftime("%Y-%m-%d_%H-%M-%S"), name), "w", encoding="utf-8") as f:
            f.write(text)
        alle = sorted(os.listdir(SICHERUNG))
        for alt in alle[:-40]:
            os.unlink(SICHERUNG + "/" + alt)
    except OSError:
        pass


def basis_lesen():
    try:
        with open(STAND, encoding="utf-8") as f:
            return json.load(f).get("basis")
    except (OSError, ValueError):
        return None


def basis_schreiben(text):
    os.makedirs(STAND_ORDNER, exist_ok=True)
    tmp = STAND + ".neu"
    with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
        json.dump({"basis": text}, f)
    os.replace(tmp, STAND)


def beide(lokal, fern):
    return "%s\n\n----- vom Handy, %s -----\n%s" % (lokal.rstrip("\n"), time.strftime("%d.%m. %H:%M"), fern)


def abgleich(lokal):
    basis = basis_lesen()
    fern = holen()
    leer = not lokal.strip()
    if fern is None:
        # Notiz gibt es in Standard Notes (noch) nicht: anlegen, wenn hier Text steht
        if not leer:
            senden(lokal, False)
        ziel = lokal
    elif fern == lokal:
        ziel = lokal
    elif basis is not None and lokal == basis:
        ziel = fern  # nur das Handy hat geändert
    elif leer:
        ziel = fern  # hier steht nichts: nie mit Leerem überschreiben
    elif basis is not None and fern == basis:
        sichern("handy", fern)
        senden(lokal, True)  # nur der PC hat geändert
        ziel = lokal
    else:
        # beide geändert (oder erster Abgleich mit zwei verschiedenen Texten): beides behalten
        sichern("handy", fern)
        ziel = beide(lokal, fern)
        senden(ziel, True)
    if ziel != lokal:
        sichern("pc", lokal)
    basis_schreiben(ziel)
    return {"ok": True, "text": ziel, "geaendert": ziel != lokal, "zeit": time.strftime("%H:%M")}


def main():
    befehl = sys.argv[1] if len(sys.argv) > 1 else ""
    if befehl == "status":
        print(json.dumps({"aktiv": True, "verbunden": os.path.isfile(SITZUNG) and os.path.getsize(SITZUNG) > 0}))
        return 0
    if befehl == "abgleich" and len(sys.argv) > 2:
        if not os.path.isfile(SITZUNG):
            print(json.dumps({"ok": False, "verbunden": False, "fehler": "nicht verbunden"}))
            return 0
        try:
            print(json.dumps(abgleich(urllib.parse.unquote(sys.argv[2]))))
        except Fehler as f:
            print(json.dumps({"ok": False, "verbunden": True, "fehler": str(f)}))
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
