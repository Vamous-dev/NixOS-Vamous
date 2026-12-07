// Android-Menü: alle installierten Android-Apps als Kacheln (Symbol + Name).
// Ein Klick startet die App. Unten ein kleiner Knopf zum Play Store. Nur QtQuick.
import QtQuick

Item {
    id: menue
    property color textFarbe: "#EEEEEE"
    property var apps: []
    property bool eingerichtet: true
    property bool geladen: false
    signal oeffnen(string paket)
    signal store()
    signal einrichten()

    readonly property color gruen: "#3DDC84"
    readonly property int spalten: 4

    implicitWidth: 320
    implicitHeight: spalte.implicitHeight + 20

    Column {
        id: spalte
        x: 10; y: 10
        width: menue.width - 20
        spacing: 8

        // ── Android noch nicht eingerichtet ──
        Column {
            width: parent.width; spacing: 8
            visible: !menue.eingerichtet
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                width: parent.width; wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                color: menue.textFarbe; font.pixelSize: 12
                text: "Android ist noch nicht eingerichtet (einmalig, ca. 15 Minuten)."
            }
            Knopf { anchors.horizontalCenter: parent.horizontalCenter; text: "Android einrichten"; betont: true; onClicked: menue.einrichten() }
        }

        // ── Noch keine Apps (nur der Play Store) ──
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            width: parent.width; wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            visible: menue.eingerichtet && menue.geladen && menue.apps.length <= 1
            color: menue.textFarbe; opacity: 0.7; font.pixelSize: 12
            text: "Noch keine Android-Apps. Auf Play Store klicken und installieren, sie erscheinen dann hier."
        }

        // ── Apps ──
        Grid {
            width: parent.width
            columns: menue.spalten
            visible: menue.eingerichtet
            Repeater {
                model: menue.apps
                Item {
                    width: Math.floor(spalte.width / menue.spalten); height: 74
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 2; radius: 8
                        color: Qt.rgba(menue.textFarbe.r, menue.textFarbe.g, menue.textFarbe.b, kachelMaus.containsMouse ? 0.12 : 0)
                    }
                    Item {
                        id: bild
                        width: 40; height: 40
                        anchors.horizontalCenter: parent.horizontalCenter; y: 7
                        Image {
                            id: logo
                            anchors.fill: parent
                            source: modelData.symbol ? "file://" + modelData.symbol : ""
                            sourceSize.width: 80; sourceSize.height: 80
                            fillMode: Image.PreserveAspectFit
                            smooth: true; mipmap: true
                            cache: false
                        }
                        // Ersatz, solange Android noch kein Logo geliefert hat
                        Rectangle {
                            anchors.fill: parent; radius: 10
                            visible: logo.status !== Image.Ready
                            color: menue.gruen
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                anchors.centerIn: parent
                                color: "#0B3D22"; font.bold: true; font.pixelSize: modelData.store ? 22 : 18
                                text: modelData.store ? "▶" : modelData.name.charAt(0).toUpperCase()
                            }
                        }
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.top: bild.bottom; anchors.topMargin: 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 6
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        color: menue.textFarbe; font.pixelSize: 11
                        text: modelData.name
                    }
                    MouseArea {
                        id: kachelMaus
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.store ? menue.store() : menue.oeffnen(modelData.paket)
                    }
                }
            }
        }

    }

    component Knopf: Rectangle {
        id: k
        property string text: ""
        property bool betont: false
        signal clicked()
        width: kText.implicitWidth + 20; height: 28; radius: 6
        color: betont ? menue.gruen : Qt.rgba(menue.textFarbe.r, menue.textFarbe.g, menue.textFarbe.b, kMaus.containsMouse ? 0.2 : 0.1)
        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: kText; anchors.centerIn: parent; color: k.betont ? "#0B3D22" : menue.textFarbe; font.pixelSize: 12; font.bold: k.betont; text: k.text }
        MouseArea { id: kMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.clicked() }
    }
}
