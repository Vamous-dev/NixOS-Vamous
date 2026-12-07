// Befehls-Notiz für GNOME: Gegenstück zum KDE-Widget pakete/befehls-notiz.
// Symbol oben in der Leiste, ein Klick klappt die Notiz auf, mit vier Reitern:
//   Befehle   – Suche, eigene To-dos, Befehle (Klick = kopieren)
//   Shortcuts – Tastenkürzel als Tastenkappen
//   Notizen   – freies Textfeld, speichert automatisch (Abgleich mit Standard
//               Notes über denselben Helfer wie unter KDE, wenn eingeschaltet)
//   Trades    – die automatisch aufgenommenen Trades (Videos/Trades/trades.jsonl)
// Der Inhalt (Befehle/Kürzel) kommt aus inhalt.json, erzeugt in module/befehls-notiz.nix.
// Deine Daten: ~/.config/nixos-config/befehls-notiz.json (nur auf diesem PC).
// Läuft nur, solange das Menü offen ist (Trades alle 10 s, Abgleich wie unter KDE).
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import Pango from 'gi://Pango';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const DATEI = GLib.build_filenamev([GLib.get_user_config_dir(), 'nixos-config', 'befehls-notiz.json']);
const TRADES = GLib.build_filenamev([GLib.get_home_dir(), 'Videos', 'Trades']);
const REITER = ['Befehle', 'Shortcuts', 'Notizen', 'Trades'];
const HINWEISE = [
    'Klick auf einen Befehl = kopieren, dann im Terminal einfügen',
    'Tastenkürzel · Meta = Windows-Taste',
    'Speichert automatisch, bleibt nur auf diesem PC',
    'Automatisch aus Sierra Chart · ▶ öffnet das Video',
];
const senkrecht = props => new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, ...props});
const dekodieren = b => new TextDecoder().decode(b);

function jsonLesen(pfad, ersatz) {
    try {
        return JSON.parse(dekodieren(GLib.file_get_contents(pfad)[1]));
    } catch (e) {
        return ersatz;
    }
}
const zwei = n => String(n).padStart(2, '0');
const uhr = t => { const d = new Date(t * 1000); return `${zwei(d.getHours())}:${zwei(d.getMinutes())}:${zwei(d.getSeconds())}`; };
const zahl = x => x === null || x === undefined ? '–' : String(x);
function vorzeichen(x, nachkomma) {
    if (x === null || x === undefined) return '–';
    const t = nachkomma ? Math.abs(x).toFixed(nachkomma) : String(Math.abs(x));
    return (x > 0 ? '+' : x < 0 ? '−' : '±') + t;
}
function dauer(s) {
    if (s === undefined || s === null) return '';
    if (s < 60) return `${s} s`;
    const m = Math.floor(s / 60);
    return m < 60 ? `${m} min ${s % 60} s` : `${Math.floor(m / 60)} h ${m % 60} min`;
}
function tagText(t) {
    const d = new Date(t * 1000);
    const vorsatz = d.toDateString() === new Date().toDateString() ? 'Heute, ' : '';
    return `${vorsatz}${['So', 'Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa'][d.getDay()]} ${d.getDate()}.${d.getMonth() + 1}.${d.getFullYear()}`;
}
const klasseFuer = x => x === null || x === undefined ? 'bn-blass' : x > 0 ? 'bn-plus' : x < 0 ? 'bn-minus' : 'bn-blass';
const escape = t => GLib.markup_escape_text(String(t), -1);

// Ein Label mit Umbruch
function text(t, klasse = '', markup = false) {
    const l = new St.Label({style_class: klasse, x_expand: true});
    l.clutter_text.line_wrap = true;
    l.clutter_text.line_wrap_mode = Pango.WrapMode.WORD_CHAR;
    l.clutter_text.ellipsize = Pango.EllipsizeMode.NONE;
    if (markup)
        l.clutter_text.set_markup(t);
    else
        l.text = t;
    return l;
}

const NotizKnopf = GObject.registerClass(
class NotizKnopf extends PanelMenu.Button {
    _init(ext) {
        super._init(0.5, 'Befehls-Notiz', false);
        this._abschnitte = jsonLesen(GLib.build_filenamev([ext.path, 'inhalt.json']), []);
        this._daten = Object.assign({todos: [], zu: [], notizen: '', tradeNotizen: {}, tab: 0}, jsonLesen(DATEI, {}));
        this._suche = '';
        this._quellen = new Set();
        this._abgleich = {aktiv: false, laeuft: false, status: '', gesendet: ''};

        this.add_child(new St.Icon({icon_name: 'view-list-bullet-symbolic', style_class: 'system-status-icon'}));

        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
        item.add_style_class_name('bn-menue');
        const karte = senkrecht({style_class: 'bn-karte', x_expand: true});
        item.add_child(karte);
        this.menu.addMenuItem(item);

        // Kopf: Reiter, Hinweis, Suche
        this._reiterBox = new St.BoxLayout({style_class: 'bn-reiter'});
        karte.add_child(this._reiterBox);
        this._hinweis = new St.Label({style_class: 'bn-hinweis'});
        karte.add_child(this._hinweis);
        this._sucheFeld = new St.Entry({style_class: 'bn-suche', hint_text: 'Suchen …  (z. B. sierra, video, Meta)', can_focus: true, x_expand: true});
        this._sucheFeld.clutter_text.connect('text-changed', () => {
            this._suche = this._sucheFeld.text.trim().toLowerCase();
            this._inhaltZeichnen();
        });
        karte.add_child(this._sucheFeld);

        this._scroll = new St.ScrollView({style_class: 'bn-scroll', x_expand: true, y_expand: true,
            hscrollbar_policy: St.PolicyType.NEVER, vscrollbar_policy: St.PolicyType.AUTOMATIC});
        this._inhalt = senkrecht({style_class: 'bn-inhalt', x_expand: true});
        this._scroll.set_child(this._inhalt);
        karte.add_child(this._scroll);

        this._meldung = new St.Label({style_class: 'bn-meldung', visible: false, x_align: Clutter.ActorAlign.CENTER});
        karte.add_child(this._meldung);

        this.menu.connect('open-state-changed', (_m, offen) => {
            if (offen) {
                this._zeichnen();
                if (this._daten.tab === 2) this._abgleichen();
            } else {
                this._tradeTakt(false);
            }
        });
        // Abgleich mit Standard Notes: beim Start nachsehen, ob er an ist, dann alle 15 min
        this._timer('start', 5, () => this._abgleichStatus());
        this._abgleichTakt = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, 15 * 60, () => {
            if (this._abgleich.aktiv) this._abgleichen();
            return GLib.SOURCE_CONTINUE;
        });
        this._zeichnen();
    }

    // ── Hilfen ──
    _timer(name, sekunden, f) {
        if (this[`_t_${name}`]) GLib.source_remove(this[`_t_${name}`]);
        this[`_t_${name}`] = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, sekunden, () => {
            this[`_t_${name}`] = null;
            f();
            return GLib.SOURCE_REMOVE;
        });
    }

    _speichern() {
        this._timer('speichern', 1, () => {
            try {
                GLib.mkdir_with_parents(GLib.path_get_dirname(DATEI), 0o700);
                GLib.file_set_contents(DATEI, JSON.stringify(this._daten));
            } catch (e) {
                console.warn(`Befehls-Notiz: ${e.message}`);
            }
        });
    }

    _kopieren(t) {
        St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, t);
        this._meldung.text = `✓  Kopiert: ${t.trim()}`;
        this._meldung.visible = true;
        this._timer('meldung', 2, () => { this._meldung.visible = false; });
    }

    _knopf(label, klasse, aktion) {
        const b = new St.Button({style_class: klasse, label, can_focus: true});
        b.connect('clicked', aktion);
        return b;
    }

    // ── Zeichnen ──
    _zeichnen() {
        const tab = this._daten.tab;
        this._reiterBox.destroy_all_children();
        REITER.forEach((name, i) => {
            this._reiterBox.add_child(this._knopf(name, i === tab ? 'bn-tab bn-tab-aktiv' : 'bn-tab', () => {
                this._daten.tab = i;
                this._speichern();
                this._zeichnen();
                if (i === 2) this._abgleichen();
            }));
        });
        this._hinweis.text = HINWEISE[tab];
        this._sucheFeld.visible = tab <= 1;
        this._tradeTakt(tab === 3 && this.menu.isOpen);
        this._inhaltZeichnen();
    }

    _inhaltZeichnen() {
        this._inhalt.destroy_all_children();
        const tab = this._daten.tab;
        if (tab <= 1)
            this._listeZeichnen(tab);
        else if (tab === 2)
            this._notizenZeichnen();
        else
            this._tradesZeichnen();
    }

    _passt(e) {
        if (!this._suche) return true;
        return `${e.befehl || ''} ${e.taste || ''} ${e.text || ''}`.toLowerCase().includes(this._suche);
    }

    _abschnittKopf(titel, zusatz) {
        const zu = !this._suche && this._daten.zu.includes(titel);
        const kopf = new St.Button({style_class: 'bn-abschnitt', x_expand: true, can_focus: true});
        const zeile = new St.BoxLayout({x_expand: true});
        zeile.add_child(new St.Label({style_class: 'bn-abschnitt-titel', text: `${zu ? '▸' : '▾'}  ${titel.toUpperCase()}`}));
        zeile.add_child(new St.Label({style_class: 'bn-abschnitt-zusatz', text: zusatz || '', x_expand: true, x_align: Clutter.ActorAlign.END}));
        kopf.set_child(zeile);
        kopf.connect('clicked', () => {
            const i = this._daten.zu.indexOf(titel);
            if (i >= 0) this._daten.zu.splice(i, 1); else this._daten.zu.push(titel);
            this._speichern();
            this._inhaltZeichnen();
        });
        this._inhalt.add_child(kopf);
        return zu;
    }

    _listeZeichnen(tab) {
        let treffer = 0;
        if (tab === 0 && !this._suche) {
            const todos = this._daten.todos;
            const fertig = todos.filter(t => t.f).length;
            if (!this._abschnittKopf('Meine To-dos', todos.length ? `${fertig} von ${todos.length} erledigt` : '')) {
                todos.forEach((t, i) => {
                    const zeile = new St.BoxLayout({style_class: 'bn-todo', x_expand: true});
                    const haken = this._knopf(t.f ? '✓' : ' ', t.f ? 'bn-haken bn-haken-an' : 'bn-haken', () => {
                        todos[i] = {t: t.t, f: !t.f};
                        this._speichern();
                        this._inhaltZeichnen();
                    });
                    zeile.add_child(haken);
                    zeile.add_child(text(t.t, t.f ? 'bn-todo-text bn-erledigt' : 'bn-todo-text'));
                    zeile.add_child(this._knopf('×', 'bn-weg', () => {
                        todos.splice(i, 1);
                        this._speichern();
                        this._inhaltZeichnen();
                    }));
                    this._inhalt.add_child(zeile);
                });
                const neu = new St.Entry({style_class: 'bn-neu', hint_text: '+  Neue Aufgabe eintippen, Enter drücken', can_focus: true, x_expand: true});
                neu.clutter_text.connect('activate', () => {
                    const t = neu.text.trim();
                    if (!t) return;
                    todos.push({t, f: false});
                    this._speichern();
                    this._inhaltZeichnen();
                });
                this._inhalt.add_child(neu);
            }
        }
        for (const a of this._abschnitte) {
            if ((a.tab || 0) !== tab) continue;
            const eintraege = a.eintraege.filter(e => this._passt(e));
            if (!eintraege.length) continue;
            treffer += eintraege.length;
            if (this._abschnittKopf(a.titel, a.hinweis)) continue;
            for (const e of eintraege)
                this._inhalt.add_child(this._eintrag(e));
        }
        if (this._suche && !treffer)
            this._inhalt.add_child(text(`Nichts gefunden für „${this._sucheFeld.text.trim()}“.`, 'bn-blass bn-mitte'));
    }

    _eintrag(e) {
        const zeile = new St.BoxLayout({style_class: 'bn-eintrag', x_expand: true});
        if (e.befehl) {
            const pille = new St.Button({style_class: 'bn-befehl', can_focus: true, y_align: Clutter.ActorAlign.START});
            const innen = new St.BoxLayout();
            const l = new St.Label({style_class: 'bn-befehl-text', text: e.befehl.trim()});
            l.clutter_text.ellipsize = Pango.EllipsizeMode.END;
            innen.add_child(l);
            innen.add_child(new St.Icon({icon_name: 'edit-copy-symbolic', icon_size: 13, style_class: 'bn-kopier'}));
            pille.set_child(innen);
            pille.connect('clicked', () => this._kopieren(e.befehl));
            zeile.add_child(pille);
        } else if (e.taste) {
            const tasten = new St.BoxLayout({style_class: 'bn-tasten', y_align: Clutter.ActorAlign.START});
            e.taste.split('+').forEach((t, i) => {
                if (i > 0) tasten.add_child(new St.Label({style_class: 'bn-plus-zeichen', text: '+', y_align: Clutter.ActorAlign.CENTER}));
                tasten.add_child(new St.Label({style_class: 'bn-taste', text: t}));
            });
            zeile.add_child(tasten);
        }
        if (e.text)
            zeile.add_child(text(e.text, 'bn-beschreibung', true));
        return zeile;
    }

    // ── Notizen ──
    _notizenZeichnen() {
        // Dunkles Feld (wie VS Code); der Text beginnt oben, ein Klick irgendwo hinein setzt den Cursor
        const flaeche = senkrecht({style_class: 'bn-notizen', reactive: true, x_expand: true, y_expand: true});
        const feld = new St.Entry({style_class: 'bn-notizen-text', can_focus: true, x_expand: true,
            hint_text: 'Hier tippen … speichert von selbst'});
        flaeche.add_child(feld);
        flaeche.add_child(new St.Widget({y_expand: true}));
        flaeche.connect('button-press-event', () => {
            feld.grab_key_focus();
            return Clutter.EVENT_PROPAGATE;
        });
        const ct = feld.clutter_text;
        ct.single_line_mode = false;
        ct.activatable = false;
        ct.line_wrap = true;
        ct.line_wrap_mode = Pango.WrapMode.WORD_CHAR;
        feld.text = this._daten.notizen;
        ct.connect('text-changed', () => {
            this._daten.notizen = feld.text;
            this._speichern();
            if (this._abgleich.aktiv) this._timer('nachTippen', 20, () => this._abgleichen());
        });
        this._notizFeld = feld;
        feld.connect('destroy', () => { if (this._notizFeld === feld) this._notizFeld = null; });
        this._inhalt.add_child(flaeche);
        this._statusLabel = new St.Label({style_class: 'bn-status', text: this._abgleich.status, visible: this._abgleich.aktiv});
        this._statusLabel.connect('destroy', () => { this._statusLabel = null; });
        this._inhalt.add_child(this._statusLabel);
    }

    // ── Abgleich mit Standard Notes (gleicher Helfer wie unter KDE) ──
    _helfer(args, fertig) {
        const pfad = GLib.find_program_in_path('notizen-abgleich');
        if (!pfad) { fertig(null); return; }
        try {
            const p = Gio.Subprocess.new([pfad, ...args], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
            p.communicate_utf8_async(null, null, (pr, r) => {
                try {
                    const [, aus] = pr.communicate_utf8_finish(r);
                    fertig(JSON.parse(aus.trim()));
                } catch (e) {
                    fertig(null);
                }
            });
        } catch (e) {
            fertig(null);
        }
    }

    _abgleichStatus() {
        this._helfer(['status'], a => {
            this._abgleich.aktiv = !!a?.aktiv;
            if (!this._abgleich.aktiv) return;
            this._abgleich.status = a.verbunden ? 'Standard Notes …' : 'Standard Notes: notes-connect';
            this._statusZeigen();
            if (a.verbunden) this._abgleichen();
        });
    }

    _statusZeigen() {
        try {
            if (this._statusLabel) {
                this._statusLabel.text = this._abgleich.status;
                this._statusLabel.visible = this._abgleich.aktiv;
            }
        } catch (e) { /* Label schon weg */ }
    }

    _abgleichen() {
        const ab = this._abgleich;
        if (!ab.aktiv || ab.laeuft) return;
        const kodiert = encodeURIComponent(this._daten.notizen);
        if (kodiert.length > 100000) { ab.status = 'Standard Notes: Text zu lang'; return; }
        ab.laeuft = true;
        ab.gesendet = this._daten.notizen;
        this._helfer(['abgleich', kodiert], a => {
            ab.laeuft = false;
            if (!a) { ab.status = 'Standard Notes: Fehler'; this._statusZeigen(); return; }
            if (!a.ok) { ab.status = a.verbunden === false ? 'Standard Notes: notes-connect' : 'Standard Notes: Fehler'; this._statusZeigen(); return; }
            ab.status = `Standard Notes ✓ ${a.zeit}`;
            if (a.geaendert) {
                // inzwischen weitergetippt? Dann beides behalten, sonst die neue Fassung nehmen
                const jetzt = this._daten.notizen;
                this._daten.notizen = jetzt === ab.gesendet ? a.text
                    : `${jetzt.replace(/\n+$/, '')}\n\n----- vom Handy -----\n${a.text}`;
                this._speichern();
            }
            // nur neu zeichnen, wenn vom Handy etwas kam (sonst bleibt der Cursor, wo er ist)
            if (a.geaendert && this._daten.tab === 2 && this.menu.isOpen) this._inhaltZeichnen();
            else this._statusZeigen();
        });
    }

    // ── Trades ──
    _tradeTakt(an) {
        if (an && !this._tradeQuelle) {
            this._tradeQuelle = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, 10, () => {
                if (this._daten.tab === 3 && this.menu.isOpen) this._inhaltZeichnen();
                return GLib.SOURCE_CONTINUE;
            });
        } else if (!an && this._tradeQuelle) {
            GLib.source_remove(this._tradeQuelle);
            this._tradeQuelle = null;
        }
    }

    _tradesLesen() {
        let zeilen = [];
        try {
            zeilen = dekodieren(GLib.file_get_contents(GLib.build_filenamev([TRADES, 'trades.jsonl']))[1]).split('\n');
        } catch (e) {
            return [];
        }
        const liste = [];
        for (const z of zeilen.slice(-500)) {
            if (!z.trim()) continue;
            try { liste.push(JSON.parse(z)); } catch (e) { /* kaputte Zeile überspringen */ }
        }
        return liste.reverse(); // neueste oben
    }

    _tradesZeichnen() {
        const trades = this._tradesLesen();
        const h = new Date().toDateString();
        const z = {n: 0, plus: 0, minus: 0, dollar: 0, ticks: 0};
        for (const t of trades) {
            if (new Date(t.start * 1000).toDateString() !== h) continue;
            z.n++;
            if (t.dollar > 0) z.plus++; else if (t.dollar < 0) z.minus++;
            z.dollar += t.dollar || 0;
            z.ticks += (t.ticks || 0) * (t.menge || 1);
        }
        const heute = new St.BoxLayout({style_class: 'bn-heute', x_expand: true});
        const links = senkrecht({x_expand: true});
        links.add_child(new St.Label({style_class: 'bn-abschnitt-titel', text: 'HEUTE'}));
        links.add_child(new St.Label({style_class: 'bn-text',
            text: z.n ? `${z.n} Trades · ${z.plus} Gewinn · ${z.minus} Verlust · ${vorzeichen(Math.round(z.ticks * 10) / 10)} T` : 'Noch kein Trade heute'}));
        heute.add_child(links);
        if (z.n)
            heute.add_child(new St.Label({style_class: `bn-summe ${klasseFuer(z.dollar)}`, text: `${vorzeichen(z.dollar, 2)} $`, y_align: Clutter.ActorAlign.CENTER}));
        this._inhalt.add_child(heute);
        this._inhalt.add_child(this._knopf('Ordner öffnen', 'bn-knopf', () => this._oeffnen(TRADES)));
        if (!trades.length) {
            this._inhalt.add_child(text('Noch keine Trades. Sobald in Sierra Chart eine Position offen ist, wird automatisch aufgenommen.', 'bn-blass bn-mitte'));
            return;
        }
        let letzterTag = '';
        for (const t of trades.slice(0, 60)) {
            const tag = new Date(t.start * 1000).toDateString();
            if (tag !== letzterTag) {
                this._inhalt.add_child(new St.Label({style_class: 'bn-abschnitt-titel bn-tag', text: tagText(t.start).toUpperCase()}));
                letzterTag = tag;
            }
            this._inhalt.add_child(this._tradeKarte(t));
        }
    }

    _tradeKarte(t) {
        const n = this._daten.tradeNotizen[t.id] || {};
        const karte = senkrecht({style_class: 'bn-trade', x_expand: true});
        const kopf = new St.BoxLayout({style_class: 'bn-trade-kopf', x_expand: true});
        kopf.add_child(new St.Label({style_class: 'bn-symbol', text: `${t.symbol || '?'}`}));
        kopf.add_child(new St.Label({style_class: t.richtung === 'Long' ? 'bn-richtung bn-long' : 'bn-richtung bn-short', text: `${t.richtung} ${t.menge}`}));
        kopf.add_child(new St.Label({style_class: `bn-ergebnis ${klasseFuer(t.dollar)}`, x_expand: true, x_align: Clutter.ActorAlign.END,
            text: `${t.ticks !== null && t.ticks !== undefined ? `${vorzeichen(t.ticks)} T   ` : ''}${t.dollar !== null && t.dollar !== undefined ? `${vorzeichen(t.dollar, 2)} $` : ''}`}));
        karte.add_child(kopf);
        karte.add_child(text(`Ein <b>${escape(zahl(t.einstieg))}</b> ${uhr(t.start)}  →  Aus <b>${escape(zahl(t.ausstieg))}</b> ${uhr(t.ende)}  · Dauer <b>${dauer(t.dauer)}</b>`, 'bn-text', true));
        if (t.besterTicks !== null && t.besterTicks !== undefined)
            karte.add_child(text(`Bester Moment ${vorzeichen(t.besterTicks)} T · schlechtester ${vorzeichen(t.schlechtesterTicks)} T${t.konto ? ` · Konto ${t.konto}` : ''}`, 'bn-blass'));
        if (t.video) {
            const v = new St.BoxLayout({style_class: 'bn-video', x_expand: true});
            v.add_child(this._knopf('▶  Video', 'bn-abspielen', () => this._oeffnen(t.video)));
            const name = new St.Label({style_class: 'bn-blass bn-mono', text: t.video.split('/').pop(), x_expand: true, y_align: Clutter.ActorAlign.CENTER});
            name.clutter_text.ellipsize = Pango.EllipsizeMode.MIDDLE;
            v.add_child(name);
            v.add_child(this._knopf('Pfad kopieren', 'bn-knopf', () => this._kopieren(t.video)));
            karte.add_child(v);
        }
        const unten = new St.BoxLayout({style_class: 'bn-trade-unten', x_expand: true});
        const kommentar = new St.Entry({style_class: 'bn-kommentar', hint_text: 'Setup / Gedanke …', text: n.k || '', can_focus: true, x_expand: true});
        const sichern = () => {
            if (kommentar.text === (n.k || '')) return;
            this._daten.tradeNotizen[t.id] = Object.assign({}, this._daten.tradeNotizen[t.id], {k: kommentar.text});
            this._speichern();
        };
        kommentar.clutter_text.connect('activate', sichern);
        kommentar.clutter_text.connect('key-focus-out', sichern);
        unten.add_child(kommentar);
        unten.add_child(this._knopf(n.p ? '✓ nach Plan' : 'nach Plan', n.p ? 'bn-plan bn-plan-an' : 'bn-plan', () => {
            this._daten.tradeNotizen[t.id] = Object.assign({}, this._daten.tradeNotizen[t.id], {p: !n.p});
            this._speichern();
            this._inhaltZeichnen();
        }));
        karte.add_child(unten);
        return karte;
    }

    _oeffnen(pfad) {
        try {
            Gio.AppInfo.launch_default_for_uri(Gio.File.new_for_path(pfad).get_uri(), global.create_app_launch_context(0, -1));
            this.menu.close();
        } catch (e) {
            Main.notifyError('Befehls-Notiz', e.message);
        }
    }

    destroy() {
        this._tradeTakt(false);
        for (const k of Object.keys(this))
            if (k.startsWith('_t_') && this[k]) GLib.source_remove(this[k]);
        if (this._abgleichTakt) GLib.source_remove(this._abgleichTakt);
        this._abgleichTakt = null;
        // Ungespeichertes sofort sichern
        try {
            GLib.mkdir_with_parents(GLib.path_get_dirname(DATEI), 0o700);
            GLib.file_set_contents(DATEI, JSON.stringify(this._daten));
        } catch (e) { /* egal */ }
        super.destroy();
    }
});

export default class BefehleExtension extends Extension {
    enable() {
        this._knopf = new NotizKnopf(this);
        Main.panel.addToStatusArea(this.uuid, this._knopf, 1, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
