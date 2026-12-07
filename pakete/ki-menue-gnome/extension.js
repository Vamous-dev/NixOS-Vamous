// KI-Menü für GNOME: Symbol oben rechts (neben WLAN/Ton), ein Klick zeigt alle
// KI-Assistenten. Ein Klick auf eine KI öffnet die echte App (Claude, Lumo ...) oder
// das schlanke KI-Fenster. Gegenstück zum KDE-Widget pakete/ki-menue. Die Liste
// kommt vom Befehl „ki-app“ und wird nur beim Aufklappen gelesen. Läuft nichts im Hintergrund.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const SPALTEN = 4;
const senkrecht = props => new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, ...props});

const KiKnopf = GObject.registerClass(
class KiKnopf extends PanelMenu.Button {
    _init(ext) {
        super._init(0.5, 'KI', false);
        this._abbruch = null;

        this.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${ext.path}/symbol.svg`),
            style_class: 'system-status-icon',
        }));

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('ki-menue');
        this._spalte = senkrecht({style_class: 'ki-spalte', x_expand: true});
        item.add_child(this._spalte);
        this.menu.addMenuItem(item);

        this.menu.connect('open-state-changed', (_m, offen) => {
            if (offen)
                this._laden();
        });
        this._zeigen([], true);
    }

    _befehl() {
        return GLib.find_program_in_path('ki-app');
    }

    _laden() {
        const pfad = this._befehl();
        if (!pfad) {
            this._zeigen([]);
            return;
        }
        this._abbruch?.cancel();
        this._abbruch = new Gio.Cancellable();
        try {
            const p = Gio.Subprocess.new([pfad], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
            p.communicate_utf8_async(null, this._abbruch, (proc, res) => {
                try {
                    const [, aus] = proc.communicate_utf8_finish(res);
                    this._zeigen(JSON.parse(aus).kis || []);
                } catch (e) {
                    if (!e.matches?.(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED))
                        this._zeigen([]);
                }
            });
        } catch (e) {
            this._zeigen([]);
        }
    }

    _zeigen(kis, leise = false) {
        this._spalte.destroy_all_children();
        if (kis.length === 0 && !leise) {
            const l = new St.Label({style_class: 'ki-hinweis', text: 'Keine KI in der Liste. In einstellungen.nix bei kiListe eintragen.', x_align: Clutter.ActorAlign.CENTER});
            l.clutter_text.line_wrap = true;
            this._spalte.add_child(l);
            return;
        }
        let reihe = null;
        kis.forEach((ki, i) => {
            if (i % SPALTEN === 0) {
                reihe = new St.BoxLayout({style_class: 'ki-reihe', x_expand: true});
                this._spalte.add_child(reihe);
            }
            const kachel = new St.Button({style_class: 'ki-kachel', can_focus: true, x_expand: true});
            const inhalt = senkrecht({x_align: Clutter.ActorAlign.CENTER});
            const farbe = /^#[0-9A-Fa-f]{6}$/.test(ki.farbe) ? ki.farbe : '#5B7CFA';
            // Echtes Logo (Symbol der App oder Logo der Seite), sonst farbiges Feld
            const logo = ki.symbol && (ki.symbol.charAt(0) !== '/' || GLib.file_test(ki.symbol, GLib.FileTest.EXISTS));
            if (logo) {
                inhalt.add_child(new St.Icon({gicon: Gio.icon_new_for_string(ki.symbol), icon_size: 40, x_align: Clutter.ActorAlign.CENTER}));
            } else inhalt.add_child(new St.Bin({
                style_class: 'ki-bild', style: `background-color: ${farbe};${ki.zeichen.length > 1 ? ' font-size: 15px;' : ''}`,
                x_align: Clutter.ActorAlign.CENTER,
                child: new St.Label({text: ki.zeichen, x_align: Clutter.ActorAlign.CENTER, y_align: Clutter.ActorAlign.CENTER, x_expand: true, y_expand: true}),
            }));
            const name = new St.Label({style_class: 'ki-name', text: ki.name, x_align: Clutter.ActorAlign.CENTER});
            name.clutter_text.ellipsize = 3; // Pango.EllipsizeMode.END
            inhalt.add_child(name);
            inhalt.add_child(new St.Label({style_class: 'ki-art', text: ki.hinweis || (ki.art === 'app' ? 'App' : 'Fenster'), x_align: Clutter.ActorAlign.CENTER}));
            kachel.set_child(inhalt);
            kachel.connect('clicked', () => this._starten(ki.id));
            reihe.add_child(kachel);
        });
    }

    _starten(id) {
        this.menu.close();
        const pfad = this._befehl();
        if (!pfad) {
            Main.notifyError('KI-Menü', 'Befehl ki-app fehlt (kiMenue in einstellungen.nix aus?)');
            return;
        }
        try {
            Gio.Subprocess.new([pfad, 'open', id], Gio.SubprocessFlags.STDOUT_SILENCE | Gio.SubprocessFlags.STDERR_SILENCE);
        } catch (e) {
            Main.notifyError('KI-Menü', `Konnte die KI nicht öffnen: ${e.message}`);
        }
    }

    destroy() {
        this._abbruch?.cancel();
        this._abbruch = null;
        super.destroy();
    }
});

export default class KiMenueExtension extends Extension {
    enable() {
        this._knopf = new KiKnopf(this);
        // Rechts oben, direkt links neben WLAN/Ton/Akku
        Main.panel.addToStatusArea(this.uuid, this._knopf, 0, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
