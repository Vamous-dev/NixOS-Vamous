// Aufnahme-Menü für GNOME (Gegenstück zum KDE-Widget pakete/aufnahme-menue).
// Symbol oben rechts, ein Klick klappt auf: Aufnehmen/Stopp, Bildschirm oder
// Bereich/Fenster, PC-Ton, Mikro, max. 5 Minuten, letzte Aufnahme, Ordner, Loom.
// Die Aufnahme macht der Befehl screen-record (gpu-screen-recorder).
// Einstellungen: ~/.config/nixos-config/aufnahme.json. Abgefragt wird nur,
// solange das Menü offen ist oder eine Aufnahme läuft.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const DATEI = GLib.build_filenamev([GLib.get_user_config_dir(), 'nixos-config', 'aufnahme.json']);
const senkrecht = props => new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, ...props});
const zeit = s => `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;

const AufnahmeKnopf = GObject.registerClass(
class AufnahmeKnopf extends PanelMenu.Button {
    _init() {
        super._init(0.5, 'Aufnahme', false);
        this._opt = {bereich: false, pcTon: true, mikro: false, fuenfMinuten: false};
        try {
            Object.assign(this._opt, JSON.parse(new TextDecoder().decode(GLib.file_get_contents(DATEI)[1])));
        } catch (e) { /* noch nichts gespeichert */ }
        this._s = {laeuft: false, sekunden: 0, letzte: ''};

        const leiste = new St.BoxLayout();
        this._symbol = new St.Icon({icon_name: 'media-record-symbolic', style_class: 'system-status-icon'});
        this._uhr = new St.Label({text: '', visible: false, y_align: Clutter.ActorAlign.CENTER, style_class: 'auf-leiste-zeit'});
        leiste.add_child(this._symbol);
        leiste.add_child(this._uhr);
        this.add_child(leiste);

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('auf-menue');
        this._spalte = senkrecht({style_class: 'auf-spalte', x_expand: true});
        item.add_child(this._spalte);
        this.menu.addMenuItem(item);

        this.menu.connect('open-state-changed', (_m, offen) => {
            if (offen) this._abfragen();
            this._takt();
        });
        this._abfragen();
    }

    _befehl(args, fertig) {
        const pfad = GLib.find_program_in_path('screen-record');
        if (!pfad) {
            Main.notifyError('Aufnahme', 'Der Befehl screen-record fehlt.');
            return;
        }
        try {
            const p = Gio.Subprocess.new([pfad, ...args], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
            p.communicate_utf8_async(null, null, (pr, r) => {
                let aus = '';
                try { [, aus] = pr.communicate_utf8_finish(r); } catch (e) { /* egal */ }
                fertig?.(aus);
            });
        } catch (e) {
            Main.notifyError('Aufnahme', e.message);
        }
    }

    _abfragen() {
        this._befehl(['status'], aus => {
            try { this._s = JSON.parse(aus.trim()); } catch (e) { return; }
            this._takt();
            this._zeichnen();
        });
    }

    _takt() {
        const an = this._s.laeuft || this.menu.isOpen;
        if (an && !this._quelle) {
            this._quelle = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 1, () => {
                this._abfragen();
                return GLib.SOURCE_CONTINUE;
            });
        } else if (!an && this._quelle) {
            GLib.source_remove(this._quelle);
            this._quelle = null;
        }
    }

    _setzen(name, wert) {
        this._opt[name] = wert;
        try {
            GLib.mkdir_with_parents(GLib.path_get_dirname(DATEI), 0o700);
            GLib.file_set_contents(DATEI, JSON.stringify(this._opt));
        } catch (e) { /* egal */ }
        this._zeichnen();
    }

    _knopf(label, klasse, aktion, props = {}) {
        const b = new St.Button({style_class: klasse, label, can_focus: true, x_expand: true, ...props});
        b.connect('clicked', aktion);
        return b;
    }

    _zeichnen() {
        const s = this._s, o = this._opt;
        this._symbol.icon_name = s.laeuft ? 'media-playback-stop-symbolic' : 'media-record-symbolic';
        this._symbol.style_class = s.laeuft ? 'system-status-icon auf-rot' : 'system-status-icon';
        this._uhr.visible = s.laeuft;
        this._uhr.text = s.laeuft ? ` ${zeit(s.sekunden)}` : '';

        this._spalte.destroy_all_children();
        const gross = new St.Button({style_class: 'auf-start', can_focus: true, x_expand: true});
        const innen = new St.BoxLayout({x_align: Clutter.ActorAlign.CENTER});
        innen.add_child(new St.Widget({style_class: s.laeuft ? 'auf-punkt auf-eckig' : 'auf-punkt', y_align: Clutter.ActorAlign.CENTER}));
        innen.add_child(new St.Label({text: s.laeuft ? `Stopp  ${zeit(s.sekunden)}${o.fuenfMinuten ? ' / 05:00' : ''}` : 'Aufnehmen', y_align: Clutter.ActorAlign.CENTER}));
        gross.set_child(innen);
        gross.connect('clicked', () => {
            this.menu.close();
            if (s.laeuft) {
                this._befehl(['stop'], () => this._abfragen());
            } else {
                const args = ['start', o.bereich ? 'pick' : 'screen'];
                if (o.pcTon) args.push('audio');
                if (o.mikro) args.push('mic');
                if (o.fuenfMinuten) args.push('5min');
                this._befehl(args, () => this._abfragen());
            }
        });
        this._spalte.add_child(gross);

        if (!s.laeuft) {
            const art = new St.BoxLayout({style_class: 'auf-reihe', x_expand: true});
            art.add_child(this._knopf('Bildschirm', o.bereich ? 'auf-wahl' : 'auf-wahl auf-an', () => this._setzen('bereich', false)));
            art.add_child(this._knopf('Bereich / Fenster', o.bereich ? 'auf-wahl auf-an' : 'auf-wahl', () => this._setzen('bereich', true)));
            this._spalte.add_child(art);
            const ton = new St.BoxLayout({style_class: 'auf-reihe', x_expand: true});
            ton.add_child(this._knopf('PC-Ton', o.pcTon ? 'auf-wahl auf-an' : 'auf-wahl', () => this._setzen('pcTon', !o.pcTon)));
            ton.add_child(this._knopf('Mikro', o.mikro ? 'auf-wahl auf-an' : 'auf-wahl', () => this._setzen('mikro', !o.mikro)));
            ton.add_child(this._knopf('max. 5 Min', o.fuenfMinuten ? 'auf-wahl auf-an' : 'auf-wahl', () => this._setzen('fuenfMinuten', !o.fuenfMinuten)));
            this._spalte.add_child(ton);
            if (o.bereich)
                this._spalte.add_child(new St.Label({style_class: 'auf-klein', text: 'Beim Start fragt das System, was aufgenommen wird.'}));
        }
        const danach = new St.BoxLayout({style_class: 'auf-reihe', x_expand: true});
        danach.add_child(this._knopf('Letzte Aufnahme', 'auf-knopf', () => { this.menu.close(); this._befehl(['open-last']); },
            {reactive: !!s.letzte, opacity: s.letzte ? 255 : 100}));
        danach.add_child(this._knopf('Ordner Videos', 'auf-knopf', () => { this.menu.close(); this._befehl(['open-folder']); }));
        this._spalte.add_child(danach);
        this._spalte.add_child(this._knopf('Mit Link teilen (Loom, bis 5 Min)', 'auf-knopf', () => {
            this.menu.close();
            Gio.AppInfo.launch_default_for_uri('https://www.loom.com/looms/videos', global.create_app_launch_context(0, -1));
        }));
        if (s.letzte)
            this._spalte.add_child(new St.Label({style_class: 'auf-klein', text: s.letzte.split('/').pop()}));
    }

    destroy() {
        if (this._quelle) GLib.source_remove(this._quelle);
        this._quelle = null;
        super.destroy();
    }
});

export default class AufnahmeExtension extends Extension {
    enable() {
        this._knopf = new AufnahmeKnopf();
        Main.panel.addToStatusArea(this.uuid, this._knopf, 0, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
