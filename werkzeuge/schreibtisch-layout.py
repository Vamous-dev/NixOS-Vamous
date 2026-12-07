"""schreibtisch-layout: merkt sich, wo die Miniprogramme auf dem Schreibtisch liegen,
und setzt sie genau dort wieder hin.

  schreibtisch-layout speichern      (Befehl desktop-save-layout)
  schreibtisch-layout herstellen     (Befehl desktop-restore-layout)
  schreibtisch-layout zeigen         (was gespeichert ist und welcher Monitor wo hängt)

Die Anordnung hängt am Monitor selbst (Name und Seriennummer aus dem Monitor), nicht
am Anschluss oder an der Bildschirm-Nummer. Kommt ein Monitor dazu, bleiben die
anderen, wie sie sind. Ist ein Monitor anders eingestellt (andere Auflösung), behalten
die Miniprogramme ihren Abstand zum nächsten Rand (rechts bleibt rechts, unten unten).
Die Datei liegt nur auf diesem PC: ~/.local/state/nixos-config/schreibtisch-layout.json
"""
import glob
import json
import os
import subprocess
import sys

QDBUS = os.environ.get("LAYOUT_QDBUS", "qdbus")
KSCREEN = os.environ.get("LAYOUT_KSCREEN", "kscreen-doctor")
DRM = os.environ.get("LAYOUT_DRM", "/sys/class/drm")
DATEI = os.path.expanduser(os.environ.get("LAYOUT_DATEI", "~/.local/state/nixos-config/schreibtisch-layout.json"))

# Schlüssel eines Widgets: Typ + Zeitzone (Uhren) bzw. Nummer unter gleichen Typen
JS_SCHLUESSEL = """
function schluessel(dd) {
  var zaehler = {}, liste = [];
  dd.widgets().forEach(function (w) {
    var k = w.type;
    if (w.type == "org.kde.plasma.digitalclock") {
      w.currentConfigGroup = ["Appearance"];
      k += "|" + String(w.readConfig("lastSelectedTimezone", ""));
    } else {
      zaehler[k] = (zaehler[k] || 0) + 1;
      k += "|" + zaehler[k];
    }
    liste.push({ k: k, w: w });
  });
  return liste;
}
"""

JS_LESEN = JS_SCHLUESSEL + """
var aus = [];
desktops().forEach(function (dd) {
  if (dd.screen < 0) { return; }
  var s = screenGeometry(dd.screen), teil = {};
  schluessel(dd).forEach(function (e) {
    var g = e.w.geometry;
    teil[e.k] = [Math.round(g.x), Math.round(g.y), Math.round(g.width), Math.round(g.height)];
  });
  aus.push({ schirm: dd.screen, geo: [Math.round(s.x), Math.round(s.y), Math.round(s.width), Math.round(s.height)], widgets: teil });
});
print(JSON.stringify(aus));
"""

JS_SETZEN = JS_SCHLUESSEL + """
var plan = %s;
var n = 0;
desktops().forEach(function (dd) {
  var teil = plan[String(dd.screen)];
  if (!teil) { return; }
  var s = screenGeometry(dd.screen);
  var b0 = teil.groesse ? teil.groesse[0] : s.width, h0 = teil.groesse ? teil.groesse[1] : s.height;
  schluessel(dd).forEach(function (e) {
    var g = teil.widgets[e.k];
    if (!g) { return; }
    var x = g[0], y = g[1];
    // anderer Bildschirm-Zuschnitt: Abstand zum näheren Rand behalten
    if (s.width != b0 && x + g[2] / 2 > b0 / 2) { x = s.width - (b0 - x); }
    if (s.height != h0 && y + g[3] / 2 > h0 / 2) { y = s.height - (h0 - y); }
    try { e.w.geometry = new QRectF(Math.max(0, x), Math.max(0, y), g[2], g[3]); n++; } catch (err) { print(err); }
  });
});
print("GESETZT " + n);
"""


def plasma(js):
    r = subprocess.run([QDBUS, "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", js],
                       capture_output=True, text=True, timeout=30)
    return r.stdout.strip()


def edid_kennung(pfad):
    """Name des Monitors und Seriennummer aus seinen eigenen Daten (EDID)."""
    try:
        with open(pfad, "rb") as f:
            daten = f.read()
    except OSError:
        return ""
    if len(daten) < 128:
        return ""
    name = ""
    for i in range(54, 126, 18):
        block = daten[i:i + 18]
        if block[:3] == b"\x00\x00\x00" and block[3] == 0xFC:
            name = block[5:].split(b"\n")[0].decode("ascii", "ignore").strip()
    hersteller = (daten[8] << 8) | daten[9]
    kurz = "".join(chr(((hersteller >> s) & 31) + 64) for s in (10, 5, 0))
    produkt = daten[10] | (daten[11] << 8)
    serie = int.from_bytes(daten[12:16], "little")
    return f"{name or kurz}|{kurz}{produkt:04x}|{serie}"


def monitore():
    """Lage (x, y) → Kennung des Monitors, der dort gerade zu sehen ist."""
    kennung = {}
    for pfad in glob.glob(DRM + "/card*-*/edid"):
        anschluss = os.path.basename(os.path.dirname(pfad)).split("-", 1)[1]
        k = edid_kennung(pfad)
        if k:
            kennung[anschluss] = k
    lage = {}
    try:
        r = subprocess.run([KSCREEN, "-j"], capture_output=True, text=True, timeout=15)
        for o in json.loads(r.stdout).get("outputs", []):
            if not o.get("enabled", True) or not o.get("connected", True):
                continue
            pos = o.get("pos", {})
            name = o.get("name", "")
            lage[(pos.get("x"), pos.get("y"))] = kennung.get(name) or "anschluss:" + name
    except (OSError, ValueError, subprocess.SubprocessError):
        pass
    # zwei gleiche Monitore ohne Seriennummer: Kennung muss eindeutig bleiben
    doppelt = {}
    for ort in sorted(lage, key=lambda p: (p[0] or 0, p[1] or 0)):
        k = lage[ort]
        doppelt[k] = doppelt.get(k, 0) + 1
        if doppelt[k] > 1:
            lage[ort] = f"{k}#{doppelt[k]}"
    return lage


def lesen():
    aus = plasma(JS_LESEN)
    start = aus.find("[")
    if start < 0:
        raise SystemExit("Konnte die Positionen nicht lesen (läuft Plasma?): " + aus[:200])
    schirme = json.loads(aus[start:])
    lage = monitore()
    for s in schirme:
        s["kennung"] = lage.get((s["geo"][0], s["geo"][1])) or f"bildschirm:{s['schirm']}"
    return schirme


def gespeichert():
    try:
        with open(DATEI, encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError):
        return None
    if d.get("v") == 2:
        return d
    # alte Fassung: nach Bildschirm-Nummer gespeichert
    return {"v": 1, "nummern": d}


def name(kennung):
    return kennung.split("|")[0]


def speichern():
    schirme = lesen()
    alt = gespeichert()
    daten = {"v": 2, "monitore": dict(alt["monitore"]) if alt and alt.get("v") == 2 else {}}
    for s in schirme:
        daten["monitore"][s["kennung"]] = {"groesse": s["geo"][2:], "widgets": s["widgets"]}
    os.makedirs(os.path.dirname(DATEI), exist_ok=True)
    if os.path.exists(DATEI):
        os.replace(DATEI, DATEI + ".alt")
    with open(DATEI, "w", encoding="utf-8") as f:
        json.dump(daten, f, indent=1)
        f.write("\n")
    print("✅ Anordnung der Schreibtisch-Miniprogramme gespeichert:")
    for s in schirme:
        print(f"   {name(s['kennung'])}: {len(s['widgets'])} Miniprogramme")
    print("   Sie wird bei jeder Anmeldung und nach jedem Update wieder so hergestellt.")
    print("   Etwas absichtlich umgestellt? Dann wieder:  desktop-save-layout")
    return 0


def herstellen(leise=False):
    daten = gespeichert()
    if not daten:
        if not leise:
            print("Noch nichts gespeichert. Erst alles hinschieben, dann: desktop-save-layout")
        return 0
    schirme = lesen()
    plan = {}
    for s in schirme:
        if daten["v"] == 2:
            teil = daten["monitore"].get(s["kennung"])
        else:
            w = daten["nummern"].get(str(s["schirm"]))
            teil = {"widgets": w} if w else None
        if teil:
            plan[str(s["schirm"])] = teil
        elif not leise:
            print(f"   {name(s['kennung'])}: nichts gespeichert, bleibt wie er ist")
    aus = plasma(JS_SETZEN % json.dumps(plan))
    zahl = aus.rsplit("GESETZT ", 1)[-1] if "GESETZT " in aus else "0"
    print(f"{zahl} Miniprogramme an ihre gespeicherte Stelle gesetzt.")
    # Monitore umgesteckt? Plasma lässt den Inhalt am Anschluss, nicht am Monitor.
    if daten["v"] == 2:
        for s in schirme:
            soll = daten["monitore"].get(s["kennung"], {}).get("widgets", {})
            fehlt = [k for k in soll if k not in s["widgets"]]
            if soll and len(fehlt) > len(soll) / 2:
                print(f"⚠ Auf {name(s['kennung'])} fehlen {len(fehlt)} von {len(soll)} gespeicherten Miniprogrammen.")
                print("  Wurden Monitore an andere Anschlüsse gesteckt? Dann bitte wieder so anschließen wie vorher.")
    return 0


def zeigen():
    daten = gespeichert()
    for s in lesen():
        print(f"Bildschirm {s['schirm']} bei {s['geo'][0]},{s['geo'][1]} ({s['geo'][2]}x{s['geo'][3]}): {s['kennung']}")
        for k, g in sorted(s["widgets"].items()):
            print(f"   {k}: {g}")
    print("Gespeichert:", json.dumps(daten, indent=1) if daten else "nichts")
    return 0


def main():
    befehl = sys.argv[1] if len(sys.argv) > 1 else ""
    if befehl == "speichern":
        return speichern()
    if befehl == "herstellen":
        return herstellen("--leise" in sys.argv)
    if befehl == "zeigen":
        return zeigen()
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
