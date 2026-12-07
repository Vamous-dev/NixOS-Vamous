// KI-Menü: alle KI-Assistenten als Kacheln (echtes Logo + Name).
// Logo = Symbol der echten App bzw. Logo der Seite (ki-app holt es einmal).
// Solange es fehlt: farbiges Feld mit Zeichen. Unter dem Namen steht klein
// „App“, „Fenster“ oder ein Hinweis wie „ohne Konto“. Ein Klick öffnet die KI.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: menue
    property color textFarbe: "#EEEEEE"
    property var kis: []
    property bool geladen: false
    signal oeffnen(string id)

    readonly property int spalten: 4

    implicitWidth: 320
    implicitHeight: spalte.implicitHeight + 20

    Column {
        id: spalte
        x: 10; y: 10
        width: menue.width - 20
        spacing: 8

        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            width: parent.width; wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            visible: menue.geladen && menue.kis.length === 0
            color: menue.textFarbe; opacity: 0.7; font.pixelSize: 12
            text: "Keine KI in der Liste. In einstellungen.nix bei kiListe eintragen."
        }

        Grid {
            width: parent.width
            columns: menue.spalten
            Repeater {
                model: menue.kis
                Item {
                    width: Math.floor(spalte.width / menue.spalten); height: 82
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 2; radius: 8
                        color: Qt.rgba(menue.textFarbe.r, menue.textFarbe.g, menue.textFarbe.b, kachelMaus.containsMouse ? 0.12 : 0)
                    }
                    Item {
                        id: bild
                        width: 40; height: 40
                        anchors.horizontalCenter: parent.horizontalCenter; y: 7
                        Kirigami.Icon {
                            id: logo
                            anchors.fill: parent
                            visible: modelData.symbol !== "" && valid
                            source: modelData.symbol === "" ? "" : modelData.symbol.charAt(0) === "/" ? "file://" + modelData.symbol : modelData.symbol
                        }
                        // Ersatz, solange es noch kein echtes Logo gibt
                        Rectangle {
                            anchors.fill: parent; radius: 10
                            visible: !logo.visible
                            color: modelData.farbe
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                anchors.centerIn: parent
                                color: "white"; font.bold: true
                                font.pixelSize: modelData.zeichen.length > 1 ? 15 : 20
                                text: modelData.zeichen
                            }
                        }
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        id: name
                        anchors.top: bild.bottom; anchors.topMargin: 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 6
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        color: menue.textFarbe; font.pixelSize: 11
                        text: modelData.name
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.top: name.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: menue.textFarbe; opacity: 0.5; font.pixelSize: 9
                        text: modelData.hinweis ? modelData.hinweis : modelData.art === "app" ? "App" : "Fenster"
                    }
                    MouseArea {
                        id: kachelMaus
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: menue.oeffnen(modelData.id)
                    }
                }
            }
        }
    }
}
