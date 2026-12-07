// Plasma-Hülle des Proton-Menüs (Symbol neben der Uhr, klappt beim Klick auf).
// Aussehen und Inhalt stehen in ProtonMenue.qml.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-proton-menue"
    toolTipMainText: "Proton"
    toolTipSubText: "Apps öffnen, Meet-Link kopieren"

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
    }
}
