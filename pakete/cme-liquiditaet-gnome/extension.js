// CME Liquidity Tool für GNOME: Symbol oben rechts (neben WLAN/Ton). Ein Klick
// öffnet das kleine eigene Fenster (Befehl cme-liquidity), ein zweiter Klick
// klappt es wieder weg. Gegenstück zum KDE-Widget pakete/cme-liquiditaet.
// Inoffiziell, kein Produkt von CME Group.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const CmeKnopf = GObject.registerClass(
class CmeKnopf extends PanelMenu.Button {
    _init(ext) {
        super._init(0.5, 'CME Liquidity Tool', true);
        this.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${ext.path}/symbol.svg`),
            style_class: 'system-status-icon',
        }));
    }

    vfunc_event(event) {
        const typ = event.type();
        if (typ === Clutter.EventType.BUTTON_RELEASE || typ === Clutter.EventType.TOUCH_END) {
            try {
                GLib.spawn_command_line_async('cme-liquidity');
            } catch (e) {
                Main.notifyError('CME Liquidity Tool', String(e));
            }
            return Clutter.EVENT_STOP;
        }
        return Clutter.EVENT_PROPAGATE;
    }
});

export default class CmeErweiterung extends Extension {
    enable() {
        this._knopf = new CmeKnopf(this);
        Main.panel.addToStatusArea(this.uuid, this._knopf, 0, 'right');
    }

    disable() {
        this._knopf?.destroy();
        this._knopf = null;
    }
}
