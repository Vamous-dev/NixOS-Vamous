#!/usr/bin/env python3
# news-wecker: Wirtschafts-News von Forex Factory (nur die wichtigen, Standard:
# rote US-News) mit Wecker X Minuten vorher. Für das Mini-Programm auf dem
# Schreibtisch, das Aufklapp-Menü und das App-Fenster „US-News“.
#
#   news-wecker               die Liste zum Lesen im Terminal
#   news-wecker json          alles als JSON (für Widget und App)
#   news-wecker wache         läuft im Hintergrund: holt die Liste alle 2 Stunden,
#                             klingelt rechtzeitig (Dienst news-wecker)
#   news-wecker holen         Liste jetzt neu holen (höchstens alle 5 Minuten)
#   news-wecker setze NAME WERT   Einstellung ändern (macht das Widget)
#   news-wecker stumm ID      Wecker für EIN Ereignis aus/an
#   news-wecker test          Ton und Meldung jetzt probieren
#   news-wecker ruhe          laufenden Ton sofort stoppen
#   news-wecker fenster       App-Fenster auf/zu (Dock-Symbol)
#
# Quelle: der offizielle Kalender-Export von Forex Factory (Wochen-Feed). Die
# Seite selbst wird nie geladen. Forex Factory sperrt, wer den Feed öfter als
# ein paar Mal in 5 Minuten holt, darum: höchstens alle 5 Minuten, sonst alle 2 Std.
# Einstellungen: ~/.config/nixos-config/news-wecker.json (macht das Widget für dich).
# Inoffiziell, kein Produkt von Forex Factory.
# HIER MUSST DU NICHTS ÄNDERN.
import hashlib
import json
import os
import signal
import subprocess
import sys
import threading
import time
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

FEED = os.environ.get("NEWS_FEED", "https://nfs.faireconomy.media/ff_calendar_thisweek.json")
HOME = Path.home()
EINST = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "nixos-config" / "news-wecker.json"
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache") / "news-wecker.json"
ZUSTAND = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "news-wecker"
TOENE = Path(os.environ.get("NEWS_TOENE", "/run/current-system/sw/share/sounds/freedesktop/stereo"))
TON_DATEI = {
    "wecker": "alarm-clock-elapsed.oga",
    "glocke": "bell.oga",
    "telefon": "phone-incoming-call.oga",
    "kurz": "complete.oga",
}
ALLE_2_STD = 2 * 3600
MIN_ABSTAND = 5 * 60
FEHLER_PAUSE = 15 * 60
ZU_SPAET = 3 * 60  # Wecker, die mehr als 3 Min. zu spät wären (PC war aus), fallen weg

GRUND = {
    "an": True,
    "minuten": 10,
    "zweite": 0,          # zweite Erinnerung X Min. vorher (0 = aus)
    "waehrungen": ["USD"],
    "wichtigkeit": ["High"],
    "ton": "wecker",
    "lautstaerke": 100,
    "wiederholen": 3,
    "stumm": [],
}


# ── Dateien ──────────────────────────────────────────────────────────

def lesen(pfad, sonst):
    try:
        return json.loads(Path(pfad).read_text())
    except (OSError, ValueError):
        return sonst


def schreiben(pfad, daten):
    pfad = Path(pfad)
    pfad.parent.mkdir(parents=True, exist_ok=True)
    tmp = pfad.with_suffix(".tmp")
    tmp.write_text(json.dumps(daten, ensure_ascii=False))
    tmp.replace(pfad)


def einstellungen():
    e = dict(GRUND)
    vorgabe = os.environ.get("NEWS_VORGABE")
    if vorgabe:
        e.update(lesen(vorgabe, {}))
    e.update(lesen(EINST, {}))
    return e


# ── Feed ─────────────────────────────────────────────────────────────

def eid(ev):
    return hashlib.sha1((ev.get("date", "") + ev.get("title", "") + ev.get("country", "")).encode()).hexdigest()[:10]


def holen(zwingend=False):
    """Holt den Feed, wenn nötig. Gibt (ok, meldung) zurück."""
    info = lesen(ZUSTAND / "abruf.json", {})
    jetzt = time.time()
    letzter = info.get("versuch", 0)
    if jetzt - letzter < MIN_ABSTAND:
        return False, "Gerade erst geholt, bitte 5 Minuten warten."
    if not zwingend:
        if info.get("fehler") and jetzt - letzter < FEHLER_PAUSE:
            return False, info["fehler"]
        if CACHE.exists() and jetzt - info.get("ok", 0) < ALLE_2_STD:
            return True, ""
    info["versuch"] = jetzt
    try:
        req = urllib.request.Request(FEED, headers={"User-Agent": "news-wecker (privat, NixOS)"})
        with urllib.request.urlopen(req, timeout=30) as r:
            daten = json.load(r)
        if not isinstance(daten, list):
            raise ValueError("unerwartetes Format")
        schreiben(CACHE, daten)
        info["ok"] = jetzt
        info.pop("fehler", None)
        schreiben(ZUSTAND / "abruf.json", info)
        return True, ""
    except Exception as fehler:  # noqa: BLE001
        text = f"Forex Factory nicht erreichbar ({fehler.__class__.__name__}). Ich zeige die letzte Liste."
        info["fehler"] = text
        schreiben(ZUSTAND / "abruf.json", info)
        return False, text


def ereignisse(e=None, alle=False):
    e = e or einstellungen()
    liste = []
    for ev in lesen(CACHE, []):
        if not isinstance(ev, dict):
            continue
        try:
            zeit = datetime.fromisoformat(ev["date"])
        except (KeyError, ValueError):
            continue
        land, wichtig = ev.get("country", ""), ev.get("impact", "")
        if not alle and (land not in e["waehrungen"] or wichtig not in e["wichtigkeit"]):
            continue
        i = eid(ev)
        liste.append({
            "id": i,
            "zeit": int(zeit.timestamp() * 1000),
            "waehrung": land,
            "titel": ev.get("title", ""),
            "wichtig": wichtig,
            "prognose": ev.get("forecast", "") or "",
            "vorher": ev.get("previous", "") or "",
            "stumm": i in e["stumm"],
        })
    liste.sort(key=lambda x: (x["zeit"], x["titel"]))
    return liste


# ── Klingeln ─────────────────────────────────────────────────────────

def ruhe():
    pid = lesen(ZUSTAND / "ton.json", {}).get("pid")
    if pid:
        try:
            os.killpg(pid, signal.SIGTERM)
        except OSError:
            pass
    try:
        (ZUSTAND / "ton.json").unlink()
    except OSError:
        pass


def klingeln(titel, text, e):
    ruhe()
    datei = TON_DATEI.get(e.get("ton"))
    if datei and (TOENE / datei).exists():
        vol = max(0.05, min(1.0, int(e.get("lautstaerke", 100)) / 100))
        mal = max(1, min(10, int(e.get("wiederholen", 3))))
        befehl = f'for i in $(seq {mal}); do pw-play --volume {vol} "{TOENE / datei}" || break; done'
        p = subprocess.Popen(["sh", "-c", befehl], start_new_session=True,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        schreiben(ZUSTAND / "ton.json", {"pid": p.pid})

    def meldung():
        # Bleibt stehen, bis du sie wegklickst; „Ton aus“ stoppt das Klingeln
        r = subprocess.run(["notify-send", "-u", "critical", "-a", "US-News", "-i", "nixos-news-wecker",
                            "-A", "ruhe=Ton aus", "--wait", titel, text],
                           capture_output=True, text=True, check=False)
        if r.stdout.strip() == "ruhe":
            ruhe()
    threading.Thread(target=meldung, daemon=True).start()


def uhrzeit(ms):
    return datetime.fromtimestamp(ms / 1000).strftime("%H:%M")


def pruefen(e):
    """Klingelt für fällige Ereignisse. Merkt sich, was schon geklingelt hat."""
    if not e["an"]:
        return
    jetzt = time.time() * 1000
    erledigt = set(lesen(ZUSTAND / "geklingelt.json", []))
    neu = False
    stufen = [("1", int(e["minuten"]))]
    if int(e.get("zweite") or 0) > 0:
        stufen.append(("2", int(e["zweite"])))
    faellig = {}
    for ev in ereignisse(e):
        if ev["stumm"]:
            continue
        for stufe, minuten in stufen:
            schluessel = f'{ev["id"]}-{stufe}'
            alarm = ev["zeit"] - minuten * 60000
            if schluessel in erledigt or jetzt < alarm:
                continue
            erledigt.add(schluessel)
            neu = True
            if jetzt - alarm <= ZU_SPAET * 1000 and jetzt < ev["zeit"]:
                faellig.setdefault((ev["zeit"], minuten), []).append(ev)
    for (zeit, minuten), evs in sorted(faellig.items()):
        rest = max(1, round((zeit - jetzt) / 60000))
        namen = "\n".join(f'{x["waehrung"]} · {x["titel"]}' for x in evs)
        klingeln(f"🔴 News in {rest} Min. ({uhrzeit(zeit)} Uhr)", namen, e)
    if neu:
        # Nur Schlüssel der letzten 14 Tage behalten
        aktuelle = {x["id"] for x in ereignisse(e, alle=True)}
        schreiben(ZUSTAND / "geklingelt.json", sorted(k for k in erledigt if k.split("-")[0] in aktuelle))


# ── Gemeinsamer Wecker Handy + PC (wecker-sync) ─────────────────────
# Ist der gemeinsame Wecker eingerichtet, trägt news-wecker die News dort ein und
# klingelt NICHT selbst: dann klingelt es auf PC und Handy, Aus auf einem Gerät
# schaltet beide aus. Sonst klingelt news-wecker wie bisher am PC.

def sync_aktiv():
    try:
        return subprocess.run(["wecker-sync", "status"], capture_output=True, timeout=20).returncode == 0
    except (OSError, subprocess.SubprocessError):
        return False


def sync_soll(e):
    """Welche Wecker im gemeinsamen Wecker stehen sollen: {id: (zeit_iso, titel, text)}."""
    soll = {}
    if not e["an"]:
        return soll
    jetzt = time.time() * 1000
    stufen = [("1", int(e["minuten"]))]
    if int(e.get("zweite") or 0) > 0:
        stufen.append(("2", int(e["zweite"])))
    gruppen = {}
    for ev in ereignisse(e):
        if not ev["stumm"]:
            gruppen.setdefault(ev["zeit"], []).append(ev)
    for zeit, evs in gruppen.items():
        for stufe, minuten in stufen:
            alarm = zeit - minuten * 60000
            if alarm <= jetzt:
                continue
            i = "news-" + hashlib.sha1("".join(x["id"] for x in evs).encode()).hexdigest()[:10] + "-" + stufe
            wann = datetime.fromtimestamp(alarm / 1000).astimezone().isoformat(timespec="seconds")
            titel = f"🔴 News in {minuten} Min. ({uhrzeit(zeit)} Uhr)"
            text = "\n".join(f'{x["waehrung"]} · {x["titel"]}' for x in evs)
            soll[i] = [wann, titel, text]
    return soll


def sync_abgleichen(e, zwingend=False):
    soll = sync_soll(e)
    alt = lesen(ZUSTAND / "sync.json", {})
    if not zwingend and soll == alt.get("soll"):
        return
    vorhanden = set(alt.get("soll", {}))
    if zwingend:
        try:
            r = subprocess.run(["wecker-sync", "list", "--prefix", "news-"], capture_output=True, text=True, timeout=30)
            vorhanden |= {x.get("id") for x in json.loads(r.stdout or "[]") if isinstance(x, dict)}
        except (OSError, ValueError, subprocess.SubprocessError):
            pass
    fehler = False
    for i, (wann, titel, text) in soll.items():
        if alt.get("soll", {}).get(i) == [wann, titel, text] and not zwingend:
            continue
        r = subprocess.run(["wecker-sync", "set", "--id", i, "--at", wann, "--title", titel, "--text", text],
                           capture_output=True, timeout=30, check=False)
        fehler |= r.returncode != 0
    for i in vorhanden - set(soll):
        subprocess.run(["wecker-sync", "remove", "--id", i], capture_output=True, timeout=30, check=False)
    if not fehler:
        schreiben(ZUSTAND / "sync.json", {"soll": soll, "zeit": time.time()})


def wache():
    e = einstellungen()
    ok, fehler = holen()
    if not ok and fehler and not CACHE.exists():
        subprocess.run(["notify-send", "-a", "US-News", "⚠ News-Wecker", fehler], check=False)
    # Verpasste Wecker (PC war aus) klingeln nicht nach, siehe ZU_SPAET
    sync, sync_geprueft, voll = False, 0, 0
    while True:
        try:
            e = einstellungen()
            holen()
            if time.time() - sync_geprueft > 300:  # alle 5 Min. schauen, ob eingerichtet
                sync, sync_geprueft = sync_aktiv(), time.time()
                schreiben(ZUSTAND / "handy.json", {"an": sync})
            if sync:
                zwingend = time.time() - voll > 3600  # stündlich alles abgleichen
                sync_abgleichen(e, zwingend)
                if zwingend:
                    voll = time.time()
            else:
                pruefen(e)
        except Exception as fehler:  # noqa: BLE001
            print("Fehler:", fehler, file=sys.stderr, flush=True)
        time.sleep(15 - time.time() % 15)


# ── Befehle für Widget und App ───────────────────────────────────────

def als_json():
    e = einstellungen()
    info = lesen(ZUSTAND / "abruf.json", {})
    stand = int(info.get("ok", 0) * 1000) or (int(CACHE.stat().st_mtime * 1000) if CACHE.exists() else 0)
    print(json.dumps({
        "einstellungen": {k: v for k, v in e.items() if k != "stumm"},
        "stand": stand,
        "fehler": info.get("fehler", ""),
        "handy": lesen(ZUSTAND / "handy.json", {}).get("an", False),
        "ereignisse": ereignisse(e),
    }, ensure_ascii=False))


ERLAUBT = {
    "an": bool, "minuten": int, "zweite": int, "lautstaerke": int, "wiederholen": int,
    "ton": str, "waehrungen": list, "wichtigkeit": list,
}
WAEHRUNGEN = {"USD", "EUR", "GBP", "JPY", "CAD", "AUD", "NZD", "CHF", "CNY", "All"}
STUFEN = {"High", "Medium", "Low"}


def setze(name, wert):
    if name not in ERLAUBT:
        sys.exit(f"Unbekannte Einstellung: {name}")
    art = ERLAUBT[name]
    if art is bool:
        neu = wert.lower() in ("1", "true", "an", "ja")
    elif art is int:
        grenzen = {"minuten": (1, 120), "zweite": (0, 60), "lautstaerke": (5, 100), "wiederholen": (1, 10)}[name]
        neu = max(grenzen[0], min(grenzen[1], int(wert)))
    elif art is list:
        gueltig = WAEHRUNGEN if name == "waehrungen" else STUFEN
        neu = [w for w in wert.split(",") if w in gueltig]
        if not neu:
            sys.exit("Mindestens eins muss ausgewählt bleiben.")
    else:
        if wert not in TON_DATEI and wert != "aus":
            sys.exit(f"Unbekannter Ton: {wert}")
        neu = wert
    eigene = lesen(EINST, {})
    eigene[name] = neu
    schreiben(EINST, eigene)


def stumm(i):
    eigene = lesen(EINST, {})
    liste = set(eigene.get("stumm", []))
    liste ^= {i}
    aktuelle = {x["id"] for x in ereignisse(alle=True)}
    eigene["stumm"] = sorted(x for x in liste if x in aktuelle or x == i)
    schreiben(EINST, eigene)


def fenster():
    befehl = ["plasmawindowed", "org.nixosconfig.news"]
    r = subprocess.run(["pkill", "-f", "^plasmawindowed org.nixosconfig.news"], check=False)
    if r.returncode != 0:
        subprocess.Popen(befehl, start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def als_text():
    e = einstellungen()
    liste = ereignisse(e)
    if not liste:
        print("Keine passenden News in dieser Woche (oder Liste noch nicht geholt: news-wecker holen).")
    tage = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
    for ev in liste:
        d = datetime.fromtimestamp(ev["zeit"] / 1000)
        glocke = "  " if ev["stumm"] else "🔔"
        print(f'{tage[d.weekday()]} {d:%d.%m. %H:%M}  {glocke} {ev["waehrung"]}  {ev["titel"]}'
              f'  (Prognose {ev["prognose"] or "–"}, vorher {ev["vorher"] or "–"})')
    print(f'\nWecker: {"an" if e["an"] else "AUS"}, {e["minuten"]} Min. vorher. Ändern im Widget (Zahnrad).')


def main(args):
    if not args:
        return als_text()
    befehl, rest = args[0], args[1:]
    if befehl == "json":
        als_json()
    elif befehl == "wache":
        wache()
    elif befehl == "holen":
        ok, text = holen(zwingend=True)
        print("Liste neu geholt." if ok else text)
    elif befehl == "setze" and len(rest) == 2:
        setze(*rest)
    elif befehl == "stumm" and len(rest) == 1 and rest[0].isalnum():
        stumm(rest[0])
    elif befehl == "test":
        e = einstellungen()
        e["ton"] = rest[0] if rest and rest[0] in TON_DATEI else e["ton"]
        klingeln("🔴 Test: News in 10 Min.", "USD · Core CPI m/m", e)
        time.sleep(1)
    elif befehl == "ruhe":
        ruhe()
    elif befehl == "fenster":
        fenster()
    else:
        print(__doc__ or open(__file__).read().split("import")[0])
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1:])
