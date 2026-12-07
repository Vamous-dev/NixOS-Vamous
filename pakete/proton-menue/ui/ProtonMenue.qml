// Proton-Menü: Kacheln für die Proton-Apps und ein Knopf, der deinen festen
// Meet-Link in die Zwischenablage legt. Nur QtQuick, läuft nichts im Hintergrund.
import QtQuick

Item {
    id: menue
    property color textFarbe: "#EEEEEE"
    property string meetLink: ""
    property bool einrichten: false
    property bool kopiert: false
    signal meetLinkAendern(string link)
    signal fertig()
    signal starten(string app, string url) // öffnet die App schlank (proton-app), siehe main.qml

    readonly property color lila: "#6D4AFF"
    readonly property var apps: [
        { id: "mail", name: "Mail",     zeichen: "✉",  farbe: "#6D4AFF", url: "https://mail.proton.me/" },
        { id: "calendar", name: "Kalender", zeichen: "31", farbe: "#5B7CFA", url: "https://calendar.proton.me/" },
        { id: "drive", name: "Drive",    zeichen: "▰",  farbe: "#C44DDB", url: "https://drive.proton.me/" },
        { id: "docs", name: "Docs",     zeichen: "≡",  farbe: "#3D8BF2", url: "https://docs.proton.me/" },
        { id: "sheets", name: "Sheets",   zeichen: "▦",  farbe: "#1EA672", url: "https://docs.proton.me/" },
        { id: "meet", name: "Meet",     zeichen: "▶",  farbe: "#7C6CF2", url: "https://meet.proton.me/" },
        { id: "lumo", name: "Lumo",     zeichen: "✦",  farbe: "#8A5CF6", url: "https://lumo.proton.me/" },
        { id: "wallet", name: "Wallet",   zeichen: "₿",  farbe: "#E0703C", url: "https://wallet.proton.me/" }
    ]

    implicitWidth: 320
    implicitHeight: spalte.implicitHeight + 20

    function oeffnen(app, url) { starten(app, url); fertig() }
    function kopieren(text) {
        ablage.text = text; ablage.selectAll(); ablage.copy(); ablage.text = ""
        kopiert = true; ausblenden.restart()
    }
    function gueltig(l) { return /^https:\/\/\S+$/.test(l) }

    TextEdit { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: ablage; visible: false }
    Timer { id: ausblenden; interval: 1600; onTriggered: menue.kopiert = false }

    Column {
        id: spalte
        x: 10; y: 10
        width: menue.width - 20
        spacing: 10

        // ── Meet-Link ──
        Rectangle {
            width: parent.width; height: 40; radius: 8
            visible: !menue.einrichten
            color: meetMaus.containsMouse ? Qt.lighter(menue.lila, 1.15) : menue.lila
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                anchors.centerIn: parent
                color: "white"; font.pixelSize: 14; font.bold: true
                text: menue.kopiert ? "Kopiert ✓"
                    : menue.meetLink !== "" ? "Meet-Link kopieren" : "Meet-Link einrichten"
            }
            MouseArea {
                id: meetMaus
                anchors.fill: parent; anchors.rightMargin: 40
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: menue.meetLink !== "" ? menue.kopieren(menue.meetLink) : menue.einrichten = true
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                anchors.right: parent.right; anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: menue.meetLink !== ""
                color: "white"; opacity: radMaus.containsMouse ? 1 : 0.7
                font.pixelSize: 16; text: "✎"
                MouseArea {
                    id: radMaus
                    anchors.fill: parent; anchors.margins: -8
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { feld.text = menue.meetLink; menue.einrichten = true }
                }
            }
        }

        // ── Meet-Link einmal eintragen ──
        Column {
            width: parent.width; spacing: 6
            visible: menue.einrichten
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                width: parent.width; wrapMode: Text.WordWrap
                color: menue.textFarbe; font.pixelSize: 12
                text: "In Proton Meet unter <b>Meine Räume</b> beim <b>Persönlichen Meetingraum</b> auf <b>Kopieren</b> klicken und den Link hier einfügen. Er bleibt nur auf diesem PC."
            }
            Rectangle {
                width: parent.width; height: 32; radius: 6
                color: "transparent"; border.width: 1
                border.color: feld.activeFocus ? menue.lila : Qt.rgba(menue.textFarbe.r, menue.textFarbe.g, menue.textFarbe.b, 0.3)
                TextInput {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    id: feld
                    anchors.fill: parent; anchors.margins: 8
                    clip: true; selectByMouse: true
                    color: menue.textFarbe; font.pixelSize: 12
                    verticalAlignment: TextInput.AlignVCenter
                    onAccepted: speichern.clicked()
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        visible: feld.text === ""; opacity: 0.5
                        color: menue.textFarbe; font.pixelSize: 12
                        text: "https://meet.proton.me/…"
                    }
                }
            }
            Row {
                spacing: 6
                Knopf { text: "Meet öffnen"; onClicked: menue.oeffnen("meet", "https://meet.proton.me/") }
                Knopf {
                    id: speichern
                    text: "Speichern"; betont: true
                    aktiv: menue.gueltig(feld.text.trim()) || feld.text.trim() === ""
                    onClicked: { if (!aktiv) return; menue.meetLinkAendern(feld.text.trim()); menue.einrichten = false }
                }
                Knopf { text: "Abbrechen"; onClicked: menue.einrichten = false }
            }
        }

        // ── Apps ──
        Grid {
            width: parent.width
            columns: 4
            Repeater {
                model: menue.apps
                Item {
                    width: Math.floor(spalte.width / 4); height: 70
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 2; radius: 8
                        color: Qt.rgba(menue.textFarbe.r, menue.textFarbe.g, menue.textFarbe.b, kachelMaus.containsMouse ? 0.12 : 0)
                    }
                    Rectangle {
                        id: bild
                        width: 34; height: 34; radius: 9
                        anchors.horizontalCenter: parent.horizontalCenter; y: 8
                        color: modelData.farbe
                        Text {
                            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                            anchors.centerIn: parent
                            color: "white"; font.bold: true
                            font.pixelSize: modelData.zeichen.length > 1 ? 14 : 18
                            text: modelData.zeichen
                        }
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.top: bild.bottom; anchors.topMargin: 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: menue.textFarbe; font.pixelSize: 11
                        text: modelData.name
                    }
                    MouseArea {
                        id: kachelMaus
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: menue.oeffnen(modelData.id, modelData.url)
                    }
                }
            }
        }

        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: menue.textFarbe; opacity: 0.5; font.pixelSize: 10
            text: "Inoffiziell, kein Produkt von Proton AG"
        }
    }

    component Knopf: Rectangle {
        id: k
        property string text: ""
        property bool betont: false
        property bool aktiv: true
        signal clicked()
        width: kText.implicitWidth + 20; height: 28; radius: 6
        opacity: aktiv ? 1 : 0.4
        color: betont ? menue.lila : Qt.rgba(menue.textFarbe.r, menue.textFarbe.g, menue.textFarbe.b, kMaus.containsMouse ? 0.2 : 0.1)
        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: kText; anchors.centerIn: parent; color: k.betont ? "white" : menue.textFarbe; font.pixelSize: 12; text: k.text }
        MouseArea { id: kMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.clicked() }
    }
}
