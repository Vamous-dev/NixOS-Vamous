// Plasma-Hülle des Proton-Menüs (Symbol neben der Uhr, klappt beim Klick auf).
// Aussehen und Inhalt stehen in ProtonMenue.qml.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-proton-menue"
    toolTipMainText: "Proton"
    toolTipSubText: "Apps öffnen, Meet-Link kopieren"

    // Startet die App schlank über „proton-app“ (eigenes Proton-Fenster bzw. Lumo-App).
    // Fehlt der Befehl, öffnet sich die Seite wie früher im Browser.
    P5Support.DataSource {
        id: starter
        engine: "executable"
        connectedSources: []
        property var urls: ({})
        onNewData: (quelle, daten) => {
            if (daten["exit code"] === 127 && urls[quelle]) Qt.openUrlExternally(urls[quelle]);
            disconnectSource(quelle);
        }
    }
    function starten(app, url) {
        var befehl = "command -v proton-app >/dev/null || exit 127; (proton-app " + app.replace(/[^a-z]/g, "") + " >/dev/null 2>&1 &)";
        starter.urls[befehl] = url;
        starter.connectSource(befehl);
    }

    fullRepresentation: ProtonMenue {
        Layout.minimumWidth: 300
        Layout.minimumHeight: implicitHeight
        Layout.preferredWidth: 320
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        textFarbe: Kirigami.Theme.textColor
        meetLink: Plasmoid.configuration.meetLink
        onMeetLinkAendern: l => Plasmoid.configuration.meetLink = l
        onFertig: root.expanded = false
        onStarten: (app, url) => root.starten(app, url)
    }
}
