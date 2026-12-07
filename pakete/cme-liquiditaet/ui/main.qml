// CME Liquidity Tool: Symbol neben der Uhr. Ein Klick öffnet das kleine
// eigene Fenster (Befehl cme-liquidity), ein zweiter Klick klappt es wieder weg.
// Das Fenster selbst ist werkzeuge/cme-liquiditaet.py (eigenes Profil, kein Brave).
// Im Hintergrund läuft nichts, bis du klickst.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-cme-liquiditaet"
    toolTipMainText: "CME Liquidity Tool"
    toolTipSubText: "Klick: öffnen oder wegklappen"
    preferredRepresentation: compactRepresentation

    P5Support.DataSource {
        id: starter
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => starter.disconnectSource(quelle)
    }
    function oeffnen() {
        starter.connectSource("sh -c 'cme-liquidity >/dev/null 2>&1 &'");
    }

    compactRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: root.oeffnen()
        Kirigami.Icon {
            anchors.fill: parent
            source: "nixos-cme-liquiditaet"
            active: parent.containsMouse
        }
    }
    fullRepresentation: Item { }
}
