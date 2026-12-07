// Plasma-Hülle des CME-Liquidity-Widgets (auf dem Schreibtisch, wie Wetter und
// Befehls-Notiz). Inhalt und Webseite stehen in CmeAnsicht.qml.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: CmeAnsicht {
        Layout.minimumWidth: 420
        Layout.minimumHeight: 320
        Layout.preferredWidth: 820
        Layout.preferredHeight: 640
        zoom: Plasmoid.configuration.zoom
        onZoomGeaendert: z => Plasmoid.configuration.zoom = z
    }
}
