// Spotify-Menü für GNOME: grünes Symbol oben rechts (neben WLAN/Ton). Ein Klick
// zeigt, was in der offiziellen Spotify-App läuft (Cover, Titel, Künstler),
// Zurück / Pause / Weiter und „Spotify öffnen“.
// Gegenstück zum KDE-Widget pakete/spotify-menue. Spricht mit Spotify über MPRIS
// (D-Bus), nur solange Spotify läuft. Inoffiziell, kein Produkt von Spotify AB.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GObject from 'gi://GObject';
import Shell from 'gi://Shell';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const NAME = 'org.mpris.MediaPlayer2.spotify';
const PFAD = '/org/mpris/MediaPlayer2';
const SPIELER = 'org.mpris.MediaPlayer2.Player';
const senkrecht = props => new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, ...props});

const SpotifyKnopf = GObject.registerClass(
class SpotifyKnopf extends PanelMenu.Button {
    _init(ext) {
        super._init(0.5, 'Spotify', false);
        this._proxy = null;
        this._proxySignal = 0;

        this.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${ext.path}/symbol.svg`),
            style_class: 'system-status-icon',
        }));

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('spotify-menue');
        const spalte = senkrecht({style_class: 'spotify-spalte', x_expand: true});
        item.add_child(spalte);
        this.menu.addMenuItem(item);

        // ── Läuft gerade ──
        const oben = new St.BoxLayout({style_class: 'spotify-oben', x_expand: true});
        this._cover = new St.Bin({style_class: 'spotify-cover'});
        this._notiz = new St.Label({
            style_class: 'spotify-notiz', text: '♪',
            x_align: Clutter.ActorAlign.CENTER, y_align: Clutter.ActorAlign.CENTER,
        });
        this._cover.set_child(this._notiz);
        oben.add_child(this._cover);
        const texte = senkrecht({style_class: 'spotify-texte', x_expand: true, y_align: Clutter.ActorAlign.CENTER});
        this._titel = new St.Label({style_class: 'spotify-titel'});
        this._kuenstler = new St.Label({style_class: 'spotify-kuenstler'});
        texte.add_child(this._titel);
        texte.add_child(this._kuenstler);
        oben.add_child(texte);
        spalte.add_child(oben);

        // ── Zurück / Pause / Weiter ──
        this._knoepfe = new St.BoxLayout({style_class: 'spotify-knoepfe', x_align: Clutter.ActorAlign.CENTER});
        this._knoepfe.add_child(this._rund('⏮', () => this._befehl('Previous')));
        this._pauseKnopf = this._rund('▶', () => this._befehl('PlayPause'), true);
        this._knoepfe.add_child(this._pauseKnopf);
        this._knoepfe.add_child(this._rund('⏭', () => this._befehl('Next')));
        spalte.add_child(this._knoepfe);

        // ── Spotify öffnen ──
        this._oeffnenKnopf = new St.Button({style_class: 'spotify-oeffnen', x_expand: true, can_focus: true});
        this._oeffnenKnopf.connect('clicked', () => this._oeffnen());
        spalte.add_child(this._oeffnenKnopf);

        spalte.add_child(new St.Label({
            style_class: 'spotify-hinweis',
            text: 'Inoffiziell, kein Produkt von Spotify AB',
            x_align: Clutter.ActorAlign.CENTER,
        }));

        // Nur reagieren, wenn Spotify auftaucht oder verschwindet
        this._watchId = Gio.bus_watch_name(Gio.BusType.SESSION, NAME, Gio.BusNameWatcherFlags.NONE,
            () => this._verbinden(), () => this._trennen());
        this._anzeigen();
    }

    _rund(zeichen, aktion, gross = false) {
        const k = new St.Button({
            style_class: gross ? 'spotify-rund spotify-rund-gross' : 'spotify-rund',
            label: zeichen, can_focus: true,
        });
        k.connect('clicked', aktion);
        return k;
    }

    _verbinden() {
        Gio.DBusProxy.new_for_bus(Gio.BusType.SESSION, Gio.DBusProxyFlags.NONE, null,
            NAME, PFAD, SPIELER, null, (_q, res) => {
                try {
                    this._trennen();
                    this._proxy = Gio.DBusProxy.new_for_bus_finish(res);
                    this._proxySignal = this._proxy.connect('g-properties-changed', () => this._anzeigen());
                } catch (e) {
                    this._proxy = null;
                }
                this._anzeigen();
            });
    }

    _trennen() {
        if (this._proxy && this._proxySignal)
            this._proxy.disconnect(this._proxySignal);
        this._proxy = null;
        this._proxySignal = 0;
        this._anzeigen();
    }

    _wert(name) {
        const v = this._proxy?.get_cached_property(name);
        return v ? v.recursiveUnpack() : null;
    }

    _anzeigen() {
        const laeuft = this._proxy !== null && this._proxy.get_name_owner() !== null;
        const meta = laeuft ? (this._wert('Metadata') ?? {}) : {};
        const titel = meta['xesam:title'] ?? '';
        const kuenstler = [].concat(meta['xesam:artist'] ?? []).join(', ');
        const cover = meta['mpris:artUrl'] ?? '';
        const spielt = laeuft && this._wert('PlaybackStatus') === 'Playing';

        this._titel.text = !laeuft ? 'Spotify ist zu' : (titel || 'Nichts ausgewählt');
        this._kuenstler.text = !laeuft ? 'Unten auf „Spotify öffnen“ klicken' : kuenstler;
        this._pauseKnopf.label = spielt ? '⏸' : '▶';
        this._knoepfe.opacity = laeuft ? 255 : 90;
        this._knoepfe.reactive = laeuft;
        this._oeffnenKnopf.label = laeuft ? 'Spotify-Fenster zeigen' : 'Spotify öffnen';

        if (cover && cover !== this._coverUrl) {
            this._cover.set_child(new St.Icon({
                gicon: new Gio.FileIcon({file: Gio.File.new_for_uri(cover)}),
                icon_size: 64,
            }));
        } else if (!cover) {
            this._cover.set_child(this._notiz);
        }
        this._coverUrl = cover;
    }

    _befehl(methode) {
        this._proxy?.call(methode, null, Gio.DBusCallFlags.NONE, -1, null, null);
    }

    _oeffnen() {
        this.menu.close();
        // Läuft Spotify schon, holt GNOME das Fenster nach vorne, sonst startet es.
        const app = Shell.AppSystem.get_default().lookup_app('spotify.desktop');
        if (app)
            app.activate();
        else
            Main.notifyError('Spotify-Menü', 'Spotify ist nicht installiert (Schalter spotify in einstellungen.nix).');
    }

    destroy() {
        if (this._watchId)
            Gio.bus_unwatch_name(this._watchId);
        this._watchId = 0;
        if (this._proxy && this._proxySignal)
            this._proxy.disconnect(this._proxySignal);
        this._proxy = null;
        super.destroy();
    }
});

export default class SpotifyMenueExtension extends Extension {
    enable() {
        this._knopf = new SpotifyKnopf(this);
        // Rechts oben, direkt links neben WLAN/Ton/Akku
        Main.panel.addToStatusArea(this.uuid, this._knopf, 0, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
