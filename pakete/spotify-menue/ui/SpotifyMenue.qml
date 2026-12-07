// Spotify-Menü: was gerade läuft (Cover, Titel, Künstler), Zurück / Pause /
// Weiter und ein Knopf, der die offizielle Spotify-App öffnet.
// Nur QtQuick, läuft nichts im Hintergrund.
import QtQuick

Item {
    id: menue
    property color textFarbe: "#EEEEEE"
    property bool laeuft: false
    property bool spielt: false
    property string titel: ""
    property string kuenstler: ""
    property string cover: ""
    signal zurueck()
    signal pause()
    signal weiter()
    signal oeffnen()

    readonly property color gruen: "#1DB954"
    readonly property color leise: Qt.rgba(textFarbe.r, textFarbe.g, textFarbe.b, 0.12)

    implicitWidth: 320
    implicitHeight: spalte.implicitHeight + 20

    Column {
        id: spalte
        x: 10; y: 10
        width: menue.width - 20
        spacing: 12

        // ── Läuft gerade ──
        Row {
            width: parent.width; spacing: 12
            Rectangle {
                id: bildRahmen
                width: 64; height: 64; radius: 8; clip: true
                color: menue.leise
                Image {
                    anchors.fill: parent
                    source: menue.cover; visible: status === Image.Ready
                    fillMode: Image.PreserveAspectCrop; asynchronous: true
                    sourceSize.width: 128; sourceSize.height: 128
                }
                Text {
                    anchors.centerIn: parent; visible: menue.cover === ""
                    color: menue.gruen; font.pixelSize: 28; text: "♪"
                }
            }
            Column {
                width: parent.width - bildRahmen.width - 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    width: parent.width; elide: Text.ElideRight
                    color: menue.textFarbe; font.pixelSize: 14; font.bold: true
                    text: !menue.laeuft ? "Spotify ist zu" : (menue.titel || "Nichts ausgewählt")
                }
                Text {
                    width: parent.width; elide: Text.ElideRight; opacity: 0.7
                    color: menue.textFarbe; font.pixelSize: 12
                    text: !menue.laeuft ? "Unten auf „Spotify öffnen“ klicken" : menue.kuenstler
                }
            }
        }

        // ── Zurück / Pause / Weiter ──
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18
            opacity: menue.laeuft ? 1 : 0.35
            Rund { zeichen: "⏮"; groesse: 40; onClicked: menue.zurueck() }
            Rund { zeichen: menue.spielt ? "⏸" : "▶"; groesse: 48; betont: true; onClicked: menue.pause() }
            Rund { zeichen: "⏭"; groesse: 40; onClicked: menue.weiter() }
        }

        // ── Spotify öffnen ──
        Rectangle {
            width: parent.width; height: 36; radius: 18
            color: oeffnenMaus.containsMouse ? Qt.lighter(menue.gruen, 1.12) : menue.gruen
            Text {
                anchors.centerIn: parent
                color: "black"; font.pixelSize: 13; font.bold: true
                text: menue.laeuft ? "Spotify-Fenster zeigen" : "Spotify öffnen"
            }
            MouseArea {
                id: oeffnenMaus
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: menue.oeffnen()
            }
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: menue.textFarbe; opacity: 0.5; font.pixelSize: 10
            text: "Inoffiziell, kein Produkt von Spotify AB"
        }
    }

    component Rund: Rectangle {
        id: r
        property string zeichen: ""
        property int groesse: 40
        property bool betont: false
        signal clicked()
        width: groesse; height: groesse; radius: groesse / 2
        color: betont ? (rMaus.containsMouse ? Qt.lighter(menue.gruen, 1.12) : menue.gruen)
                      : Qt.rgba(menue.textFarbe.r, menue.textFarbe.g, menue.textFarbe.b, rMaus.containsMouse ? 0.2 : 0.1)
        Text {
            anchors.centerIn: parent
            color: r.betont ? "black" : menue.textFarbe
            font.pixelSize: r.groesse * 0.4; text: r.zeichen
        }
        MouseArea {
            id: rMaus
            anchors.fill: parent
            enabled: menue.laeuft
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: r.clicked()
        }
    }
}
