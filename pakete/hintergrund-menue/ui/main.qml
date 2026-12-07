// Hintergrund-Menü (Symbol neben der Uhr). Ein Klick klappt auf:
//   BTC-Chart            – Live-Chart auf allen Bildschirmen (Standard), bleibt so
//   Bilder alle 30 Min   – Bilder statt Chart, alle 30 Minuten ein anderes
//   Nur dynamisch / Gemischt / Nur statisch – welche Bilder im Wechsel sind
//   Nächstes Bild / Zufallsbild – sofort ein anderes Bild (danach weiter alle 30 Min)
// Die Arbeit macht der Befehl wallpaper-mode. Läuft nichts im Hintergrund.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-hintergrund-menue"
    toolTipMainText: "Hintergrund"
    toolTipSubText: modus === "chart" ? "Jetzt: BTC-Chart"
        : "Jetzt: Bilder (" + auswahlText[auswahl] + "), Wechsel alle 30 Min"

    property string modus: "chart"
    property string auswahl: "dynamisch"
    readonly property var auswahlText: ({ dynamisch: "nur dynamisch", gemischt: "gemischt", statisch: "nur statisch" })

    P5Support.DataSource {
        id: befehl
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            if (quelle.indexOf("wallpaper-mode status") >= 0) {
                const teile = String(daten["stdout"] || "").trim().split(" ");
                if (teile[0]) root.modus = teile[0];
                if (teile[1]) root.auswahl = teile[1];
            }
            befehl.disconnectSource(quelle);
        }
    }
    function ausfuehren(was) {
        befehl.connectSource("wallpaper-mode " + was);
        // vom Dock geöffnetes Menü-Fenster nach dem Klick schließen
        befehl.connectSource("wallpaper-mode menu-close");
        if (was === "chart") root.modus = "chart";
        else root.modus = "wechsel";
        if (was === "dynamisch" || was === "gemischt" || was === "statisch") root.auswahl = was;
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

        Kirigami.Separator { Layout.fillWidth: true }
        QQC2.Label {
            Layout.fillWidth: true
            opacity: 0.7
            text: "Welche Bilder?"
        }
        QQC2.RadioButton {
            text: "Nur dynamische (folgen der Sonne)"
            checked: root.auswahl === "dynamisch"
            onClicked: root.ausfuehren("dynamisch")
        }
        QQC2.RadioButton {
            text: "Gemischt"
            checked: root.auswahl === "gemischt"
            onClicked: root.ausfuehren("gemischt")
        }
        QQC2.RadioButton {
            text: "Nur statische"
            checked: root.auswahl === "statisch"
            onClicked: root.ausfuehren("statisch")
        }

        Kirigami.Separator { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true
            QQC2.Button {
                Layout.fillWidth: true
                icon.name: "media-skip-forward"
                text: "Nächstes Bild"
                onClicked: root.ausfuehren("next")
            }
            QQC2.Button {
                Layout.fillWidth: true
                icon.name: "roll"
                text: "Zufallsbild"
                onClicked: root.ausfuehren("random")
            }
        }
    }
}
