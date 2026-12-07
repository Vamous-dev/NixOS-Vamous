// Plasma-Hülle des KI-Menüs (öffnet sich als kleines Fenster über dem Dock-Symbol „KI“).
// Aussehen steht in KiMenue.qml. Die Liste kommt vom Befehl „ki-app“ (liest nur
// eine Datei). Läuft nichts im Hintergrund: die Liste wird nur beim Aufklappen gelesen.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-ki-menue-netz"
    toolTipMainText: "KI"
    toolTipSubText: "Klick zeigt alle KI-Assistenten"

    property var kis: []
    property bool geladen: false
    readonly property string listeBefehl: "ki-app"

    P5Support.DataSource {
        id: ausfuehren
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            if (quelle === root.listeBefehl) {
                try {
                    root.kis = JSON.parse(daten["stdout"]).kis || [];
                } catch (e) {
                    root.kis = [];
                }
                root.geladen = true;
            }
            disconnectSource(quelle);
        }
    }
    function laden() { ausfuehren.connectSource(listeBefehl) }
    function oeffnen(id) {
        // Nur einfache Namen durchlassen (Buchstaben, Ziffern, Minus)
        ausfuehren.connectSource("ki-app open " + id.replace(/[^A-Za-z0-9-]/g, "") + " >/dev/null 2>&1");
        root.expanded = false;
    }

    onExpandedChanged: if (expanded) laden()
    Component.onCompleted: laden()

    fullRepresentation: KiMenue {
        Layout.minimumWidth: 300
        Layout.preferredWidth: 320
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        textFarbe: Kirigami.Theme.textColor
        kis: root.kis
        geladen: root.geladen
        onOeffnen: id => root.oeffnen(id)
    }
}
