// KI-Menü: alle KI-Assistenten als Kacheln (eigenes Symbol + Name).
// Unter dem Namen steht klein, ob es die echte App ist oder das KI-Fenster.
// Ein Klick öffnet die KI. Nur QtQuick.
import QtQuick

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
                    Rectangle {
                        id: bild
                        width: 40; height: 40; radius: 10
                        anchors.horizontalCenter: parent.horizontalCenter; y: 7
                        color: modelData.farbe
                        Text {
                            anchors.centerIn: parent
                            color: "white"; font.bold: true
                            font.pixelSize: modelData.zeichen.length > 1 ? 15 : 20
                            text: modelData.zeichen
                        }
                    }
                    Text {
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
                        anchors.top: name.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: menue.textFarbe; opacity: 0.5; font.pixelSize: 9
                        text: modelData.art === "app" ? "App" : "Fenster"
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
