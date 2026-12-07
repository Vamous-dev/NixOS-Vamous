// CPU-Temperatur für GNOME. Gegenstück zum KDE-Widget pakete/temperatur-widget:
// oben in der Leiste die Temperatur (farbig), ein Klick zeigt die Kurve der
// letzten 10 Minuten, CPU-Last, wer am meisten rechnet, und "Bericht kopieren".
// Misst NICHT selbst: liest alle 5 Sekunden die kleine Datei, die der PC-Wächter
// (system-waechter) in den Arbeitsspeicher schreibt ($XDG_RUNTIME_DIR/pc-temperatur.json).
import Clutter from 'gi://Clutter';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const DATEI = GLib.build_filenamev([GLib.get_user_runtime_dir(), 'pc-temperatur.json']);

function farbe(t, ab) {
    if (t === null || t === undefined) return [0.65, 0.69, 0.75];
    if (t < 70) return [0.29, 0.87, 0.5];
    if (t < 85) return [0.98, 0.8, 0.08];
    if (t < ab) return [0.98, 0.57, 0.24];
    return [0.97, 0.44, 0.44];
}
const hex = c => '#' + c.map(x => Math.round(x * 255).toString(16).padStart(2, '0')).join('');

function lesen() {
    try {
        const [ok, inhalt] = GLib.file_get_contents(DATEI);
        if (!ok) return null;
        const d = JSON.parse(new TextDecoder().decode(inhalt));
        const p = d.punkte || [];
        if (!p.length || Date.now() / 1000 - p[p.length - 1][0] > 30) return null;
        return d;
    } catch (e) {
        return null;
    }
}

const TemperaturKnopf = GObject.registerClass(
class TemperaturKnopf extends PanelMenu.Button {
    _init() {
        super._init(0.5, 'CPU-Temperatur');
        this._d = null;
        const box = new St.BoxLayout();
        box.add_child(new St.Icon({icon_name: 'temperature-symbolic', style_class: 'system-status-icon'}));
        this._wert = new St.Label({text: '–', y_align: Clutter.ActorAlign.CENTER});
        box.add_child(this._wert);
        this.add_child(box);

        const kopf = new PopupMenu.PopupBaseMenuItem({reactive: false});
        const spalte = new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, x_expand: true});
        this._titel = new St.Label({text: 'CPU-Temperatur', style_class: 'temperatur-titel'});
        this._zeile = new St.Label({text: '', style_class: 'temperatur-blass'});
        this._top = new St.Label({text: '', style_class: 'temperatur-blass'});
        spalte.add_child(this._titel);
        spalte.add_child(this._zeile);
        spalte.add_child(this._top);
        this._leistung = new St.Label({text: '', style_class: 'temperatur-blass'});
        spalte.add_child(this._leistung);
        kopf.add_child(spalte);
        this.menu.addMenuItem(kopf);

        const flaeche = new PopupMenu.PopupBaseMenuItem({reactive: false});
        this._kurve = new St.DrawingArea({style_class: 'temperatur-kurve'});
        this._kurve.connect('repaint', a => this._zeichnen(a));
        flaeche.add_child(this._kurve);
        this.menu.addMenuItem(flaeche);

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._bericht = this.menu.addAction('Bericht für Claude kopieren', () => this._berichtMachen());

        this._aktualisieren();
        this._takt = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, 5, () => {
            this._aktualisieren();
            return GLib.SOURCE_CONTINUE;
        });
    }

    _aktualisieren() {
        const d = lesen();
        this._d = d;
        const t = d && d.jetzt !== null ? Math.round(d.jetzt) : null;
        const ab = d?.ab ?? 92;
        this._wert.text = t === null ? ' –' : ` ${t}°`;
        this._wert.style = `color: ${hex(farbe(t, ab))};`;
        this._titel.text = t === null ? 'CPU-Temperatur' : `CPU-Temperatur: ${t} °C`;
        this._zeile.text = !d ? 'PC-Wächter läuft nicht'
            : d.update ? 'NixOS-Update läuft – Hitze ist dabei normal' : `CPU-Last ${d.cpu} %`;
        this._top.text = d?.top ? `Am meisten: ${d.top}` : '';
        this._top.visible = !!d?.top;
        // PC Performance: P-/E-Kerne, Arbeitsspeicher, Grafik
        const l = d?.leistung;
        const teile = [];
        if (l?.p !== null && l?.p !== undefined) teile.push(`P-Kerne ${l.p} %, E-Kerne ${l.e} %`);
        if (l?.ram !== undefined) teile.push(`RAM ${String(l.ram).replace('.', ',')} von ${l.ramGesamt} GB`);
        if (l?.gpu !== null && l?.gpu !== undefined) teile.push(`Grafik ${l.gpu} %${l.gpuMhz ? ` (${l.gpuMhz} MHz)` : ''}`);
        const mb = x => x === undefined || x === null ? '–' : (x >= 1 ? `${x.toFixed(1)} MB/s` : `${Math.round(x * 1024)} KB/s`);
        if (l?.leseMB !== undefined) teile.push(`Festplatte ↓ ${mb(l.leseMB)} ↑ ${mb(l.schreibMB)}, Netz ↓ ${mb(l.netzRein)} ↑ ${mb(l.netzRaus)}`);
        if (l?.watt !== null && l?.watt !== undefined) teile.push(`CPU-Strom ${l.watt.toFixed(1)} Watt` + (l.luefter ? `, Lüfter ${l.luefter} U/min` : ''));
        if (l?.cpuTop?.length) teile.push('Am meisten CPU: ' + l.cpuTop.slice(0, 3).map(x => `${x[0]} ${x[1]} %`).join(', '));
        if (l?.ramTop?.length) teile.push('Am meisten RAM: ' + l.ramTop.slice(0, 3).map(x => `${x[0]} ${x[1]} GB`).join(', '));
        this._leistung.text = teile.join('\n');
        this._leistung.visible = teile.length > 0;
        if (this.menu.isOpen) this._kurve.queue_repaint();
    }

    _zeichnen(flaeche) {
        const c = flaeche.get_context();
        const [w, h] = flaeche.get_surface_size();
        const unten = 30, oben = 105;
        const y = t => h - (Math.max(unten, Math.min(oben, t)) - unten) / (oben - unten) * h;
        const ab = this._d?.ab ?? 92;
        c.setLineWidth(1);
        for (const g of [50, 70, 90]) {
            c.setSourceRGBA(1, 1, 1, 0.08);
            c.moveTo(0, y(g)); c.lineTo(w, y(g)); c.stroke();
        }
        c.setSourceRGBA(0.97, 0.44, 0.44, 0.6);
        c.setDash([4, 4], 0);
        c.moveTo(0, y(ab)); c.lineTo(w, y(ab)); c.stroke();
        c.setDash([], 0);
        const p = this._d?.punkte ?? [];
        if (p.length >= 2) {
            const ende = p[p.length - 1][0];
            const x = z => w - (ende - z) / 600 * w;
            // CPU-Last als blasse Fläche
            c.setSourceRGBA(0.58, 0.77, 0.99, 0.15);
            c.moveTo(x(p[0][0]), h);
            for (const q of p) c.lineTo(x(q[0]), h - (q[2] || 0) / 100 * h);
            c.lineTo(x(ende), h); c.closePath(); c.fill();
            // Temperatur-Linie, farbig je Höhe
            c.setLineWidth(2);
            for (let i = 1; i < p.length; i++) {
                if (p[i][1] === null || p[i - 1][1] === null) continue;
                const [r, g, b] = farbe(p[i][1], ab);
                c.setSourceRGBA(r, g, b, 1);
                c.moveTo(x(p[i - 1][0]), y(p[i - 1][1])); c.lineTo(x(p[i][0]), y(p[i][1])); c.stroke();
            }
        }
        c.$dispose();
    }

    _berichtMachen() {
        try {
            GLib.spawn_command_line_async('heat-report');
            Main.notify('Hitze-Bericht', 'Wird erstellt … in ein paar Sekunden in der Zwischenablage und in Dokumente/Berichte.');
        } catch (e) {
            Main.notify('Hitze-Bericht', 'Ging nicht. Im Terminal eingeben: heat-report');
        }
    }

    destroy() {
        if (this._takt) GLib.source_remove(this._takt);
        this._takt = null;
        super.destroy();
    }
});

export default class TemperaturErweiterung extends Extension {
    enable() {
        this._knopf = new TemperaturKnopf();
        Main.panel.addToStatusArea(this.uuid, this._knopf, 1, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
