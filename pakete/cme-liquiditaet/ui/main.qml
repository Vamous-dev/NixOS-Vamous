// Plasma-Hülle des CME-Liquidity-Widgets (auf dem Schreibtisch, wie Wetter und
// Befehls-Notiz). Inhalt und Webseite stehen in CmeAnsicht.qml.
// Fehlt der Arbeitsfläche das Webseiten-Modul (QtWebEngine), zeigt das Widget
// statt einer Fehlermeldung einen Knopf, der das Tool im eigenen Fenster öffnet.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    P5Support.DataSource {
        id: starter
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => starter.disconnectSource(quelle)
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 420
        Layout.minimumHeight: 320
        Layout.preferredWidth: 820
        Layout.preferredHeight: 640

        Loader {
            id: ansicht
            anchors.fill: parent
            source: "CmeAnsicht.qml"
            onLoaded: {
                item.zoom = Plasmoid.configuration.zoom;
                item.zoomGeaendert.connect(z => Plasmoid.configuration.zoom = z);
            }
        }

        // Notlösung, wenn die Webseite im Widget nicht geladen werden kann
        Rectangle {
            anchors.fill: parent
            visible: ansicht.status === Loader.Error
            color: "#E61B2230"
            radius: 14
            border.color: "#33FFFFFF"
            Column {
                anchors.centerIn: parent
                spacing: 12
                width: parent.width - 40
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#F2F4F8"
                    font.pixelSize: 15
                    text: "CME Liquidity Tool"
                    font.bold: true
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#A7B0C0"
                    text: "Die Webseite lädt hier erst nach dem nächsten Anmelden.\nBis dahin: im eigenen Fenster öffnen."
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 220; height: 36; radius: 8
                    color: knopf.containsMouse ? "#3D8BF2" : "#2B6CC4"
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: "Im Fenster öffnen"; color: "white"; font.bold: true }
                    MouseArea {
                        id: knopf
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: starter.connectSource("sh -c 'cme-liquidity >/dev/null 2>&1 &'")
                    }
                }
            }
        }
    }
}
