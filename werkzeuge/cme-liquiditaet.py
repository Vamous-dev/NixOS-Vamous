#!/usr/bin/env python3
# CME-Liquidität: das CME Liquidity Tool (Webseite von CME Group) als kleines
# eigenes Fenster (WebKitGTK), ohne Brave.
#
# - Eigenes Profil in ~/.local/share/cme-liquiditaet: getrennt von Brave, das
#   CME-Login bleibt gespeichert (einmal anmelden reicht).
# - Ein Programm, ein Fenster: ein zweiter Aufruf (Klick auf das Symbol neben der
#   Uhr) holt das Fenster nach vorne oder versteckt es wieder.
# - Menge (QTY / Lot Size) wird beim Öffnen auf die Voreinstellung gesetzt
#   (einstellungen.nix: cmeMenge, Standard 100). Die Seite hat dafür keinen Link-
#   Schalter, darum sucht ein kleines Skript das Mengen-Feld und trägt den Wert
#   einmal ein. Danach kannst du die Menge ganz normal ändern.
# - Links, die nicht zu CME gehören und ein neues Fenster wollen, öffnen sich im
#   normalen Browser. Downloads (Diagramm-Bild) landen in ~/Downloads.
#
# Aufruf: cme-liquidity [--menge 100] [https-Link]
# Inoffiziell, kein Produkt von CME Group.
import argparse
import json
import sys
from pathlib import Path
from urllib.parse import urlparse

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("WebKit", "6.0")
from gi.repository import Gio, GLib, Gtk, WebKit  # noqa: E402

START = "https://www.cmegroup.com/tools-information/cme-liquidity-tool.html"
CME = ("cmegroup.com",)
APP_ID = "org.nixosconfig.CmeLiquiditaet"

# Setzt die Menge einmal pro Feld auf den Wunschwert. Sucht Auswahllisten,
# Eingabefelder und Häkchen, deren Beschriftung nach Menge/Lot Size klingt.
MENGEN_SKRIPT = r"""
(function () {
  if (window.__nixosMenge) return;
  window.__nixosMenge = true;
  var MENGE = String(__MENGE__);
  var WORT = /\b(qty|quantity|quantities|lot ?sizes?|lots?|order ?size|menge)\b/i;
  var erledigt = new WeakSet();

  function text(el) {
    if (!el) return "";
    var t = [el.getAttribute && el.getAttribute("aria-label"), el.name, el.id, el.placeholder, el.title];
    if (el.id) {
      try {
        var l = document.querySelector('label[for="' + CSS.escape(el.id) + '"]');
        if (l) t.push(l.textContent);
      } catch (e) {}
    }
    var by = el.getAttribute && el.getAttribute("aria-labelledby");
    if (by) by.split(/\s+/).forEach(function (i) { var x = document.getElementById(i); if (x) t.push(x.textContent); });
    var lab = el.closest && el.closest("label");
    if (lab) t.push(lab.textContent);
    // Überschrift direkt davor oder im Eltern-Block (kurz halten)
    var p = el.parentElement;
    for (var n = 0; p && n < 3; n++, p = p.parentElement) {
      var s = (p.textContent || "").trim();
      if (s.length < 120) t.push(s);
      var v = p.previousElementSibling;
      if (v && (v.textContent || "").length < 80) t.push(v.textContent);
    }
    return t.filter(Boolean).join(" ");
  }

  function melden(el) { el.dispatchEvent(new Event("input", { bubbles: true })); el.dispatchEvent(new Event("change", { bubbles: true })); }

  function auswahl(s) {
    for (var i = 0; i < s.options.length; i++) {
      var o = s.options[i];
      if (o.value === MENGE || o.textContent.trim() === MENGE) {
        if (s.multiple) { if (!o.selected) { o.selected = true; melden(s); } }
        else if (s.selectedIndex !== i) { s.selectedIndex = i; melden(s); }
        return true;
      }
    }
    return false;
  }

  function eingabe(f) {
    if (f.value === MENGE) return;
    var setzer = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set;
    setzer.call(f, MENGE);
    melden(f);
  }

  function haekchen(c) {
    // Häkchen/Knopf mit genau „100“ in einer Lot-Size-Gruppe
    var eigen = (text(c.closest("label") || c.parentElement) || "").replace(/\s+/g, " ").trim();
    if (!new RegExp("(^|\\D)" + MENGE + "(\\D|$)").test(eigen)) return false;
    var p = c.parentElement, gruppe = "";
    for (var n = 0; p && n < 5; n++, p = p.parentElement) gruppe += " " + (p.getAttribute("aria-label") || "") + " " + ((p.textContent || "").length < 400 ? p.textContent : "");
    if (!WORT.test(gruppe)) return false;
    if (!c.checked) c.click();
    return true;
  }

  function pruefen() {
    document.querySelectorAll("select").forEach(function (s) {
      if (erledigt.has(s) || !WORT.test(text(s))) return;
      if (auswahl(s)) erledigt.add(s);
    });
    document.querySelectorAll('input[type="number"], input[type="text"], input:not([type])').forEach(function (f) {
      if (erledigt.has(f) || f.offsetParent === null || !WORT.test(text(f))) return;
      erledigt.add(f);
      eingabe(f);
    });
    document.querySelectorAll('input[type="checkbox"], input[type="radio"]').forEach(function (c) {
      if (erledigt.has(c)) return;
      if (haekchen(c)) erledigt.add(c);
    });
  }

  var warte = null;
  function spaeter() { clearTimeout(warte); warte = setTimeout(pruefen, 400); }
  new MutationObserver(spaeter).observe(document.documentElement, { childList: true, subtree: true });
  pruefen();
})();
"""


def zu_cme(url):
    host = (urlparse(url).hostname or "").lower()
    return any(host == d or host.endswith("." + d) for d in CME)


class CmeFenster(Gtk.Application):
    def __init__(self):
        super().__init__(application_id=APP_ID, flags=Gio.ApplicationFlags.HANDLES_COMMAND_LINE)
        self.sitzung = None
        self.inhalte = None
        self.haupt = None
        self.menge = 100

    def do_startup(self):
        Gtk.Application.do_startup(self)
        daten = Path(GLib.get_user_data_dir()) / "cme-liquiditaet"
        cache = Path(GLib.get_user_cache_dir()) / "cme-liquiditaet"
        self.sitzung = WebKit.NetworkSession.new(str(daten), str(cache))
        kekse = self.sitzung.get_cookie_manager()
        kekse.set_persistent_storage(str(daten / "cookies.sqlite"), WebKit.CookiePersistentStorage.SQLITE)
        kekse.set_accept_policy(WebKit.CookieAcceptPolicy.NO_THIRD_PARTY)
        self.sitzung.connect("download-started", self.download)

    def do_command_line(self, befehl):
        p = argparse.ArgumentParser(prog="cme-liquidity")
        p.add_argument("--menge", type=int, default=None)
        p.add_argument("link", nargs="?")
        try:
            a = p.parse_args(befehl.get_arguments()[1:])
        except SystemExit:
            return 1
        url = a.link if a.link and a.link.startswith("https://") and zu_cme(a.link) else None

        if self.haupt is None and self.inhalte is None:
            if a.menge and a.menge > 0:
                self.menge = a.menge
            self.inhalte = WebKit.UserContentManager()
            self.inhalte.add_script(WebKit.UserScript.new(
                MENGEN_SKRIPT.replace("__MENGE__", json.dumps(self.menge)),
                WebKit.UserContentInjectedFrames.ALL_FRAMES,
                WebKit.UserScriptInjectionTime.END,
                ["https://*.cmegroup.com/*", "https://cmegroup.com/*"], None))
        if self.haupt is None:
            self.haupt = self.fenster(url or START)
            self.haupt.connect("close-request", self.geschlossen)
        elif url:
            self.haupt.get_child().load_uri(url)
            self.haupt.present()
        elif self.haupt.get_visible():
            # Zweiter Klick aufs Symbol: wegklappen (Login und Ansicht bleiben)
            self.haupt.set_visible(False)
        else:
            self.haupt.present()
        return 0

    def geschlossen(self, _w):
        self.haupt = None
        return False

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
        s.set_hardware_acceleration_policy(WebKit.HardwareAccelerationPolicy.ALWAYS)
        v.connect("decide-policy", self.entscheiden)
        v.connect("create", self.neues_fenster)
        v.connect("permission-request", lambda _v, r: (r.deny(), True)[1])
        return v

    def fenster(self, url, verwandt=None):
        w = Gtk.ApplicationWindow(application=self, title="CME Liquidity Tool")
        w.set_default_size(1100, 760)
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
                Gio.AppInfo.launch_default_for_uri(url, None)
                entscheidung.ignore()
                return True
        return False

    def neues_fenster(self, v, aktion):
        url = aktion.get_request().get_uri()
        if url and url.startswith(("https://", "http://")) and not zu_cme(url):
            Gio.AppInfo.launch_default_for_uri(url, None)
            return None
        return self.fenster(None, verwandt=v).get_child()


if __name__ == "__main__":
    sys.exit(CmeFenster().run(sys.argv))
