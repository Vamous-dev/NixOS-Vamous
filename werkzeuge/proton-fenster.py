#!/usr/bin/env python3
# Proton-Fenster: schlankes eigenes Fenster für die Proton-Web-Apps (WebKitGTK).
#
# - Eigenes Profil in ~/.local/share/proton-fenster: getrennt von Brave, kein
#   Brave-Verlauf, keine Brave-Erweiterungen. Ein Login gilt für alle Proton-Apps.
# - Ein einziges Programm für alle Fenster (zweiter Aufruf öffnet nur ein neues
#   Fenster im laufenden Programm), das spart Arbeitsspeicher.
# - Links, die nicht zu Proton gehören, öffnen sich im normalen Browser.
# - Downloads landen in ~/Downloads.
#
# Aufruf: proton-fenster mail|calendar|drive|docs|sheets|wallet|lumo|meet|<https-Link>
# Inoffiziell, kein Produkt von Proton AG.
import sys
from pathlib import Path
from urllib.parse import urlparse

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("WebKit", "6.0")
from gi.repository import Gio, GLib, Gtk, WebKit  # noqa: E402

APPS = {
    "mail": ("Proton Mail", "https://mail.proton.me/"),
    "calendar": ("Proton Calendar", "https://calendar.proton.me/"),
    "kalender": ("Proton Calendar", "https://calendar.proton.me/"),
    "drive": ("Proton Drive", "https://drive.proton.me/"),
    "docs": ("Proton Docs", "https://docs.proton.me/"),
    "sheets": ("Proton Sheets", "https://docs.proton.me/"),
    "meet": ("Proton Meet", "https://meet.proton.me/"),
    "lumo": ("Lumo", "https://lumo.proton.me/"),
    "wallet": ("Proton Wallet", "https://wallet.proton.me/"),
}
ERLAUBT = ("proton.me", "proton.ch", "protonmail.com", "protonmail.ch", "lumo.proton.me")


def zu_proton(url):
    host = (urlparse(url).hostname or "").lower()
    return any(host == d or host.endswith("." + d) for d in ERLAUBT)


def ziel(arg):
    if arg in APPS:
        return APPS[arg]
    if arg.startswith("https://") and zu_proton(arg):
        return ("Proton", arg)
    return APPS["mail"]


class ProtonFenster(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="org.nixosconfig.ProtonFenster",
                         flags=Gio.ApplicationFlags.HANDLES_COMMAND_LINE)
        self.sitzung = None

    def do_startup(self):
        Gtk.Application.do_startup(self)
        daten = Path(GLib.get_user_data_dir()) / "proton-fenster"
        cache = Path(GLib.get_user_cache_dir()) / "proton-fenster"
        self.sitzung = WebKit.NetworkSession.new(str(daten), str(cache))
        self.sitzung.get_cookie_manager().set_persistent_storage(
            str(daten / "cookies.sqlite"), WebKit.CookiePersistentStorage.SQLITE)
        self.sitzung.get_cookie_manager().set_accept_policy(WebKit.CookieAcceptPolicy.NO_THIRD_PARTY)
        self.sitzung.connect("download-started", self.download)

    def do_command_line(self, befehl):
        args = befehl.get_arguments()[1:]
        name, url = ziel(args[0] if args else "mail")
        self.fenster(name, url)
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
        dl.connect("finished", lambda d: self.melden("Download finished", Path(d.get_destination() or "").name))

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
        s.set_enable_webrtc(True)  # für Meet (Kamera/Mikro fragt die Seite)
        s.set_enable_media_stream(True)
        s.set_hardware_acceleration_policy(WebKit.HardwareAccelerationPolicy.ALWAYS)
        v.connect("decide-policy", self.entscheiden)
        v.connect("create", self.neues_fenster)
        v.connect("permission-request", self.erlaubnis)
        return v

    def fenster(self, name, url, verwandt=None):
        w = Gtk.ApplicationWindow(application=self, title=name)
        w.set_default_size(1200, 820)
        w.set_icon_name("nixos-proton-menue")
        v = self.webview(verwandt)
        v.connect("notify::title", lambda wv, _p: w.set_title(wv.get_title() or name))
        w.set_child(v)
        if url:
            v.load_uri(url)
        w.present()
        return v

    def entscheiden(self, _v, entscheidung, typ):
        if typ in (WebKit.PolicyDecisionType.NAVIGATION_ACTION, WebKit.PolicyDecisionType.NEW_WINDOW_ACTION):
            url = entscheidung.get_navigation_action().get_request().get_uri()
            if url.startswith(("https://", "http://")) and not zu_proton(url):
                Gio.AppInfo.launch_default_for_uri(url, None)
                entscheidung.ignore()
                return True
        return False

    def neues_fenster(self, v, aktion):
        url = aktion.get_request().get_uri()
        if url and url.startswith(("https://", "http://")) and not zu_proton(url):
            Gio.AppInfo.launch_default_for_uri(url, None)
            return None
        return self.fenster("Proton", None, verwandt=v)

    def erlaubnis(self, _v, anfrage):
        # Benachrichtigungen, Kamera/Mikro (Meet) und Zwischenablage nur für Proton-Seiten
        if isinstance(anfrage, (WebKit.NotificationPermissionRequest, WebKit.UserMediaPermissionRequest,
                                WebKit.ClipboardPermissionRequest)):
            anfrage.allow()
        else:
            anfrage.deny()
        return True


if __name__ == "__main__":
    sys.exit(ProtonFenster().run(sys.argv))
