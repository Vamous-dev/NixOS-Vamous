"""kalender-abruf: holt Termine aus einem Kalender-Freigabe-Link (ICS, z. B. Proton Calendar)
und gibt sie als JSON aus. Das Kalender-Widget auf dem Schreibtisch ruft das auf.

Nur lesen: es wird nie etwas in den Kalender geschrieben.
Der Link ist geheim (wer ihn hat, sieht die Termine). Er liegt nur auf diesem PC in
~/.config/nixos-config/kalender-link (nur für dich lesbar), nie im Config-Repo.

  kalender-abruf               Termine holen (heute -7 Tage bis +90 Tage), JSON ausgeben
  kalender-abruf --cache       nur die zuletzt geholten Termine ausgeben (ohne Internet)
  kalender-abruf --link LINK   Link speichern (mehrere mit Leerzeichen getrennt) und holen
  kalender-abruf --link ""     Link löschen
"""
import datetime
import json
import os
import sys
import time
import urllib.parse
import urllib.request

import icalendar
import recurring_ical_events

LINK_DATEI = os.path.expanduser("~/.config/nixos-config/kalender-link")
CACHE_DATEI = os.path.expanduser("~/.cache/nixos-config/kalender.json")
ZURUECK, VORAUS = 7, 90  # Tage


def links_lesen():
    try:
        with open(LINK_DATEI) as f:
            return [z.strip() for z in f if z.strip() and not z.startswith("#")]
    except OSError:
        return []


def links_schreiben(text):
    links = [urllib.parse.unquote(t) for t in text.split()]
    links = [("https://" + t[len("webcal://"):]) if t.startswith("webcal://") else t for t in links]
    schlecht = [t for t in links if not t.startswith("https://")]
    if schlecht:
        return "Der Link muss mit https:// anfangen."
    os.makedirs(os.path.dirname(LINK_DATEI), exist_ok=True)
    if not links:
        for datei in (LINK_DATEI, CACHE_DATEI):
            try:
                os.remove(datei)
            except OSError:
                pass
        return ""
    fd = os.open(LINK_DATEI + ".neu", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        f.write("\n".join(links) + "\n")
    os.replace(LINK_DATEI + ".neu", LINK_DATEI)
    return ""


def epoche(wert):
    """date/datetime → (Sekunden seit 1970, ganztägig)"""
    if isinstance(wert, datetime.datetime):
        if wert.tzinfo is None:  # "schwebende" Zeit = Ortszeit
            return int(time.mktime(wert.timetuple())), False
        return int(wert.timestamp()), False
    return int(time.mktime(wert.timetuple())), True


def termine_aus(ics, nummer, von, bis):
    kalender = icalendar.Calendar.from_ical(ics)
    name = str(kalender.get("X-WR-CALNAME", "") or "")
    liste = []
    for e in recurring_ical_events.of(kalender).between(von, bis):
        if str(e.get("STATUS", "")).upper() == "CANCELLED" or e.get("DTSTART") is None:
            continue
        start, ganztags = epoche(e["DTSTART"].dt)
        if e.get("DTEND") is not None:
            ende, _ = epoche(e["DTEND"].dt)
        elif e.get("DURATION") is not None:
            ende = start + int(e["DURATION"].dt.total_seconds())
        else:
            ende = start + (86400 if ganztags else 3600)
        erinnerungen = set()
        for alarm in e.walk("VALARM"):
            ausloeser = alarm.get("TRIGGER")
            if ausloeser is not None and isinstance(ausloeser.dt, datetime.timedelta):
                minuten = int(-ausloeser.dt.total_seconds() // 60)
                if 0 <= minuten <= 7 * 24 * 60:
                    erinnerungen.add(minuten)
        liste.append({
            "id": f"{e.get('UID', '')}@{start}",
            "titel": str(e.get("SUMMARY", "") or "(ohne Titel)"),
            "start": start, "ende": max(ende, start), "ganztags": ganztags,
            "ort": str(e.get("LOCATION", "") or ""),
            "erinnerungen": sorted(erinnerungen),
            "kalender": nummer, "kalenderName": name,
        })
    return liste


def holen():
    links = links_lesen()
    if not links:
        return {"stand": 0, "eingerichtet": False, "termine": [], "fehler": ""}
    heute = datetime.date.today()
    von = datetime.datetime.combine(heute - datetime.timedelta(days=ZURUECK), datetime.time())
    bis = datetime.datetime.combine(heute + datetime.timedelta(days=VORAUS), datetime.time())
    termine, fehler = [], ""
    for nummer, link in enumerate(links):
        try:
            anfrage = urllib.request.Request(link, headers={"User-Agent": "kalender-widget"})
            with urllib.request.urlopen(anfrage, timeout=20) as antwort:
                ics = antwort.read()
            termine += termine_aus(ics, nummer, von, bis)
        except Exception as f:  # noqa: BLE001 – jede Störung soll nur als Hinweis im Widget landen
            fehler = "Kalender nicht erreichbar" if isinstance(f, OSError) else f"Kalender nicht lesbar ({type(f).__name__})"
    termine.sort(key=lambda t: (t["start"], t["titel"]))
    if fehler:
        alt = cache_lesen()
        if alt.get("termine"):
            alt["fehler"] = fehler
            return alt
    daten = {"stand": int(time.time()), "eingerichtet": True, "termine": termine, "fehler": fehler}
    if not fehler:
        os.makedirs(os.path.dirname(CACHE_DATEI), exist_ok=True)
        fd = os.open(CACHE_DATEI + ".neu", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w") as f:
            json.dump(daten, f, ensure_ascii=False)
        os.replace(CACHE_DATEI + ".neu", CACHE_DATEI)
    return daten


def cache_lesen():
    try:
        with open(CACHE_DATEI) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {"stand": 0, "eingerichtet": bool(links_lesen()), "termine": [], "fehler": ""}


def main():
    arg = sys.argv[1:]
    if arg[:1] == ["--link"]:
        meldung = links_schreiben(" ".join(arg[1:]))
        if meldung:
            daten = cache_lesen()
            daten["fehler"] = meldung
        else:
            daten = holen()
    elif arg[:1] == ["--cache"]:
        daten = cache_lesen()
    else:
        daten = holen()
    print(json.dumps(daten, ensure_ascii=False))


if __name__ == "__main__":
    main()
