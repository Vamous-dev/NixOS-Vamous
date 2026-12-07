#!/usr/bin/env python3
# KI-Fenster: schlankes eigenes Fenster für KI-Assistenten ohne echte Linux-App
# (z. B. Perplexity, Grok, Z.ai, ChatGPT ohne Konto). WebKitGTK, wie Safari.
#
# - Eigenes Profil in ~/.local/share/ki-fenster: getrennt von Brave, kein
#   Brave-Verlauf, keine Brave-Erweiterungen. Logins bleiben gespeichert.
# - Ein einziges Programm für alle KI-Fenster (zweiter Aufruf öffnet nur ein
#   Fenster im laufenden Programm, oder holt das schon offene nach vorn).
#   Läuft nur, solange ein Fenster offen ist.
# - Links zu anderen Seiten öffnen sich im normalen Browser. Anmelden über
#   Google/Apple/Microsoft/X klappt im Fenster.
# - Downloads landen in ~/Downloads.
# - Merkt sich das Logo der Seite fürs KI-Menü (~/.local/share/ki-fenster/logos).
#
# Aufruf: ki-fenster LISTE.json KI-ID
# HIER MUSST DU NICHTS ÄNDERN. Welche KIs es gibt: kiListe in einstellungen.nix.
import json
import sys
from pathlib import Path
from urllib.parse import urlparse

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("WebKit", "6.0")
from gi.repository import Gio, GLib, Gtk, WebKit  # noqa: E402

# Anmelde-Seiten, die im Fenster bleiben dürfen (sonst klappt „Mit Google anmelden“ nicht)
ANMELDEN = (
    "accounts.google.com", "accounts.youtube.com", "appleid.apple.com", "idmsa.apple.com",
    "login.microsoftonline.com", "login.live.com", "account.live.com",
    "x.com", "twitter.com", "api.x.com", "challenges.cloudflare.com",
    "auth.openai.com", "auth0.openai.com", "openai.com", "account.proton.me",
    "github.com", "discord.com",
)


def host(url):
    return (urlparse(url).hostname or "").lower()


def passt(h, domains):
    return any(h == d or h.endswith("." + d) for d in domains)


class KiFenster(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="org.nixosconfig.KiFenster",
                         flags=Gio.ApplicationFlags.HANDLES_COMMAND_LINE)
        self.sitzung = None
        self.kis = {}
        self.offen = {}  # KI-ID -> Fenster
        self.domains = set(ANMELDEN)

    def do_startup(self):
        Gtk.Application.do_startup(self)
        daten = Path(GLib.get_user_data_dir()) / "ki-fenster"
        cache = Path(GLib.get_user_cache_dir()) / "ki-fenster"
        self.sitzung = WebKit.NetworkSession.new(str(daten), str(cache))
        cookies = self.sitzung.get_cookie_manager()
        cookies.set_persistent_storage(str(daten / "cookies.sqlite"), WebKit.CookiePersistentStorage.SQLITE)
        cookies.set_accept_policy(WebKit.CookieAcceptPolicy.NO_THIRD_PARTY)
        self.sitzung.connect("download-started", self.download)
        self.sitzung.get_website_data_manager().set_favicons_enabled(True)  # Logo fürs KI-Menü

    def do_command_line(self, befehl):
        args = befehl.get_arguments()[1:]
        if len(args) < 2:
            print("Aufruf: ki-fenster LISTE.json KI-ID", file=sys.stderr)
            return 1
        try:
            liste = json.loads(Path(args[0]).read_text())
        except (OSError, ValueError) as fehler:
            print(f"KI-Liste nicht lesbar: {fehler}", file=sys.stderr)
            return 1
        for ki in liste.get("kis", []):
            self.kis[ki["id"]] = ki
            self.domains.update(ki.get("domains", []))
        ki = self.kis.get(args[1])
        if ki is None:
            print(f"Unbekannte KI: {args[1]}", file=sys.stderr)
            return 1
        w = self.offen.get(ki["id"])
        if w is not None:
            w.present()  # schon offen: nur nach vorn holen
        else:
            self.fenster(ki["name"], ki["url"], ki_id=ki["id"])
        return 0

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
            v = WebKit.WebView(network_session=self.sitzung)
        s = v.get_settings()
        s.set_enable_developer_extras(False)
        s.set_javascript_can_open_windows_automatically(True)
        s.set_enable_media_stream(True)  # Spracheingabe (die Seite fragt nach dem Mikro)
        s.set_enable_webrtc(True)
        s.set_hardware_acceleration_policy(WebKit.HardwareAccelerationPolicy.ALWAYS)
        v.connect("decide-policy", self.entscheiden)
        v.connect("create", self.neues_fenster)
        v.connect("permission-request", self.erlaubnis)
        return v

    def fenster(self, name, url, verwandt=None, ki_id=None):
        w = Gtk.ApplicationWindow(application=self, title=name)
        w.set_default_size(1000, 820)
        w.set_icon_name("nixos-ki-menue-netz")
        v = self.webview(verwandt)
        v.connect("notify::title", lambda wv, _p: w.set_title(wv.get_title() or name))
        w.set_child(v)
        if ki_id:
            self.offen[ki_id] = w
            v.connect("notify::favicon", lambda wv, _p: self.logo_merken(ki_id, wv))
            def zu(_w):
                self.offen.pop(ki_id, None)
                return False
            w.connect("close-request", zu)
        if url:
            v.load_uri(url)
        w.present()
        return v

    def logo_merken(self, ki_id, v):
        # Logo der Seite fürs KI-Menü merken, wenn ki-app noch keins holen konnte
        ordner = Path(GLib.get_user_data_dir()) / "ki-fenster" / "logos"
        if any((ordner / f"{ki_id}{e}").exists() for e in (".png", ".svg", ".ico", ".jpg", ".webp")):
            return
        bild = v.get_favicon()
        if bild is None or bild.get_width() < 32:
            return
        ordner.mkdir(parents=True, exist_ok=True)
        bild.save_to_png(str(ordner / f"{ki_id}.png"))

    def entscheiden(self, _v, entscheidung, typ):
        if typ == WebKit.PolicyDecisionType.NAVIGATION_ACTION:
            aktion = entscheidung.get_navigation_action()
            url = aktion.get_request().get_uri()
            # Nur Klicks auf fremde Links gehen in den Browser. Weiterleitungen
            # (Anmelden, Captcha) bleiben im Fenster, sonst bricht der Login.
            if (aktion.get_navigation_type() == WebKit.NavigationType.LINK_CLICKED
                    and url.startswith(("https://", "http://")) and not passt(host(url), self.domains)):
                Gio.AppInfo.launch_default_for_uri(url, None)
                entscheidung.ignore()
                return True
        elif typ == WebKit.PolicyDecisionType.NEW_WINDOW_ACTION:
            url = entscheidung.get_navigation_action().get_request().get_uri()
            if url.startswith(("https://", "http://")) and not passt(host(url), self.domains):
                Gio.AppInfo.launch_default_for_uri(url, None)
                entscheidung.ignore()
                return True
        return False

    def neues_fenster(self, v, aktion):
        url = aktion.get_request().get_uri()
        if url and url.startswith(("https://", "http://")) and not passt(host(url), self.domains):
            Gio.AppInfo.launch_default_for_uri(url, None)
            return None
        # Anmelde-Popups (Google, Apple ...) brauchen ein verbundenes Fenster
        return self.fenster("Anmelden", None, verwandt=v)

    def erlaubnis(self, _v, anfrage):
        # Mikro (Spracheingabe), Benachrichtigungen und Zwischenablage ja, Rest nein
        if isinstance(anfrage, (WebKit.NotificationPermissionRequest, WebKit.UserMediaPermissionRequest,
                                WebKit.ClipboardPermissionRequest)):
            anfrage.allow()
        else:
            anfrage.deny()
        return True


if __name__ == "__main__":
    sys.exit(KiFenster().run(sys.argv))
