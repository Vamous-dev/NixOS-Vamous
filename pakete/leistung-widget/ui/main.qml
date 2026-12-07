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

    fullRepresentation: Leistung {
        Layout.minimumWidth: 260
        Layout.minimumHeight: 420
        Layout.preferredWidth: 360
        Layout.preferredHeight: 530
        json: root.daten
        onOeffnen: leser.connectSource("plasma-systemmonitor >/dev/null 2>&1 & # " + Date.now())
    }
}
