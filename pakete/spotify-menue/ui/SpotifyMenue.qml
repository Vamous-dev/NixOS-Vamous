// Spotify-Menü: was gerade läuft, Play/Pause, Zurück/Weiter, Zufall,
// Wiederholen, Lautstärke, Lieblingssongs und Playlists. Kein Spotify-Fenster:
// abgespielt wird im Hintergrund (spotify-menu → spotify_player).
// Nur QtQuick. Wird auch für die Vorschau-Bilder benutzt.
import QtQuick

Item {
    id: menue
    property color textFarbe: "#EEEEEE"
    property var stand: ({ angemeldet: true, laeuft: false })
    property var playlists: []
    property bool beschaeftigt: false
    property bool listeOffen: false
    signal aktion(string a)

    readonly property bool an: stand.laeuft === true
    readonly property bool spielt: an && stand.spielt === true
    readonly property int lautstaerke: an && stand.lautstaerke >= 0 ? stand.lautstaerke : -1
    readonly property color gruen: "#1DB954"
    function leise(a) { return Qt.rgba(textFarbe.r, textFarbe.g, textFarbe.b, a) }

    implicitWidth: 340
    implicitHeight: spalte.implicitHeight + 20

    Column {
        id: spalte
        x: 10; y: 10
        width: menue.width - 20
        spacing: 12

        // ── Einmal anmelden (nur beim ersten Mal) ──
        Column {
            width: parent.width; spacing: 8
            visible: menue.stand.angemeldet === false
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                width: parent.width; wrapMode: Text.WordWrap
                color: menue.textFarbe; font.pixelSize: 13
                text: "<b>Einmal anmelden</b>, dann spielt Spotify hier ohne Fenster. Es geht ein Fenster auf, im Browser zweimal auf <b>Zustimmen</b> klicken (braucht Spotify Premium)."
            }
            Breit { text: "Bei Spotify anmelden"; onClicked: menue.aktion("login") }
        }

        // ── Läuft gerade ──
        Row {
            width: parent.width; spacing: 12
            visible: menue.stand.angemeldet !== false
            Rectangle {
                id: bildRahmen
                width: 64; height: 64; radius: 8; clip: true
                color: menue.leise(0.12)
                Image {
                    id: bild
                    anchors.fill: parent
                    source: menue.an && menue.stand.cover ? menue.stand.cover : ""
                    visible: status === Image.Ready
                    fillMode: Image.PreserveAspectCrop; asynchronous: true
                    sourceSize.width: 128; sourceSize.height: 128
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    anchors.centerIn: parent; visible: !bild.visible
                    color: menue.gruen; font.pixelSize: 28; text: "♪"
                }
            }
            Column {
                width: parent.width - bildRahmen.width - 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    width: parent.width; elide: Text.ElideRight
                    color: menue.textFarbe; font.pixelSize: 14; font.bold: true
                    text: !menue.an ? "Spotify ruht" : (menue.stand.titel || "Nichts ausgewählt")
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    width: parent.width; elide: Text.ElideRight
                    color: menue.leise(0.7); font.pixelSize: 12
                    text: !menue.an ? "▶ drücken: spielt ohne Fenster"
                        : (menue.stand.kuenstler || "")
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    width: parent.width; elide: Text.ElideRight
                    visible: menue.an && menue.stand.geraet && menue.stand.hier === false
                    color: menue.gruen; font.pixelSize: 11
                    text: "läuft auf: " + menue.stand.geraet + " (▶ holt es hierher)"
                }
            }
        }

        // ── Zufall · Zurück · Play/Pause · Weiter · Wiederholen ──
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            visible: menue.stand.angemeldet !== false
            Rund {
                zeichen: "⤮"; groesse: 34; aktivAn: menue.an
                gruenSchrift: menue.stand.zufall === true
                tipp: "Zufall"
                onClicked: menue.aktion("shuffle")
            }
            Rund { zeichen: "⏮"; groesse: 40; aktivAn: menue.an; onClicked: menue.aktion("previous") }
            Rund {
                zeichen: menue.spielt ? "⏸" : "▶"; groesse: 50; betont: true; aktivAn: true
                onClicked: menue.aktion("play-pause")
            }
            Rund { zeichen: "⏭"; groesse: 40; aktivAn: menue.an; onClicked: menue.aktion("next") }
            Rund {
                zeichen: menue.stand.wiederholen === "track" ? "↻1" : "↻"; groesse: 34; aktivAn: menue.an
                gruenSchrift: menue.stand.wiederholen === "track" || menue.stand.wiederholen === "context"
                tipp: "Wiederholen"
                onClicked: menue.aktion("repeat")
            }
        }

        // ── Lautstärke ──
        Row {
            width: parent.width; spacing: 8
            visible: menue.stand.angemeldet !== false
            opacity: menue.an ? 1 : 0.35
            Rund { zeichen: "−"; groesse: 28; aktivAn: menue.an; onClicked: menue.aktion("volume-down") }
            Rectangle {
                id: leiste
                width: parent.width - 2 * 28 - 3 * 8 - zahl.width
                height: 6; radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: menue.leise(0.2)
                Rectangle {
                    width: parent.width * Math.max(0, menue.lautstaerke) / 100
                    height: parent.height; radius: 3; color: menue.gruen
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -8
                    enabled: menue.an; cursorShape: Qt.PointingHandCursor
                    onClicked: m => menue.aktion("volume " + Math.round(Math.max(0, Math.min(1, (m.x - 8) / leiste.width)) * 100))
                }
            }
            Rund { zeichen: "+"; groesse: 28; aktivAn: menue.an; onClicked: menue.aktion("volume-up") }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                id: zahl
                width: 34; anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                color: menue.leise(0.7); font.pixelSize: 11
                text: menue.lautstaerke >= 0 ? menue.lautstaerke + " %" : ""
            }
        }

        // ── Lieblingssongs · Playlists ──
        Row {
            width: parent.width; spacing: 8
            visible: menue.stand.angemeldet !== false
            Breit {
                width: (parent.width - 8) / 2
                text: "♥  Lieblingssongs"
                onClicked: menue.aktion("liked")
            }
            Breit {
                width: (parent.width - 8) / 2; betont: false
                text: menue.listeOffen ? "Playlists ▴" : "Playlists ▾"
                onClicked: {
                    menue.listeOffen = !menue.listeOffen
                    if (menue.listeOffen) menue.aktion("playlists")
                }
            }
        }
        Rectangle {
            width: parent.width
            height: Math.min(200, Math.max(30, liste.contentHeight + 8))
            visible: menue.listeOffen && menue.stand.angemeldet !== false
            radius: 8; color: menue.leise(0.06)
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                anchors.centerIn: parent
                visible: menue.playlists.length === 0
                color: menue.leise(0.6); font.pixelSize: 12
                text: "lädt …"
            }
            ListView {
                id: liste
                anchors.fill: parent; anchors.margins: 4
                clip: true
                model: menue.playlists
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width; height: 28; radius: 6
                    color: plMaus.containsMouse ? menue.leise(0.12) : "transparent"
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.verticalCenter: parent.verticalCenter
                        x: 8; width: parent.width - 16; elide: Text.ElideRight
                        color: menue.textFarbe; font.pixelSize: 12
                        text: modelData.name
                    }
                    MouseArea {
                        id: plMaus
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { menue.aktion("playlist " + modelData.id); menue.listeOffen = false }
                    }
                }
            }
        }

        // ── Fußzeile ──
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                color: menue.leise(0.5); font.pixelSize: 10
                text: "Große Spotify-App öffnen"
                font.underline: appMaus.containsMouse
                MouseArea { id: appMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menue.aktion("app") }
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                visible: menue.an
                color: menue.leise(0.5); font.pixelSize: 10
                text: "Hintergrund beenden"
                font.underline: stopMaus.containsMouse
                MouseArea { id: stopMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menue.aktion("stop") }
            }
        }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: menue.leise(0.4); font.pixelSize: 9
            text: "Inoffiziell, kein Produkt von Spotify AB"
        }
    }

    component Rund: Rectangle {
        id: r
        property string zeichen: ""
        property string tipp: ""
        property int groesse: 40
        property bool betont: false
        property bool aktivAn: true
        property bool gruenSchrift: false
        signal clicked()
        width: groesse; height: groesse; radius: groesse / 2
        opacity: aktivAn ? (menue.beschaeftigt && betont ? 0.7 : 1) : 0.35
        color: betont ? (rMaus.containsMouse ? Qt.lighter(menue.gruen, 1.12) : menue.gruen)
                      : menue.leise(rMaus.containsMouse ? 0.2 : 0.1)
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            anchors.centerIn: parent
            color: r.betont ? "black" : (r.gruenSchrift ? menue.gruen : menue.textFarbe)
            font.pixelSize: r.groesse * 0.42; text: r.zeichen
        }
        Rectangle {
            visible: r.gruenSchrift
            width: 4; height: 4; radius: 2; color: menue.gruen
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 3
        }
        MouseArea {
            id: rMaus
            anchors.fill: parent
            enabled: r.aktivAn
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: r.clicked()
        }
    }

    component Breit: Rectangle {
        id: b
        property string text: ""
        property bool betont: true
        signal clicked()
        width: parent ? parent.width : 100; height: 34; radius: 17
        color: betont ? (bMaus.containsMouse ? Qt.lighter(menue.gruen, 1.12) : menue.gruen)
                      : menue.leise(bMaus.containsMouse ? 0.2 : 0.1)
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            anchors.centerIn: parent
            color: b.betont ? "black" : menue.textFarbe
            font.pixelSize: 13; font.bold: true; text: b.text
        }
        MouseArea { id: bMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }
}
