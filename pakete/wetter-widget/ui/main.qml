// Plasma-Hülle des Wetter-Widgets. Aussehen und Abfrage stehen in Wetter.qml.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: Wetter {
        Layout.minimumWidth: 240
        Layout.minimumHeight: 240
        Layout.preferredWidth: 320
        Layout.preferredHeight: 330
        lage: Plasmoid.configuration.lage
        gespeicherteDaten: Plasmoid.configuration.letzteDaten
        ansicht: Plasmoid.configuration.ansicht
        onAnsichtAendern: a => Plasmoid.configuration.ansicht = a
        onLageAendern: l => Plasmoid.configuration.lage = l
        onDatenSpeichern: d => Plasmoid.configuration.letzteDaten = d
    }
}
