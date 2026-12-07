// Android-Menü für GNOME: Symbol oben rechts (neben WLAN/Ton), ein Klick zeigt alle
// installierten Android-Apps (Waydroid) mit Symbol. Ein Klick auf eine App startet sie.
// Gegenstück zum KDE-Widget pakete/android-menue. Die Liste kommt vom Befehl
// „android-apps“ und wird nur beim Aufklappen gelesen. Läuft nichts im Hintergrund.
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

const AndroidKnopf = GObject.registerClass(
class AndroidKnopf extends PanelMenu.Button {
    _init(ext) {
        super._init(0.5, 'Android-Apps', false);
        this._abbruch = null;

        this.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${ext.path}/symbol.svg`),
            style_class: 'system-status-icon',
        }));

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('android-menue');
        this._spalte = senkrecht({style_class: 'android-spalte', x_expand: true});
        item.add_child(this._spalte);
        this.menu.addMenuItem(item);

        this.menu.connect('open-state-changed', (_m, offen) => {
            if (offen)
                this._laden();
        });
        this._zeigen({eingerichtet: true, apps: []}, true);
    }

    _befehl() {
        return GLib.find_program_in_path('android-apps');
    }

    _laden() {
        const pfad = this._befehl();
        if (!pfad) {
            this._zeigen({eingerichtet: true, apps: []});
            return;
        }
        this._abbruch?.cancel();
        this._abbruch = new Gio.Cancellable();
        try {
            const p = Gio.Subprocess.new([pfad], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
            p.communicate_utf8_async(null, this._abbruch, (proc, res) => {
                try {
                    const [, aus] = proc.communicate_utf8_finish(res);
                    this._zeigen(JSON.parse(aus));
                } catch (e) {
                    if (!e.matches?.(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED))
                        this._zeigen({eingerichtet: true, apps: []});
                }
            });
        } catch (e) {
            this._zeigen({eingerichtet: true, apps: []});
        }
    }

    _zeigen(daten, leise = false) {
        this._spalte.destroy_all_children();
        const apps = daten.apps || [];

        if (daten.eingerichtet === false) {
            this._spalte.add_child(this._hinweis('Android ist noch nicht eingerichtet (einmalig, ca. 15 Minuten).'));
            const k = new St.Button({style_class: 'android-knopf', label: 'Android einrichten', can_focus: true, x_align: Clutter.ActorAlign.CENTER});
            k.connect('clicked', () => this._starten(['setup']));
            this._spalte.add_child(k);
            return;
        }
        if (apps.length === 0 && !leise)
            this._spalte.add_child(this._hinweis('Noch keine Android-Apps. Unten im Play Store holen.'));

        let reihe = null;
        apps.forEach((app, i) => {
            if (i % SPALTEN === 0) {
                reihe = new St.BoxLayout({style_class: 'android-reihe', x_expand: true});
                this._spalte.add_child(reihe);
            }
            const kachel = new St.Button({style_class: 'android-kachel', can_focus: true, x_expand: true});
            const inhalt = senkrecht({x_align: Clutter.ActorAlign.CENTER});
            let bild;
            if (app.symbol && GLib.file_test(app.symbol, GLib.FileTest.EXISTS)) {
                bild = new St.Icon({gicon: Gio.FileIcon.new(Gio.File.new_for_path(app.symbol)), icon_size: 40, x_align: Clutter.ActorAlign.CENTER});
            } else {
                bild = new St.Bin({
                    style_class: 'android-ersatz', x_align: Clutter.ActorAlign.CENTER,
                    child: new St.Label({text: (app.name || '?').charAt(0).toUpperCase(), x_align: Clutter.ActorAlign.CENTER, y_align: Clutter.ActorAlign.CENTER, x_expand: true, y_expand: true}),
                });
            }
            inhalt.add_child(bild);
            const name = new St.Label({style_class: 'android-name', text: app.name, x_align: Clutter.ActorAlign.CENTER});
            name.clutter_text.ellipsize = 3; // Pango.EllipsizeMode.END
            inhalt.add_child(name);
            kachel.set_child(inhalt);
            kachel.connect('clicked', () => this._starten(['open', app.paket]));
            reihe.add_child(kachel);
        });

        const store = new St.Button({style_class: 'android-store', label: '+ Apps holen (Play Store)', can_focus: true, x_align: Clutter.ActorAlign.CENTER});
        store.connect('clicked', () => this._starten(['store']));
        this._spalte.add_child(store);
    }

    _hinweis(text) {
        const l = new St.Label({style_class: 'android-hinweis', text, x_align: Clutter.ActorAlign.CENTER});
        l.clutter_text.line_wrap = true;
        return l;
    }

    _starten(argumente) {
        this.menu.close();
        const pfad = this._befehl();
        if (!pfad) {
            Main.notifyError('Android-Menü', 'Befehl android-apps fehlt (kindleApp in einstellungen.nix aus?)');
            return;
        }
        try {
            Gio.Subprocess.new([pfad, ...argumente], Gio.SubprocessFlags.STDOUT_SILENCE | Gio.SubprocessFlags.STDERR_SILENCE);
        } catch (e) {
            Main.notifyError('Android-Menü', `Konnte die App nicht starten: ${e.message}`);
        }
    }

    destroy() {
        this._abbruch?.cancel();
        this._abbruch = null;
        super.destroy();
    }
});

export default class AndroidMenueExtension extends Extension {
    enable() {
        this._knopf = new AndroidKnopf(this);
        // Rechts oben, direkt links neben WLAN/Ton/Akku
        Main.panel.addToStatusArea(this.uuid, this._knopf, 0, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
