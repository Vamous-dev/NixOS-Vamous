// Wetter für GNOME, ohne Ortsanzeige (zum Streamen). Gegenstück zum KDE-Widget
// pakete/wetter-widget: oben in der Leiste Symbol + Temperatur, ein Klick zeigt
// Details und 7 Tage. Den Ort tippst du einmal im Menü ein; gespeichert wird nur
// die grobe Lage (0,1 Grad, etwa 10 km) in ~/.config/nixos-config/wetter.json.
// Eine Abfrage alle 30 Minuten bei Open-Meteo (ohne Konto), sonst läuft nichts.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import Soup from 'gi://Soup?version=3.0';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const DATEI = GLib.build_filenamev([GLib.get_user_config_dir(), 'nixos-config', 'wetter.json']);
const senkrecht = props => new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, ...props});

// Wetter-Code (WMO) → GNOME-Symbol und Text (wie im KDE-Widget)
function symbol(code, tag) {
    if (code === 0 || code === 1) return tag ? 'weather-clear-symbolic' : 'weather-clear-night-symbolic';
    if (code === 2) return tag ? 'weather-few-clouds-symbolic' : 'weather-few-clouds-night-symbolic';
    if (code === 3) return 'weather-overcast-symbolic';
    if (code === 45 || code === 48) return 'weather-fog-symbolic';
    if (code >= 51 && code <= 57) return 'weather-showers-scattered-symbolic';
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return 'weather-showers-symbolic';
    if ((code >= 71 && code <= 77) || code === 85 || code === 86) return 'weather-snow-symbolic';
    if (code >= 95) return 'weather-storm-symbolic';
    return 'weather-overcast-symbolic';
}
const TEXTE = {0: 'Klar', 1: 'Überwiegend klar', 2: 'Teils bewölkt', 3: 'Bedeckt', 45: 'Nebel', 48: 'Reifnebel',
    51: 'Leichter Niesel', 53: 'Niesel', 55: 'Starker Niesel', 56: 'Gefrierender Niesel', 57: 'Gefrierender Niesel',
    61: 'Leichter Regen', 63: 'Regen', 65: 'Starker Regen', 66: 'Gefrierender Regen', 67: 'Gefrierender Regen',
    71: 'Leichter Schnee', 73: 'Schnee', 75: 'Starker Schnee', 77: 'Schneegriesel',
    80: 'Leichte Schauer', 81: 'Schauer', 82: 'Starke Schauer', 85: 'Schneeschauer', 86: 'Starke Schneeschauer',
    95: 'Gewitter', 96: 'Gewitter mit Hagel', 99: 'Gewitter mit Hagel'};
const richtung = g => ['N', 'NO', 'O', 'SO', 'S', 'SW', 'W', 'NW'][Math.round(g / 45) % 8];
const rund = x => { const r = Math.round(x); return (r < 0 ? `−${-r}` : String(r === 0 ? 0 : r)) + '°'; };
function wochentag(datum, i) {
    if (i === 0) return 'Heute';
    const [j, m, t] = datum.split('-').map(Number);
    return ['So', 'Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa'][new Date(j, m - 1, t).getDay()];
}

function lesen() {
    try {
        const [, inhalt] = GLib.file_get_contents(DATEI);
        return JSON.parse(new TextDecoder().decode(inhalt));
    } catch (e) {
        return {};
    }
}
function schreiben(daten) {
    try {
        GLib.mkdir_with_parents(GLib.path_get_dirname(DATEI), 0o700);
        GLib.file_set_contents(DATEI, JSON.stringify(daten));
    } catch (e) {
        console.warn(`Wetter: konnte ${DATEI} nicht schreiben: ${e.message}`);
    }
}

const WetterKnopf = GObject.registerClass(
class WetterKnopf extends PanelMenu.Button {
    _init() {
        super._init(0.5, 'Wetter', false);
        this._soup = new Soup.Session({timeout: 20, user_agent: 'wetter-gnome'});
        this._abbruch = new Gio.Cancellable();
        const gespeichert = lesen();
        this._lage = gespeichert.lage || '';
        this._d = gespeichert.letzteDaten || null;
        this._fehler = '';

        const leiste = new St.BoxLayout({style_class: 'panel-status-indicators-box'});
        this._leistenSymbol = new St.Icon({icon_name: 'weather-overcast-symbolic', style_class: 'system-status-icon'});
        this._leistenText = new St.Label({text: '…', y_align: Clutter.ActorAlign.CENTER});
        leiste.add_child(this._leistenSymbol);
        leiste.add_child(this._leistenText);
        this.add_child(leiste);

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('wetter-menue');
        this._spalte = senkrecht({style_class: 'wetter-spalte', x_expand: true});
        item.add_child(this._spalte);
        this.menu.addMenuItem(item);

        this._zeigeAnzeige();
        if (this._lage)
            this._laden();
        else
            this._zeichnen();
        this._takt = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, 30 * 60, () => {
            if (this._lage) this._laden();
            return GLib.SOURCE_CONTINUE;
        });
    }

    _holen(url, fertig) {
        const nachricht = Soup.Message.new('GET', url);
        this._soup.send_and_read_async(nachricht, GLib.PRIORITY_DEFAULT, this._abbruch, (s, ergebnis) => {
            try {
                const bytes = s.send_and_read_finish(ergebnis);
                if (nachricht.get_status() !== 200) throw new Error(`HTTP ${nachricht.get_status()}`);
                fertig(JSON.parse(new TextDecoder().decode(bytes.get_data())));
            } catch (e) {
                if (!e.matches?.(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED))
                    fertig(null);
            }
        });
    }

    _laden() {
        const [lat, lon] = this._lage.split(',');
        if (!lon) return;
        const url = `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}` +
            '&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,wind_direction_10m,is_day' +
            '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max' +
            '&timezone=auto&forecast_days=7';
        this._holen(url, neu => {
            if (neu?.current && neu?.daily) {
                // nur das Nötige behalten (ohne Koordinaten und Zeitzonen-Namen)
                this._d = {current: neu.current, daily: neu.daily, stand: Date.now()};
                this._fehler = '';
                schreiben({lage: this._lage, letzteDaten: this._d});
            } else {
                this._fehler = 'keine Verbindung';
                this._nochmal ??= GLib.timeout_add_seconds(GLib.PRIORITY_LOW, 5 * 60, () => {
                    this._nochmal = null;
                    this._laden();
                    return GLib.SOURCE_REMOVE;
                });
            }
            this._zeichnen();
        });
    }

    _leeren() {
        this._spalte.destroy_all_children();
    }

    _zeigeAnzeige() {
        this._einrichten = !this._lage;
        this._zeichnen();
    }

    _zeichnen() {
        const d = this._d;
        // Leiste
        if (d) {
            this._leistenSymbol.icon_name = symbol(d.current.weather_code, d.current.is_day !== 0);
            this._leistenText.text = rund(d.current.temperature_2m);
        } else {
            this._leistenText.text = this._lage ? '…' : 'Wetter';
        }
        this._leeren();
        if (this._einrichten) {
            this._zeichneEinrichtung();
            return;
        }
        if (!d) {
            this._spalte.add_child(new St.Label({
                style_class: 'wetter-blass',
                text: this._fehler ? 'Keine Verbindung. Wird gleich nochmal versucht.' : 'Lade Wetter …',
            }));
            this._spalte.add_child(this._fuss());
            return;
        }
        const oben = new St.BoxLayout({style_class: 'wetter-oben'});
        oben.add_child(new St.Icon({icon_name: symbol(d.current.weather_code, d.current.is_day !== 0), icon_size: 64, style_class: 'wetter-gross'}));
        const rechts = senkrecht({y_align: Clutter.ActorAlign.CENTER});
        rechts.add_child(new St.Label({style_class: 'wetter-temperatur', text: rund(d.current.temperature_2m)}));
        rechts.add_child(new St.Label({style_class: 'wetter-text', text: TEXTE[d.current.weather_code] || 'Wetter'}));
        oben.add_child(rechts);
        this._spalte.add_child(oben);
        this._spalte.add_child(new St.Label({
            style_class: 'wetter-blass',
            text: `gefühlt ${rund(d.current.apparent_temperature)}  ·  Wind ${Math.round(d.current.wind_speed_10m)} km/h ${richtung(d.current.wind_direction_10m)}  ·  ${Math.round(d.current.relative_humidity_2m)} %`,
        }));
        const tage = new St.BoxLayout({style_class: 'wetter-tage', x_expand: true});
        const n = Math.min(7, d.daily.time.length);
        for (let i = 0; i < n; i++) {
            const tag = senkrecht({style_class: 'wetter-tag', x_expand: true});
            tag.add_child(new St.Label({style_class: i === 0 ? 'wetter-tagname wetter-heute' : 'wetter-tagname', text: wochentag(d.daily.time[i], i), x_align: Clutter.ActorAlign.CENTER}));
            tag.add_child(new St.Icon({icon_name: symbol(d.daily.weather_code[i], true), icon_size: 22, x_align: Clutter.ActorAlign.CENTER}));
            tag.add_child(new St.Label({style_class: 'wetter-max', text: rund(d.daily.temperature_2m_max[i]), x_align: Clutter.ActorAlign.CENTER}));
            tag.add_child(new St.Label({style_class: 'wetter-min', text: rund(d.daily.temperature_2m_min[i]), x_align: Clutter.ActorAlign.CENTER}));
            const p = d.daily.precipitation_probability_max?.[i];
            tag.add_child(new St.Label({style_class: 'wetter-regen', text: p !== null && p !== undefined && p >= 20 ? `${p} %` : ' ', x_align: Clutter.ActorAlign.CENTER}));
            tage.add_child(tag);
        }
        this._spalte.add_child(tage);
        this._spalte.add_child(this._fuss());
    }

    _fuss() {
        const fuss = new St.BoxLayout({style_class: 'wetter-fuss', x_expand: true});
        const stand = this._d ? new Date(this._d.stand) : null;
        const zeit = stand ? `${String(stand.getHours()).padStart(2, '0')}:${String(stand.getMinutes()).padStart(2, '0')}` : '–';
        fuss.add_child(new St.Label({style_class: 'wetter-klein', x_expand: true, y_align: Clutter.ActorAlign.CENTER,
            text: `${this._fehler ? 'offline · ' : ''}Stand ${zeit} · Open-Meteo.com`}));
        const neu = new St.Button({style_class: 'wetter-link', label: 'Neu laden', can_focus: true});
        neu.connect('clicked', () => this._laden());
        const ort = new St.Button({style_class: 'wetter-link', label: 'Ort ändern', can_focus: true});
        ort.connect('clicked', () => {
            this._einrichten = true;
            this._treffer = [];
            this._suchStatus = '';
            this._zeichnen();
        });
        fuss.add_child(neu);
        fuss.add_child(ort);
        return fuss;
    }

    _zeichneEinrichtung() {
        this._spalte.add_child(new St.Label({style_class: 'wetter-titel', text: 'Wetter einrichten'}));
        const hilfe = new St.Label({style_class: 'wetter-blass',
            text: 'Ort einmal eintippen, Enter. Er wird nur grob (etwa 10 km) gespeichert und danach nie angezeigt.'});
        hilfe.clutter_text.line_wrap = true;
        this._spalte.add_child(hilfe);
        const feld = new St.Entry({style_class: 'wetter-feld', hint_text: 'Stadt oder Postleitzahl', can_focus: true, x_expand: true});
        feld.clutter_text.connect('activate', () => this._suchen(feld.text));
        this._spalte.add_child(feld);
        if (this._suchStatus)
            this._spalte.add_child(new St.Label({style_class: 'wetter-blass', text: this._suchStatus}));
        for (const t of this._treffer ?? []) {
            const b = new St.Button({style_class: 'wetter-treffer', x_expand: true, can_focus: true,
                label: t.name + (t.admin1 ? `, ${t.admin1}` : '') + (t.country_code ? ` (${t.country_code})` : '')});
            b.connect('clicked', () => this._ortNehmen(t));
            this._spalte.add_child(b);
        }
        if (this._lage) {
            const ab = new St.Button({style_class: 'wetter-link', label: 'Abbrechen', can_focus: true, x_align: Clutter.ActorAlign.START});
            ab.connect('clicked', () => { this._einrichten = false; this._zeichnen(); });
            this._spalte.add_child(ab);
        }
        GLib.idle_add(GLib.PRIORITY_DEFAULT, () => { if (this.menu.isOpen) feld.grab_key_focus(); return GLib.SOURCE_REMOVE; });
    }

    _suchen(name) {
        name = name.trim();
        if (!name) return;
        this._suchStatus = 'suche …';
        this._treffer = [];
        this._zeichnen();
        this._holen(`https://geocoding-api.open-meteo.com/v1/search?count=5&language=de&format=json&name=${encodeURIComponent(name)}`, r => {
            this._treffer = r?.results ?? [];
            this._suchStatus = r === null ? 'keine Verbindung' : this._treffer.length === 0 ? 'nichts gefunden' : '';
            this._zeichnen();
        });
    }

    _ortNehmen(t) {
        this._lage = `${Math.round(t.latitude * 10) / 10},${Math.round(t.longitude * 10) / 10}`;
        this._treffer = [];
        this._suchStatus = '';
        this._einrichten = false;
        schreiben({lage: this._lage, letzteDaten: this._d});
        this._zeichnen();
        this._laden();
    }

    destroy() {
        this._abbruch.cancel();
        for (const q of [this._takt, this._nochmal])
            if (q) GLib.source_remove(q);
        this._takt = this._nochmal = null;
        super.destroy();
    }
});

export default class WetterExtension extends Extension {
    enable() {
        this._knopf = new WetterKnopf();
        // links neben der Uhr (Mitte der Leiste)
        Main.panel.addToStatusArea(this.uuid, this._knopf, 0, 'center');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
