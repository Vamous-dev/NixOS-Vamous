// Plasma-Hülle des Wetter-Widgets. Aussehen und Abfrage stehen in Wetter.qml.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    // Passt sich der Größe an: wird das Miniprogramm größer oder kleiner gezogen,
    // wächst oder schrumpft der ganze Inhalt mit (Grundgröße 320 × 330).
    fullRepresentation: Item {
        Layout.minimumWidth: 180
        Layout.minimumHeight: 186
        Layout.preferredWidth: 320
        Layout.preferredHeight: 330
        Wetter {
        readonly property real zoomRoh: Math.max(0.3, Math.min(parent.width / 320, parent.height / 330))
        zoom: Math.abs(zoomRoh - 1) < 0.06 ? 1 : zoomRoh
        width: parent.width / zoom
        height: parent.height / zoom
        scale: zoom
        transformOrigin: Item.TopLeft
        lage: Plasmoid.configuration.lage
        gespeicherteDaten: Plasmoid.configuration.letzteDaten
        ansicht: Plasmoid.configuration.ansicht
        onAnsichtAendern: a => Plasmoid.configuration.ansicht = a
        onLageAendern: l => Plasmoid.configuration.lage = l
        onDatenSpeichern: d => Plasmoid.configuration.letzteDaten = d
        }
    }
}
