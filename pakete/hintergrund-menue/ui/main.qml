// Hintergrund-Menü (Symbol neben der Uhr). Ein Klick klappt drei Knöpfe auf:
//   BTC-Chart          – Live-Chart auf allen Bildschirmen (Standard), bleibt so
//   Alle 30 Min wechseln – dynamische Bilder, alle 30 Minuten ein anderes
//   Nächstes Bild      – sofort ein anderes Bild (wechselt danach weiter alle 30 Min)
// Die Arbeit macht der Befehl wallpaper-mode. Läuft nichts im Hintergrund.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.icon: "preferences-desktop-wallpaper"
    toolTipMainText: "Hintergrund"
    toolTipSubText: modus === "chart" ? "Jetzt: BTC-Chart" : "Jetzt: Bilder, Wechsel alle 30 Min"

    property string modus: "chart"

    P5Support.DataSource {
        id: befehl
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            if (quelle.indexOf("wallpaper-mode status") >= 0) {
                var m = String(daten["stdout"] || "").trim();
                if (m !== "") root.modus = m;
            }
            befehl.disconnectSource(quelle);
        }
    }
    function ausfuehren(was) {
        befehl.connectSource("wallpaper-mode " + was);
        if (was === "chart") root.modus = "chart";
        else root.modus = "wechsel";
        root.expanded = false;
    }
    onExpandedChanged: if (expanded) befehl.connectSource("wallpaper-mode status")
    Component.onCompleted: befehl.connectSource("wallpaper-mode status")

    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.preferredWidth: Kirigami.Units.gridUnit * 16
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Heading {
            Layout.fillWidth: true
            level: 4
            text: "Hintergrund"
        }
        QQC2.Button {
            Layout.fillWidth: true
            icon.name: "office-chart-line"
            text: "BTC-Chart (live, klickbar)"
            checkable: true
            checked: root.modus === "chart"
            onClicked: root.ausfuehren("chart")
        }
        QQC2.Button {
            Layout.fillWidth: true
            icon.name: "media-playlist-shuffle"
            text: "Bilder: alle 30 Min wechseln"
            checkable: true
            checked: root.modus === "wechsel"
            onClicked: root.ausfuehren("rotate")
        }
        QQC2.Button {
            Layout.fillWidth: true
            icon.name: "media-skip-forward"
            text: "Nächstes Bild"
            onClicked: root.ausfuehren("next")
        }
    }
}
