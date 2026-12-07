// Plasma-Hülle des Temperatur-Widgets. Aussehen steht in Temperatur.qml.
// Misst NICHT selbst: der PC-Wächter (system-waechter) schreibt alle 5 Sekunden
// eine kleine Datei in den Arbeitsspeicher ($XDG_RUNTIME_DIR/pc-temperatur.json),
// das Widget liest sie nur. Klick = heat-report (Bericht in die Zwischenablage).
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
    property int berichtStand: 0   // 0 nichts, 1 läuft, 2 kopiert, 3 Fehler
    readonly property string leseBefehl: "cat \"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/pc-temperatur.json\" 2>/dev/null; true"

    P5Support.DataSource {
        id: leser
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, d) => {
            if (quelle === root.leseBefehl) {
                root.daten = String(d["stdout"] || "");
            } else {
                root.berichtStand = Number(d["exit code"]) === 0 ? 2 : 3;
                zuruecksetzen.restart();
            }
            leser.disconnectSource(quelle);
        }
    }
    Timer {
        interval: 5000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: leser.connectSource(root.leseBefehl)
    }
    Timer { id: zuruecksetzen; interval: 4000; onTriggered: root.berichtStand = 0 }

    // Passt sich der Größe an: wird das Miniprogramm größer oder kleiner gezogen,
    // wächst oder schrumpft der ganze Inhalt mit (Grundgröße 320 × 210).
    fullRepresentation: Item {
        Layout.minimumWidth: 180
        Layout.minimumHeight: 118
        Layout.preferredWidth: 320
        Layout.preferredHeight: 210
        Temperatur {
        readonly property real zoomRoh: Math.max(0.3, Math.min(parent.width / 320, parent.height / 210))
        zoom: Math.abs(zoomRoh - 1) < 0.06 ? 1 : zoomRoh
        width: parent.width / zoom
        height: parent.height / zoom
        scale: zoom
        transformOrigin: Item.TopLeft
        json: root.daten
        berichtStand: root.berichtStand
        onBerichtAnfordern: {
            if (root.berichtStand === 1) return;
            root.berichtStand = 1;
            leser.connectSource("heat-report >/dev/null 2>&1 # " + Date.now());
        }
        }
    }
}
