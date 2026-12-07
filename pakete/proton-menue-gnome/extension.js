// Proton-Menü für GNOME: Symbol oben rechts (neben WLAN/Ton), ein Klick klappt
// die Proton-Web-Apps auf und kopiert deinen festen Meet-Link.
// Gegenstück zum KDE-Widget pakete/proton-menue (gleiche Kacheln, gleiche Farben).
// Inoffiziell, kein Produkt von Proton AG. Läuft nichts im Hintergrund.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

// Gleiche Liste wie im KDE-Widget (pakete/proton-menue/ui/ProtonMenue.qml)
const APPS = [
    {id: 'mail', name: 'Mail',     zeichen: '✉',  farbe: '#6D4AFF', url: 'https://mail.proton.me/'},
    {id: 'calendar', name: 'Kalender', zeichen: '31', farbe: '#5B7CFA', url: 'https://calendar.proton.me/'},
    {id: 'drive', name: 'Drive',    zeichen: '▰',  farbe: '#C44DDB', url: 'https://drive.proton.me/'},
    {id: 'docs', name: 'Docs',     zeichen: '≡',  farbe: '#3D8BF2', url: 'https://docs.proton.me/'},
    {id: 'sheets', name: 'Sheets',   zeichen: '▦',  farbe: '#1EA672', url: 'https://docs.proton.me/'},
    {id: 'meet', name: 'Meet',     zeichen: '▶',  farbe: '#7C6CF2', url: 'https://meet.proton.me/'},
    {id: 'lumo', name: 'Lumo',     zeichen: '✦',  farbe: '#8A5CF6', url: 'https://lumo.proton.me/'},
    {id: 'wallet', name: 'Wallet',   zeichen: '₿',  farbe: '#E0703C', url: 'https://wallet.proton.me/'},
];
const SPALTEN = 4;
const gueltig = l => /^https:\/\/\S+$/.test(l);
const senkrecht = props => new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, ...props});

const ProtonKnopf = GObject.registerClass(
class ProtonKnopf extends PanelMenu.Button {
    _init(ext) {
        super._init(0.5, 'Proton', false);
        this._settings = ext.getSettings();
        this._kopiertTimer = 0;

        this.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${ext.path}/symbol.svg`),
            style_class: 'system-status-icon',
        }));

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('proton-menue');
        const spalte = senkrecht({style_class: 'proton-spalte', x_expand: true});
        item.add_child(spalte);
        this.menu.addMenuItem(item);

        // ── Meet-Link ──
        this._meetKnopf = new St.Button({style_class: 'proton-meet', x_expand: true, can_focus: true});
        this._meetKnopf.connect('clicked', () => {
            const link = this._settings.get_string('meet-link');
            if (link)
                this._kopieren(link);
            else
                this._einrichten(true);
        });
        const aendern = new St.Button({style_class: 'proton-aendern', label: '✎', can_focus: true});
        aendern.connect('clicked', () => this._einrichten(true));
        this._aendernKnopf = aendern;
        this._meetZeile = new St.BoxLayout({x_expand: true});
        this._meetZeile.add_child(this._meetKnopf);
        this._meetZeile.add_child(aendern);
        spalte.add_child(this._meetZeile);

        // ── Meet-Link einmal eintragen ──
        this._einrichtBox = senkrecht({style_class: 'proton-einrichten', visible: false});
        const hilfe = new St.Label({
            style_class: 'proton-hilfe',
            text: 'In Proton Meet unter „Meine Räume“ beim persönlichen Meetingraum auf „Kopieren“ klicken und den Link hier einfügen. Er bleibt nur auf diesem PC.',
        });
        hilfe.clutter_text.line_wrap = true;
        this._einrichtBox.add_child(hilfe);
        this._feld = new St.Entry({style_class: 'proton-feld', hint_text: 'https://meet.proton.me/…', can_focus: true, x_expand: true});
        this._feld.clutter_text.connect('activate', () => this._speichern());
        this._feld.clutter_text.connect('text-changed', () => this._pruefen());
        this._einrichtBox.add_child(this._feld);
        const knopfZeile = new St.BoxLayout({style_class: 'proton-knopfzeile'});
        knopfZeile.add_child(this._knopf('Meet öffnen', () => this._oeffnen('meet', 'https://meet.proton.me/')));
        this._speichernKnopf = this._knopf('Speichern', () => this._speichern(), true);
        knopfZeile.add_child(this._speichernKnopf);
        knopfZeile.add_child(this._knopf('Abbrechen', () => this._einrichten(false)));
        this._einrichtBox.add_child(knopfZeile);
        spalte.add_child(this._einrichtBox);

        // ── Apps ──
        let reihe = null;
        APPS.forEach((app, i) => {
            if (i % SPALTEN === 0) {
                reihe = new St.BoxLayout({style_class: 'proton-reihe', x_expand: true});
                spalte.add_child(reihe);
            }
            const kachel = new St.Button({style_class: 'proton-kachel', can_focus: true, x_expand: true});
            const inhalt = senkrecht({x_align: Clutter.ActorAlign.CENTER});
            const bild = new St.Bin({
                style_class: app.zeichen.length > 1 ? 'proton-bild proton-bild-klein' : 'proton-bild',
                style: `background-color: ${app.farbe};`,
                x_align: Clutter.ActorAlign.CENTER,
                child: new St.Label({
                    text: app.zeichen,
                    x_align: Clutter.ActorAlign.CENTER,
                    y_align: Clutter.ActorAlign.CENTER,
                    x_expand: true, y_expand: true,
                }),
            });
            inhalt.add_child(bild);
            inhalt.add_child(new St.Label({style_class: 'proton-name', text: app.name, x_align: Clutter.ActorAlign.CENTER}));
            kachel.set_child(inhalt);
            kachel.connect('clicked', () => this._oeffnen(app.id, app.url));
            reihe.add_child(kachel);
        });

        spalte.add_child(new St.Label({
            style_class: 'proton-hinweis',
            text: 'Inoffiziell, kein Produkt von Proton AG',
            x_align: Clutter.ActorAlign.CENTER,
        }));

        this._settingsId = this._settings.connect('changed::meet-link', () => this._anzeigen());
        this.menu.connect('open-state-changed', (_m, offen) => {
            if (!offen)
                this._einrichten(false);
        });
        this._anzeigen();
    }

    _knopf(text, aktion, betont = false) {
        const k = new St.Button({
            style_class: betont ? 'proton-knopf proton-knopf-betont' : 'proton-knopf',
            label: text, can_focus: true,
        });
        k.connect('clicked', aktion);
        return k;
    }

    _anzeigen(kopiert = false) {
        const link = this._settings.get_string('meet-link');
        this._meetKnopf.label = kopiert ? 'Kopiert ✓' : link ? 'Meet-Link kopieren' : 'Meet-Link einrichten';
        this._aendernKnopf.visible = link !== '';
    }

    _einrichten(an) {
        this._meetZeile.visible = !an;
        this._einrichtBox.visible = an;
        if (an) {
            this._feld.text = this._settings.get_string('meet-link');
            this._pruefen();
            this._feld.grab_key_focus();
        }
    }

    _pruefen() {
        const t = this._feld.text.trim();
        const ok = t === '' || gueltig(t);
        this._speichernKnopf.reactive = ok;
        this._speichernKnopf.opacity = ok ? 255 : 100;
    }

    _speichern() {
        const t = this._feld.text.trim();
        if (t !== '' && !gueltig(t))
            return;
        this._settings.set_string('meet-link', t);
        this._einrichten(false);
    }

    _kopieren(text) {
        St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, text);
        this._anzeigen(true);
        if (this._kopiertTimer)
            GLib.source_remove(this._kopiertTimer);
        this._kopiertTimer = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 1600, () => {
            this._kopiertTimer = 0;
            this._anzeigen();
            return GLib.SOURCE_REMOVE;
        });
    }

    // Schlank öffnen über „proton-app“ (eigenes Proton-Fenster bzw. Lumo-App, nicht Brave).
    // Fehlt der Befehl, öffnet sich die Seite im Standard-Browser.
    _oeffnen(app, url) {
        this.menu.close();
        try {
            const pfad = GLib.find_program_in_path('proton-app');
            if (pfad) {
                Gio.Subprocess.new([pfad, app], Gio.SubprocessFlags.STDOUT_SILENCE | Gio.SubprocessFlags.STDERR_SILENCE);
                return;
            }
            Gio.AppInfo.launch_default_for_uri(url, global.create_app_launch_context(0, -1));
        } catch (e) {
            Main.notifyError('Proton-Menü', `Konnte ${app} nicht öffnen: ${e.message}`);
        }
    }

    destroy() {
        if (this._kopiertTimer)
            GLib.source_remove(this._kopiertTimer);
        this._kopiertTimer = 0;
        if (this._settingsId)
            this._settings.disconnect(this._settingsId);
        this._settingsId = 0;
        this._settings = null;
        super.destroy();
    }
});

export default class ProtonMenueExtension extends Extension {
    enable() {
        this._knopf = new ProtonKnopf(this);
        // Rechts oben, direkt links neben WLAN/Ton/Akku
        Main.panel.addToStatusArea(this.uuid, this._knopf, 0, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
