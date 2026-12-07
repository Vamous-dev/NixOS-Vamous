// PC Performance: Symbol rechts in der Leiste, Klick klappt es auf wie das WLAN-Menü.
// Aussehen in Performance.qml.
// Misst NICHT selbst: liest alle 5 Sekunden $XDG_RUNTIME_DIR/pc-temperatur.json (schreibt der
// PC-Wächter) und berührt dabei pc-performance-offen. Nur solange diese Datei frisch ist, rechnet
// der Wächter die Programm-Tabelle; ist das Menü zu, läuft dafür nichts.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    // In der Leiste: Symbol, Klick klappt auf. Als eigenes Fenster/auf dem Schreibtisch: alles zeigen.
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : compactRepresentation
    Plasmoid.icon: "nixos-pc-performance-tacho"
    toolTipMainText: "PC Performance"
    toolTipSubText: "CPU, RAM, Grafik, Temperatur"

    property string daten: ""
    readonly property string leseBefehl: "R=\"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}\"; touch \"$R/pc-performance-offen\"; cat \"$R/pc-temperatur.json\" 2>/dev/null; true"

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
        interval: 5000; repeat: true; triggeredOnStart: true
        // nur messen lassen, solange das Menü offen ist
        running: root.expanded || Plasmoid.formFactor === PlasmaCore.Types.Planar
        onTriggered: leser.connectSource(root.leseBefehl)
    }

    // Wächst mit, wenn das Fenster größer gezogen wird (Grundgröße 780 × 640)
    fullRepresentation: Item {
        Layout.minimumWidth: 520
        Layout.minimumHeight: 430
        Layout.preferredWidth: 780
        Layout.preferredHeight: 640
        Performance {
            readonly property real zoomRoh: Math.max(0.5, Math.min(parent.width / 780, parent.height / 640))
            zoom: Math.abs(zoomRoh - 1) < 0.04 ? 1 : zoomRoh
            width: parent.width / zoom
            height: parent.height / zoom
            scale: zoom
            transformOrigin: Item.TopLeft
            json: root.daten
            onSystemmonitor: leser.connectSource("plasma-systemmonitor >/dev/null 2>&1 & # " + Date.now())
        }
    }
}
