// Plasma-Hülle des Android-Menüs (Symbol neben der Uhr, klappt beim Klick auf).
// Aussehen steht in AndroidMenue.qml. Die Liste kommt vom Befehl „android-apps“
// (liest nur Dateien, Android muss dafür nicht laufen). Läuft nichts im Hintergrund:
// die Liste wird nur beim Aufklappen neu gelesen.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-android-menue"
    toolTipMainText: "Android-Apps"
    toolTipSubText: "Klick zeigt alle Android-Apps"

    property var apps: []
    property bool eingerichtet: true
    property bool geladen: false
    readonly property string listeBefehl: "android-apps"

    P5Support.DataSource {
        id: ausfuehren
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            if (quelle === root.listeBefehl) {
                try {
                    var d = JSON.parse(daten["stdout"]);
                    root.apps = d.apps || [];
                    root.eingerichtet = d.eingerichtet !== false;
                } catch (e) {
                    root.apps = [];
                }
                root.geladen = true;
            }
            disconnectSource(quelle);
        }
    }
    function laden() { ausfuehren.connectSource(listeBefehl) }
    function befehl(teil) {
        // Nur Paketnamen aus Buchstaben, Ziffern, Punkt und Unterstrich durchlassen
        ausfuehren.connectSource("android-apps " + teil.replace(/[^A-Za-z0-9._ ]/g, "") + " >/dev/null 2>&1");
        root.expanded = false;
    }

    onExpandedChanged: if (expanded) laden()
    Component.onCompleted: laden()

    fullRepresentation: AndroidMenue {
        Layout.minimumWidth: 300
        Layout.preferredWidth: 320
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        textFarbe: Kirigami.Theme.textColor
        apps: root.apps
        eingerichtet: root.eingerichtet
        geladen: root.geladen
        onOeffnen: paket => root.befehl("open " + paket)
        onStore: root.befehl("store")
        onEinrichten: root.befehl("setup")
    }
}
