#!/usr/bin/env python3
# ki-app: startet deine KI-Assistenten (für das KI-Menü neben der Uhr und das Dock).
#   ki-app              Liste als JSON (für das Menü)
#   ki-app open ID      öffnet die KI: echte App, wenn installiert, sonst das
#                       schlanke KI-Fenster (eigenes Profil, getrennt von Brave)
#   ki-app menu         das Menü als kleines Fenster (Dock-Symbol "KI").
#                       Nochmal klicken schließt es wieder.
#   ki-app list-text    Liste zum Lesen im Terminal
#   ki-app logos        holt die echten Logos neu (macht das Menü sonst selbst, einmal)
#
# Logos: bekannte KIs haben ihr echtes Logo fest dabei (pakete/ki-logos.nix).
# Sonst: Symbol der echten App (aus ihrem Startmenü-Eintrag), sonst holt ki-app
# einmal das Logo von der Seite (~/.local/share/ki-fenster/logos, nur auf diesem PC).
# Welche KIs drin sind, steht in einstellungen.nix (kiListe).
# Läuft nur kurz beim Klick, nichts im Hintergrund.
# HIER MUSST DU NICHTS ÄNDERN.
import json
import os
import shlex
import shutil
import subprocess
import sys
import time
import urllib.request
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin, urlparse

LISTE = os.environ.get("KI_LISTE", "")
FENSTER = ["plasmawindowed", "org.nixosconfig.ki"]
DATEN = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
LOGOS = DATEN / "ki-fenster" / "logos"
ENDUNGEN = (".png", ".svg", ".ico", ".jpg", ".webp")
NEU_VERSUCHEN = 24 * 3600  # fehlendes Logo höchstens einmal am Tag neu holen
AGENT = ("Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/605.1.15 "
         "(KHTML, like Gecko) Version/18.0 Safari/605.1.15")


def laden():
    try:
        return json.loads(Path(LISTE).read_text()).get("kis", [])
    except (OSError, ValueError):
        return []


def app_befehl(ki):
    befehl = shlex.split(ki.get("app") or "")
    return befehl if befehl and shutil.which(befehl[0]) else []


def art(ki):
    return "app" if app_befehl(ki) else "fenster"


# ── Logos ────────────────────────────────────────────────────────────

def datenordner():
    ordner = [DATEN]
    for d in (os.environ.get("XDG_DATA_DIRS") or "/run/current-system/sw/share").split(":"):
        if d:
            ordner.append(Path(d))
    return ordner


def symbol_da(name):
    """Gibt es ein Symbol mit diesem Namen im Symbol-Thema (oder ist es ein Pfad)?"""
    if name.startswith("/"):
        return Path(name).exists()
    for d in datenordner():
        if (d / "icons" / "hicolor").is_dir() and any((d / "icons" / "hicolor").glob(f"*/apps/{name}.*")):
            return True
        if (d / "pixmaps").is_dir() and any((d / "pixmaps").glob(f"{name}.*")):
            return True
    return False


def app_symbol(befehl):
    """Symbol aus dem Startmenü-Eintrag der echten App (passend zum Befehl)."""
    ziel = Path(befehl[0]).name
    for d in datenordner():
        apps = d / "applications"
        if not apps.is_dir():
            continue
        for datei in apps.glob("*.desktop"):
            if datei.name.startswith(("nixos-ki-", "ki-apps")):
                continue
            try:
                text = datei.read_text(errors="ignore")
            except OSError:
                continue
            exe = symbol = ""
            for zeile in text.splitlines():
                if zeile.startswith("Exec=") and not exe:
                    teile = zeile[5:].split()
                    exe = Path(teile[0]).name if teile else ""
                elif zeile.startswith("Icon=") and not symbol:
                    symbol = zeile[5:].strip()
            if exe == ziel and symbol and symbol_da(symbol):
                return symbol
    return ""


def logo_datei(ki_id):
    for endung in ENDUNGEN:
        p = LOGOS / f"{ki_id}{endung}"
        if p.exists() and p.stat().st_size > 0:
            return p
    return None


class Symbole(HTMLParser):
    """Sucht <link rel="apple-touch-icon|icon" href=... sizes=...> im Kopf der Seite."""

    def __init__(self):
        super().__init__()
        self.funde = []

    def handle_starttag(self, tag, attrs):
        if tag != "link":
            return
        a = dict(attrs)
        rel = (a.get("rel") or "").lower()
        if not a.get("href") or "icon" not in rel or "mask" in rel:
            return
        groesse = 0
        for s in (a.get("sizes") or "").split():
            try:
                groesse = max(groesse, int(s.lower().split("x")[0]))
            except ValueError:
                pass
        if "apple-touch-icon" in rel and not groesse:
            groesse = 180
        if (a.get("type") or "").endswith("svg+xml") or a["href"].split("?")[0].endswith(".svg"):
            groesse = 512  # Vektor ist immer scharf
        self.funde.append((groesse, a["href"]))


def holen(url, grenze=2_000_000):
    anfrage = urllib.request.Request(url, headers={"User-Agent": AGENT, "Accept": "*/*"})
    with urllib.request.urlopen(anfrage, timeout=8) as antwort:
        return antwort.read(grenze)


def endung_fuer(daten):
    if daten[:8] == b"\x89PNG\r\n\x1a\n":
        return ".png"
    if daten[:4] == b"\x00\x00\x01\x00":
        return ".ico"
    if daten[:3] == b"\xff\xd8\xff":
        return ".jpg"
    if daten[:4] == b"RIFF" and daten[8:12] == b"WEBP":
        return ".webp"
    if b"<svg" in daten[:2000]:
        return ".svg"
    return ""


def logo_speichern(ki_id, daten):
    endung = endung_fuer(daten)
    if not endung or len(daten) < 100:
        return False
    LOGOS.mkdir(parents=True, exist_ok=True)
    for alt in ENDUNGEN:
        (LOGOS / f"{ki_id}{alt}").unlink(missing_ok=True)
    (LOGOS / f"{ki_id}{endung}").write_bytes(daten)
    return True


def logo_holen(ki):
    """Holt das größte Logo der Seite. Klappt es nicht, bleibt das farbige Feld."""
    seite = ki.get("logoSeite") or ki["url"]
    kandidaten = []
    try:
        p = Symbole()
        p.feed(holen(seite, 600_000).decode("utf-8", "ignore"))
        kandidaten = [urljoin(seite, h) for _, h in sorted(p.funde, reverse=True)]
    except Exception:  # noqa: BLE001 - Seite gesperrt/offline: dann Standardpfade
        pass
    basis = f"{urlparse(seite).scheme}://{urlparse(seite).netloc}"
    kandidaten += [basis + "/apple-touch-icon.png", basis + "/favicon.svg", basis + "/favicon.ico"]
    for url in kandidaten:
        try:
            if logo_speichern(ki["id"], holen(url)):
                return True
        except Exception:  # noqa: BLE001
            continue
    return False


def logos_holen(alle=False):
    LOGOS.mkdir(parents=True, exist_ok=True)
    for ki in laden():
        if not alle and symbol(ki):
            continue
        marker = LOGOS / f".{ki['id']}.versucht"
        if not alle and marker.exists() and time.time() - marker.stat().st_mtime < NEU_VERSUCHEN:
            continue
        marker.touch()
        if logo_holen(ki):
            marker.unlink(missing_ok=True)
            if alle:
                print(f"{ki['name']}: Logo geholt")
        elif alle:
            print(f"{ki['name']}: kein Logo gefunden (Seite gesperrt?). Es kommt beim ersten Öffnen im KI-Fenster.")


def symbol(ki):
    """Was das Menü als Bild zeigt: Symbolname oder Dateipfad ("" = farbiges Feld)."""
    # 1. fest mitgeliefertes echtes Logo (pakete/ki-logos.nix), immer zuverlässig
    if ki.get("logo") and symbol_da(ki["logo"]):
        return ki["logo"]
    # „ChatGPT ohne Konto“ zeigt das Symbol der ChatGPT-App (symbolApp)
    befehl = app_befehl(ki) or app_befehl({"app": ki.get("symbolApp") or ""})
    if befehl:
        s = app_symbol(befehl)
        if s:
            return s
    datei = logo_datei(ki["id"])
    return str(datei) if datei else ""


def fehlende_logos_im_hintergrund(liste):
    """Fehlt ein Logo, holt ein kurzer Extra-Lauf es (einmal), das Menü wartet nicht."""
    for ki in liste:
        if ki["symbol"]:
            continue
        marker = LOGOS / f".{ki['id']}.versucht"
        if marker.exists() and time.time() - marker.stat().st_mtime < NEU_VERSUCHEN:
            continue
        starten([sys.executable, "-I", os.path.abspath(__file__), "logos-still"])
        return


# ── Starten ──────────────────────────────────────────────────────────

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
                 "Das KI-Menü ist oben rechts (Symbol mit dem Roboterkopf)."])


def oeffnen(ki_id):
    for ki in laden():
        if ki["id"] == ki_id:
            befehl = app_befehl(ki)
            starten(befehl if befehl else ["ki-fenster", LISTE, ki["id"]])
            return
    sys.exit(f"Unbekannte KI: {ki_id}. Erlaubt: " + ", ".join(k["id"] for k in laden()))


def main():
    befehl = sys.argv[1] if len(sys.argv) >= 2 else "json"
    if befehl == "open" and len(sys.argv) >= 3:
        fenster_zu()  # Fenster vom Dock nach dem Klick schließen
        oeffnen(sys.argv[2])
    elif befehl == "menu":
        menue()
    elif befehl == "logos":
        logos_holen(alle=True)
    elif befehl == "logos-still":
        logos_holen()
    elif befehl in ("list-text", "list", "liste"):
        for ki in laden():
            name = ki["name"] + (f" ({ki['hinweis']})" if ki.get("hinweis") else "")
            print(f"{ki['id']:<14} {name:<24} {'echte App' if art(ki) == 'app' else 'KI-Fenster'}")
    else:
        aus = [{"id": k["id"], "name": k["name"], "zeichen": k["zeichen"], "farbe": k["farbe"],
                "art": art(k), "hinweis": k.get("hinweis") or "", "symbol": symbol(k)} for k in laden()]
        print(json.dumps({"kis": aus}, ensure_ascii=False))
        sys.stdout.flush()
        fehlende_logos_im_hintergrund(aus)


if __name__ == "__main__":
    main()
