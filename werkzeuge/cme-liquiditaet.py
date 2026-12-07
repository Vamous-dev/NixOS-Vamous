#!/usr/bin/env python3
# CME-Liquidität: das CME Liquidity Tool (Webseite von CME Group) als kleines
# eigenes Fenster (WebKitGTK), ohne Brave. Dazu das abendliche Sammeln der Charts
# für das Schreibtisch-Widget.
#
# - Eigenes Profil in ~/.local/share/cme-liquiditaet: getrennt von Brave, das
#   CME-Login bleibt gespeichert (einmal anmelden reicht).
# - Beim Öffnen stellt automatik.js deine Einstellungen ein (Produkt, Zeitzone,
#   Cost To Trade, Lot Size) und drückt „View Chart“. Werte: einstellungen.nix.
# - Fenster: ein Programm, ein Fenster. Ein zweiter Aufruf holt es nach vorne.
#   Beim Schließen werden die Charts für das Widget neu geholt (nach dem Login).
# - --sammeln ORDNER: unsichtbar (auf einem eigenen, virtuellen Bildschirm) alle
#   Kombinationen aus Produkten und Analysen abrufen und als Bilder speichern,
#   dazu stand.json. Läuft jeden Abend (cme-sammeln.timer). Lädt nur Seiten wie
#   ein Mensch, ein Abruf pro Tag, mit deinem eigenen Login.
#
# Aufruf: cme-liquidity [--vorgabe DATEI] [--skript DATEI] [--sammeln ORDNER [--immer]]
# Inoffiziell, kein Produkt von CME Group.
import argparse
import json
import subprocess
import sys
import time
from pathlib import Path
from urllib.parse import urlparse

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("WebKit", "6.0")
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf, Gio, GLib, Gtk, WebKit  # noqa: E402

START = "https://www.cmegroup.com/tools-information/cme-liquidity-tool.html"
CME = ("cmegroup.com",)
APP_ID = "org.nixosconfig.CmeLiquiditaet"


def datei_lesen(pfad):
    try:
        return Path(pfad).read_text() if pfad else ""
    except OSError:
        return ""


def zu_cme(url):
    host = (urlparse(url).hostname or "").lower()
    return any(host == d or host.endswith("." + d) for d in CME)


def argumente(liste):
    p = argparse.ArgumentParser(prog="cme-liquidity")
    p.add_argument("--vorgabe", default=None)
    p.add_argument("--skript", default=None)
    p.add_argument("--sammeln", default=None)
    p.add_argument("--start", default=START)
    p.add_argument("--immer", action="store_true")
    p.add_argument("link", nargs="?")
    return p.parse_args(liste)


# Format der gespeicherten Bilder: 2 = nur der Chart (Lot Size 100), zugeschnitten.
# Ändert sich das Format, holt das Widget die Bilder einmal neu.
FORMAT = 2

# Nächstes Bild: im Hauptrahmen direkt, im eingebetteten Tool (iframe) per Nachricht
WEITER = (
    "window.__nixosCmeWeiter && window.__nixosCmeWeiter();"
    "document.querySelectorAll('iframe').forEach(function(f){"
    "try{f.contentWindow.postMessage('nixos-cme-weiter','*');}catch(e){}});"
)


class CmeFenster(Gtk.Application):
    def __init__(self, sammeln=False):
        flags = Gio.ApplicationFlags.HANDLES_COMMAND_LINE
        if sammeln:
            flags |= Gio.ApplicationFlags.NON_UNIQUE
        super().__init__(application_id=APP_ID + (".Sammeln" if sammeln else ""), flags=flags)
        self.sitzung = None
        self.inhalte = None
        self.haupt = None
        self.ordner = None
        self.stand = {}

    def do_startup(self):
        Gtk.Application.do_startup(self)
        daten = Path(GLib.get_user_data_dir()) / "cme-liquiditaet"
        cache = Path(GLib.get_user_cache_dir()) / "cme-liquiditaet"
        self.sitzung = WebKit.NetworkSession.new(str(daten), str(cache))
        kekse = self.sitzung.get_cookie_manager()
        kekse.set_persistent_storage(str(daten / "cookies.sqlite"), WebKit.CookiePersistentStorage.SQLITE)
        kekse.set_accept_policy(WebKit.CookieAcceptPolicy.NO_THIRD_PARTY)
        self.sitzung.connect("download-started", self.download)

    def skripte(self, a, extra=""):
        self.inhalte = WebKit.UserContentManager()
        self.inhalte.register_script_message_handler("nixos", None)
        self.inhalte.connect("script-message-received::nixos", self.nachricht)
        quelle = datei_lesen(a.vorgabe) + "\n" + extra + "\n" + datei_lesen(a.skript)
        erlaubt = None if a.start != START else ["https://*.cmegroup.com/*", "https://cmegroup.com/*"]
        self.inhalte.add_script(WebKit.UserScript.new(
            quelle, WebKit.UserContentInjectedFrames.ALL_FRAMES, WebKit.UserScriptInjectionTime.END,
            erlaubt, None))

    def do_command_line(self, befehl):
        try:
            a = argumente(befehl.get_arguments()[1:])
        except SystemExit:
            return 1
        if a.sammeln:
            return self.sammeln_starten(a)
        url = a.link if a.link and a.link.startswith("https://") and zu_cme(a.link) else None
        if self.inhalte is None:
            self.skripte(a)
        if self.haupt is None:
            self.haupt = self.fenster(url or a.start)
            self.haupt.connect("close-request", self.geschlossen)
        else:
            if url:
                self.haupt.get_child().load_uri(url)
            self.haupt.present()
        return 0

    def geschlossen(self, _w):
        self.haupt = None
        # Nach dem (ersten) Login: Widget-Bilder gleich neu holen
        subprocess.run(["systemctl", "--user", "start", "--no-block", "cme-sammeln.service"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return False

    # ── Sammeln für das Schreibtisch-Widget ──
    def sammeln_starten(self, a):
        self.ordner = Path(a.sammeln).expanduser()
        self.ordner.mkdir(parents=True, exist_ok=True)
        alt = {}
        try:
            alt = json.loads((self.ordner / "stand.json").read_text())
        except (OSError, ValueError):
            pass
        neu = alt.get("format") == FORMAT
        if not a.immer and neu and alt.get("status") == "ok" and time.time() - alt.get("zeit", 0) < 12 * 3600:
            print("CME: Werte sind aktuell, nichts zu tun.")
            return 0
        # Bilder in altem Format (ganze Seite statt Chart) nicht weiter anzeigen
        self.stand = {"zeit": alt.get("zeit", 0) if neu else 0, "bilder": alt.get("bilder", {}) if neu else {},
                      "status": "laeuft", "format": FORMAT}
        self.skripte(a, "window.__nixosCme = Object.assign(window.__nixosCme || {}, {sammeln: true});")
        self.haupt = self.fenster(a.start, breite=1280, hoehe=1100)
        self.hold()
        GLib.timeout_add_seconds(1500, self.abbrechen, "zeit")  # spätestens nach 25 Minuten (30 Bilder)
        return 0

    def stand_schreiben(self, status):
        self.stand["status"] = status
        if status == "ok":
            self.stand["zeit"] = int(time.time())
        self.stand["versucht"] = int(time.time())
        ziel = self.ordner / "stand.json"
        neu = self.ordner / "stand.json.neu"
        neu.write_text(json.dumps(self.stand, ensure_ascii=False, indent=1))
        neu.replace(ziel)

    def abbrechen(self, grund):
        if self.ordner is not None and self.stand.get("status") == "laeuft":
            print("CME: abgebrochen:", grund)
            self.stand_schreiben(grund)
            self.release()
            self.quit()
        return False

    def nachricht(self, _inhalte, wert):
        try:
            d = json.loads(wert.to_string())
        except (ValueError, AttributeError):
            return
        print("CME:", json.dumps(d, ensure_ascii=False), flush=True)
        if self.ordner is None:
            return
        if d.get("frame") == "unter":
            self.tool_im_rahmen = True
        # Steckt das Tool in einem eingebetteten Rahmen, findet der Hauptrahmen den
        # Knopf nie: seine Meldung dann nicht als Abbruch werten.
        if d.get("status") in ("login", "nicht-gefunden") and d.get("frame") == "oben" and getattr(self, "tool_im_rahmen", False):
            return
        if d.get("status") in ("login", "nicht-gefunden"):
            self.abbrechen(d["status"])
        elif d.get("status") == "bild":
            GLib.timeout_add(1500, self.bild_holen, d)
        elif d.get("status") == "fertig" and self.stand.get("status") == "laeuft":
            self.stand_schreiben("ok" if self.stand["bilder"] else "keine-bilder")
            self.release()
            self.quit()

    def bild_holen(self, d):
        v = self.haupt.get_child()
        b = d.get("bereich") or {}
        if d.get("frame") == "oben" or not b.get("fw"):
            return self.bild_machen(d)
        # Das Tool steckt in einem eingebetteten Rahmen (iframe): dessen Lage auf der
        # Seite erfragen und zum Chart-Bereich dazurechnen.
        frage = (
            "(function(){var f=Array.from(document.querySelectorAll('iframe')).map(function(e){"
            "var r=e.getBoundingClientRect();return {x:r.left+e.clientLeft+window.scrollX,"
            "y:r.top+e.clientTop+window.scrollY,w:e.clientWidth,h:e.clientHeight};})"
            ".filter(function(r){return Math.abs(r.w-%d)<3;});"
            "f.sort(function(a,b){return Math.abs(a.h-%d)-Math.abs(b.h-%d);});"
            "return JSON.stringify({rahmen:f[0]||null,seite:document.documentElement.scrollWidth});})()"
        ) % (int(b["fw"]), int(b.get("fh", 0)), int(b.get("fh", 0)))

        def antwort(view, ergebnis):
            try:
                a = json.loads(view.evaluate_javascript_finish(ergebnis).to_string())
                r = a.get("rahmen")
                if r:
                    d["bereich"] = {"x": r["x"] + b["vx"], "y": r["y"] + b["vy"], "w": b["w"], "h": b["h"], "seite": a["seite"]}
                    d["frame"] = "oben"
            except (GLib.Error, ValueError, TypeError, KeyError) as fehler:
                print("CME: Rahmen nicht gefunden:", fehler)
            self.bild_machen(d)

        v.evaluate_javascript(frage, -1, None, None, None, antwort)
        return False

    def bild_machen(self, d):
        v = self.haupt.get_child()

        def fertig(view, ergebnis):
            try:
                bild = view.get_snapshot_finish(ergebnis)
                roh = self.ordner / ".roh.png"
                bild.save_to_png(str(roh))
                pix = GdkPixbuf.Pixbuf.new_from_file(str(roh))
                b = d.get("bereich") or {}
                name = "".join(c for c in d.get("name", "bild") if c.isalnum() or c in "-_")
                zugeschnitten = False
                if d.get("frame") == "oben" and b.get("w", 0) > 100 and b.get("seite"):
                    f = pix.get_width() / b["seite"]
                    x, y = max(0, int(b["x"] * f)), max(0, int(b["y"] * f))
                    w = min(int(b["w"] * f), pix.get_width() - x)
                    h = min(int(b["h"] * f), pix.get_height() - y)
                    if w > 50 and h > 50:
                        pix = pix.new_subpixbuf(x, y, w, h)
                        zugeschnitten = True
                if zugeschnitten:
                    pix.savev(str(self.ordner / f"{name}.png"), "png", [], [])
                    roh.unlink(missing_ok=True)
                    self.stand["bilder"][name] = {"ok": d.get("ok", {}), "zeit": int(time.time())}
                    self.stand.setdefault("fehler", {}).pop(name, None)
                else:
                    # Nie wieder die ganze, winzige Seite im Widget: Bild nur zur Fehlersuche
                    # aufheben (NAME-ganz.png), im Widget steht ein Hinweis.
                    roh.replace(self.ordner / f"{name}-ganz.png")
                    self.stand["bilder"].pop(name, None)
                    self.stand.setdefault("fehler", {})[name] = {"grund": "kein-zuschnitt", "bereich": b, "frame": d.get("frame")}
                    print("CME: Chart nicht ausgeschnitten:", name, json.dumps(b))
            except GLib.Error as fehler:
                print("CME: Bild fehlgeschlagen:", fehler)
            view.evaluate_javascript(WEITER, -1, None, None, None, None, None)

        v.get_snapshot(WebKit.SnapshotRegion.FULL_DOCUMENT, WebKit.SnapshotOptions.NONE, None, fertig)
        return False

    # ── Fenster ──
    def download(self, _sitzung, dl):
        ordner = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD) or str(Path.home())

        def ziel_waehlen(d, vorschlag):
            pfad = Path(ordner) / Path(vorschlag).name
            n = 1
            while pfad.exists():
                pfad = Path(ordner) / f"{Path(vorschlag).stem} ({n}){Path(vorschlag).suffix}"
                n += 1
            d.set_destination(str(pfad))
            return True

        dl.connect("decide-destination", ziel_waehlen)
        dl.connect("finished", lambda d: self.melden("Download fertig", Path(d.get_destination() or "").name))

    def melden(self, titel, text):
        n = Gio.Notification.new(titel)
        n.set_body(text)
        self.send_notification(None, n)

    def webview(self, verwandt=None):
        if verwandt is not None:
            v = WebKit.WebView(related_view=verwandt)
        else:
            v = WebKit.WebView(network_session=self.sitzung, user_content_manager=self.inhalte)
        s = v.get_settings()
        s.set_enable_developer_extras(False)
        s.set_javascript_can_open_windows_automatically(True)
        s.set_hardware_acceleration_policy(
            WebKit.HardwareAccelerationPolicy.NEVER if self.ordner else WebKit.HardwareAccelerationPolicy.ALWAYS)
        v.connect("decide-policy", self.entscheiden)
        v.connect("create", self.neues_fenster)
        v.connect("permission-request", lambda _v, r: (r.deny(), True)[1])
        return v

    def fenster(self, url, verwandt=None, breite=1100, hoehe=760):
        w = Gtk.ApplicationWindow(application=self, title="CME Liquidity Tool")
        w.set_default_size(breite, hoehe)
        w.set_icon_name("nixos-cme-liquiditaet")
        v = self.webview(verwandt)
        v.connect("notify::title", lambda wv, _p: w.set_title(wv.get_title() or "CME Liquidity Tool"))
        w.set_child(v)
        if url:
            v.load_uri(url)
        w.present()
        return w

    def entscheiden(self, _v, entscheidung, typ):
        if typ == WebKit.PolicyDecisionType.NEW_WINDOW_ACTION:
            url = entscheidung.get_navigation_action().get_request().get_uri()
            if url.startswith(("https://", "http://")) and not zu_cme(url):
                if self.ordner is None:
                    Gio.AppInfo.launch_default_for_uri(url, None)
                entscheidung.ignore()
                return True
        return False

    def neues_fenster(self, v, aktion):
        url = aktion.get_request().get_uri()
        if self.ordner is not None:
            return None
        if url and url.startswith(("https://", "http://")) and not zu_cme(url):
            Gio.AppInfo.launch_default_for_uri(url, None)
            return None
        return self.fenster(None, verwandt=v).get_child()


if __name__ == "__main__":
    sammeln = "--sammeln" in sys.argv
    sys.exit(CmeFenster(sammeln).run(sys.argv))
