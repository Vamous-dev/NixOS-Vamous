// Spotify-Menü für GNOME: grünes Symbol oben rechts (neben WLAN/Ton). Steuert
// Spotify ganz ohne Fenster: Play/Pause, Zurück/Weiter, Lautstärke, Zufall,
// Wiederholen, Lieblingssongs und Playlists.
// Gegenstück zum KDE-Widget pakete/spotify-menue. Alles läuft über den Befehl
// "spotify-menu" (module/spotify-menue.nix), abgefragt wird nur bei offenem Menü.
// Inoffiziell, kein Produkt von Spotify AB.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const senkrecht = props => new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, ...props});

const SpotifyKnopf = GObject.registerClass(
class SpotifyKnopf extends PanelMenu.Button {
    _init(ext) {
        super._init(0.5, 'Spotify', false);
        this._stand = {angemeldet: true, laeuft: false};
        this._timer = 0;
        this._beschaeftigt = false;
        this._coverUrl = null;

        this.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${ext.path}/symbol.svg`),
            style_class: 'system-status-icon',
        }));

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('spotify-menue');
        const spalte = senkrecht({style_class: 'spotify-spalte', x_expand: true});
        item.add_child(spalte);
        this.menu.addMenuItem(item);

        // ── Einmal anmelden ──
        this._anmeldeBox = senkrecht({style_class: 'spotify-texte', visible: false});
        const hilfe = new St.Label({
            style_class: 'spotify-hilfe',
            text: 'Einmal anmelden, dann spielt Spotify hier ohne Fenster. Es geht ein Fenster auf, im Browser zweimal auf „Zustimmen“ klicken (braucht Spotify Premium).',
        });
        hilfe.clutter_text.line_wrap = true;
        this._anmeldeBox.add_child(hilfe);
        this._anmeldeBox.add_child(this._breit('Bei Spotify anmelden', () => this._aktion(['login'])));
        spalte.add_child(this._anmeldeBox);

        this._hauptBox = senkrecht({style_class: 'spotify-spalte', x_expand: true});
        spalte.add_child(this._hauptBox);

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
        this._woanders = new St.Label({style_class: 'spotify-woanders', visible: false});
        texte.add_child(this._titel);
        texte.add_child(this._kuenstler);
        texte.add_child(this._woanders);
        oben.add_child(texte);
        this._hauptBox.add_child(oben);

        // ── Zufall · Zurück · Play/Pause · Weiter · Wiederholen ──
        this._knoepfe = new St.BoxLayout({style_class: 'spotify-knoepfe', x_align: Clutter.ActorAlign.CENTER});
        this._zufall = this._rund('⤮', () => this._aktion(['shuffle']), 'spotify-klein');
        this._zurueck = this._rund('⏮', () => this._aktion(['previous']));
        this._pause = this._rund('▶', () => this._aktion(['play-pause']), 'spotify-rund-gross');
        this._weiter = this._rund('⏭', () => this._aktion(['next']));
        this._wiederholen = this._rund('↻', () => this._aktion(['repeat']), 'spotify-klein');
        [this._zufall, this._zurueck, this._pause, this._weiter, this._wiederholen]
            .forEach(k => this._knoepfe.add_child(k));
        this._hauptBox.add_child(this._knoepfe);

        // ── Lautstärke ──
        this._lautZeile = new St.BoxLayout({style_class: 'spotify-laut', x_expand: true});
        this._lautZeile.add_child(this._rund('−', () => this._aktion(['volume-down']), 'spotify-mini'));
        this._leiste = new St.Widget({style_class: 'spotify-leiste', x_expand: true, reactive: true, y_align: Clutter.ActorAlign.CENTER});
        this._fuellung = new St.Widget({style_class: 'spotify-fuellung'});
        this._leiste.add_child(this._fuellung);
        this._leiste.connect('button-press-event', (actor, event) => {
            const [x] = event.get_coords();
            const [ax] = actor.get_transformed_position();
            const anteil = Math.max(0, Math.min(1, (x - ax) / Math.max(1, actor.width)));
            this._aktion(['volume', String(Math.round(anteil * 100))]);
            return Clutter.EVENT_STOP;
        });
        this._leiste.connect('notify::width', () => this._lautZeigen());
        this._lautZeile.add_child(this._leiste);
        this._lautZeile.add_child(this._rund('+', () => this._aktion(['volume-up']), 'spotify-mini'));
        this._lautZahl = new St.Label({style_class: 'spotify-zahl', y_align: Clutter.ActorAlign.CENTER});
        this._lautZeile.add_child(this._lautZahl);
        this._hauptBox.add_child(this._lautZeile);

        // ── Lieblingssongs · Playlists ──
        const zeile = new St.BoxLayout({style_class: 'spotify-zeile', x_expand: true});
        zeile.add_child(this._breit('♥  Lieblingssongs', () => this._aktion(['liked'])));
        this._plKnopf = this._breit('Playlists ▾', () => this._listeUmschalten(), false);
        zeile.add_child(this._plKnopf);
        this._hauptBox.add_child(zeile);
        this._liste = senkrecht({style_class: 'spotify-liste'});
        this._listeRahmen = new St.ScrollView({style_class: 'spotify-liste-rahmen', visible: false, x_expand: true});
        this._listeRahmen.set_child(this._liste);
        this._hauptBox.add_child(this._listeRahmen);

        // ── Fußzeile ──
        const fuss = new St.BoxLayout({style_class: 'spotify-fuss', x_align: Clutter.ActorAlign.CENTER});
        fuss.add_child(this._link('Große Spotify-App öffnen', () => this._aktion(['app'])));
        this._stopLink = this._link('Hintergrund beenden', () => this._aktion(['stop']));
        fuss.add_child(this._stopLink);
        spalte.add_child(fuss);
        spalte.add_child(new St.Label({
            style_class: 'spotify-hinweis',
            text: 'Inoffiziell, kein Produkt von Spotify AB',
            x_align: Clutter.ActorAlign.CENTER,
        }));

        this.menu.connect('open-state-changed', (_m, offen) => {
            if (offen) {
                this._abfragen();
                this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 2, () => {
                    if (!this._beschaeftigt)
                        this._abfragen();
                    return GLib.SOURCE_CONTINUE;
                });
            } else {
                this._timerAus();
                this._listeRahmen.visible = false;
                this._plKnopf.label = 'Playlists ▾';
            }
        });
        this._anzeigen();
    }

    _rund(zeichen, aktion, extra = '') {
        const k = new St.Button({style_class: `spotify-rund ${extra}`, label: zeichen, can_focus: true});
        k.connect('clicked', aktion);
        return k;
    }

    _breit(text, aktion, betont = true) {
        const k = new St.Button({
            style_class: betont ? 'spotify-breit' : 'spotify-breit spotify-breit-leise',
            label: text, can_focus: true, x_expand: true,
        });
        k.connect('clicked', aktion);
        return k;
    }

    _link(text, aktion) {
        const k = new St.Button({style_class: 'spotify-link', label: text, can_focus: true});
        k.connect('clicked', aktion);
        return k;
    }

    // spotify-menu aufrufen; die letzte Zeile der Ausgabe ist JSON
    _ausfuehren(args, fertig) {
        try {
            const p = Gio.Subprocess.new(['spotify-menu', ...args],
                Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
            p.communicate_utf8_async(null, null, (proc, res) => {
                let daten = null;
                try {
                    const [, aus] = proc.communicate_utf8_finish(res);
                    const zeile = (aus || '').trim().split('\n').pop();
                    daten = JSON.parse(zeile);
                } catch (e) {
                    daten = null;
                }
                fertig(daten);
            });
        } catch (e) {
            Main.notifyError('Spotify-Menü', `spotify-menu fehlt: ${e.message}`);
            fertig(null);
        }
    }

    _abfragen() {
        this._ausfuehren(['status'], d => {
            if (d && !Array.isArray(d)) {
                this._stand = d;
                this._anzeigen();
            }
        });
    }

    _aktion(args) {
        if (args[0] === 'login' || args[0] === 'app')
            this.menu.close();
        this._beschaeftigt = true;
        this._pause.opacity = 180;
        this._ausfuehren(args, d => {
            this._beschaeftigt = false;
            this._pause.opacity = 255;
            if (d && !Array.isArray(d)) {
                this._stand = d;
                this._anzeigen();
            }
        });
    }

    _listeUmschalten() {
        const offen = !this._listeRahmen.visible;
        this._listeRahmen.visible = offen;
        this._plKnopf.label = offen ? 'Playlists ▴' : 'Playlists ▾';
        if (!offen)
            return;
        this._liste.destroy_all_children();
        this._liste.add_child(new St.Label({style_class: 'spotify-kuenstler', text: 'lädt …'}));
        this._ausfuehren(['playlists'], d => {
            this._liste.destroy_all_children();
            (Array.isArray(d) ? d : []).forEach(pl => {
                const k = new St.Button({style_class: 'spotify-eintrag', label: pl.name, x_expand: true, can_focus: true});
                k.get_child()?.set_x_align?.(Clutter.ActorAlign.START);
                k.connect('clicked', () => {
                    this._listeUmschalten();
                    this._aktion(['playlist', pl.id]);
                });
                this._liste.add_child(k);
            });
            if (!Array.isArray(d) || d.length === 0)
                this._liste.add_child(new St.Label({style_class: 'spotify-kuenstler', text: 'Keine Playlists gefunden'}));
        });
    }

    _lautZeigen() {
        const v = this._stand.laeuft && this._stand.lautstaerke >= 0 ? this._stand.lautstaerke : 0;
        this._fuellung.width = Math.round(this._leiste.width * v / 100);
        this._fuellung.height = 6;
        this._lautZahl.text = this._stand.laeuft && this._stand.lautstaerke >= 0 ? `${v} %` : '';
    }

    _anzeigen() {
        const s = this._stand;
        const an = s.laeuft === true;
        this._anmeldeBox.visible = s.angemeldet === false;
        this._hauptBox.visible = s.angemeldet !== false;
        this._stopLink.visible = an;

        this._titel.text = !an ? 'Spotify ruht' : (s.titel || 'Nichts ausgewählt');
        this._kuenstler.text = !an ? '▶ drücken: spielt ohne Fenster' : (s.kuenstler || '');
        this._woanders.visible = an && !!s.geraet && s.hier === false;
        this._woanders.text = `läuft auf: ${s.geraet || ''} (▶ holt es hierher)`;

        this._pause.label = an && s.spielt ? '⏸' : '▶';
        this._wiederholen.label = s.wiederholen === 'track' ? '↻1' : '↻';
        for (const [k, gruen] of [[this._zufall, s.zufall === true],
            [this._wiederholen, s.wiederholen === 'track' || s.wiederholen === 'context']]) {
            if (gruen)
                k.add_style_class_name('spotify-an');
            else
                k.remove_style_class_name('spotify-an');
        }
        for (const k of [this._zufall, this._zurueck, this._weiter, this._wiederholen]) {
            k.reactive = an;
            k.opacity = an ? 255 : 90;
        }
        this._lautZeile.opacity = an ? 255 : 90;
        this._lautZeigen();

        const cover = an ? (s.cover || '') : '';
        if (cover !== this._coverUrl) {
            if (cover) {
                this._cover.set_child(new St.Icon({
                    gicon: new Gio.FileIcon({file: Gio.File.new_for_uri(cover)}),
                    icon_size: 64,
                }));
            } else {
                this._cover.set_child(this._notiz);
            }
            this._coverUrl = cover;
        }
    }

    _timerAus() {
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = 0;
    }

    destroy() {
        this._timerAus();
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
