// Plasma-Hülle des Leistungs-Widgets. Aussehen steht in Leistung.qml.
// Misst NICHT selbst: liest alle 5 Sekunden dieselbe kleine Datei wie das
// Temperatur-Widget ($XDG_RUNTIME_DIR/pc-temperatur.json, schreibt der PC-Wächter).
// Klick = KDE-Systemmonitor (zeigt jedes Programm einzeln).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string daten: ""
    readonly property string leseBefehl: "cat \"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/pc-temperatur.json\" 2>/dev/null; true"

    P5Support.DataSource {
        id: leser
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, d) => {
            if (quelle === root.leseBefehl) root.daten = String(d["stdout"] || "");
            leser.disconnectSource(quelle);
        }
    }
    Timer {
        interval: 5000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: leser.connectSource(root.leseBefehl)
    }

    // Passt sich der Größe an: wird das Miniprogramm größer oder kleiner gezogen,
    // wächst oder schrumpft der ganze Inhalt mit (Grundgröße 360 × 530).
    fullRepresentation: Item {
        Layout.minimumWidth: 200
        Layout.minimumHeight: 295
        Layout.preferredWidth: 360
        Layout.preferredHeight: 530
        Leistung {
        readonly property real zoomRoh: Math.max(0.3, Math.min(parent.width / 360, parent.height / 530))
        zoom: Math.abs(zoomRoh - 1) < 0.06 ? 1 : zoomRoh
        width: parent.width / zoom
        height: parent.height / zoom
        scale: zoom
        transformOrigin: Item.TopLeft
        json: root.daten
        onOeffnen: leser.connectSource("plasma-systemmonitor >/dev/null 2>&1 & # " + Date.now())
        }
    }
}
