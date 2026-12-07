// Aufnahme-Menü: Aussehen (nur QtQuick). Die Aufnahme selbst macht screen-record.
import QtQuick

Item {
    id: menue
    property color textFarbe: "#EEEEEE"
    property bool laeuft: false
    property int sekunden: 0
    property string letzte: ""
    property bool bereich: false
    property bool pcTon: true
    property bool mikro: false
    property bool fuenfMinuten: false
    signal starten()
    signal stoppen()
    signal befehl(string was)          // open-last, open-folder, loom
    signal option(string name, bool wert)

    readonly property color rot: "#E5484D"
    implicitWidth: 300
    implicitHeight: spalte.implicitHeight + 20

    function zeit(s) { var m = Math.floor(s / 60); return (m < 10 ? "0" : "") + m + ":" + (s % 60 < 10 ? "0" : "") + (s % 60); }
    function blass(a) { return Qt.rgba(textFarbe.r, textFarbe.g, textFarbe.b, a); }

    Column {
        id: spalte
        x: 10; y: 10
        width: menue.width - 20
        spacing: 10

        // ── Start / Stopp ──
        Rectangle {
            width: parent.width; height: 44; radius: 8
            color: startMaus.containsMouse ? Qt.lighter(menue.rot, 1.12) : menue.rot
            Row {
                anchors.centerIn: parent; spacing: 10
                Rectangle {
                    width: 14; height: 14; radius: menue.laeuft ? 2 : 7; color: "white"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    color: "white"; font.pixelSize: 15; font.bold: true
                    text: menue.laeuft ? "Stopp  " + menue.zeit(menue.sekunden) + (menue.fuenfMinuten ? " / 05:00" : "") : "Aufnehmen"
                }
            }
            MouseArea { id: startMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: menue.laeuft ? menue.stoppen() : menue.starten() }
        }

        // ── Was aufnehmen ──
        Row {
            width: parent.width; spacing: 6
            visible: !menue.laeuft
            Wahl { width: (parent.width - 6) / 2; text: "Bildschirm"; an: !menue.bereich; onClicked: menue.option("bereich", false) }
            Wahl { width: (parent.width - 6) / 2; text: "Bereich / Fenster"; an: menue.bereich; onClicked: menue.option("bereich", true) }
        }
        Row {
            width: parent.width; spacing: 6
            visible: !menue.laeuft
            Wahl { width: (parent.width - 12) / 3; text: "PC-Ton"; an: menue.pcTon; onClicked: menue.option("pcTon", !menue.pcTon) }
            Wahl { width: (parent.width - 12) / 3; text: "Mikro"; an: menue.mikro; onClicked: menue.option("mikro", !menue.mikro) }
            Wahl { width: (parent.width - 12) / 3; text: "max. 5 Min"; an: menue.fuenfMinuten; onClicked: menue.option("fuenfMinuten", !menue.fuenfMinuten) }
        }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            width: parent.width; wrapMode: Text.WordWrap
            visible: !menue.laeuft && menue.bereich
            color: menue.blass(0.6); font.pixelSize: 11
            text: "Beim Start fragt das System einmal, was aufgenommen wird."
        }

        // ── Danach ──
        Row {
            width: parent.width; spacing: 6
            Knopf { width: (parent.width - 6) / 2; text: "Letzte Aufnahme"; aktiv: menue.letzte !== ""; onClicked: menue.befehl("open-last") }
            Knopf { width: (parent.width - 6) / 2; text: "Ordner Videos"; onClicked: menue.befehl("open-folder") }
        }
        Knopf { width: parent.width; text: "Mit Link teilen (Loom, bis 5 Min)"; onClicked: menue.befehl("loom") }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            width: parent.width; elide: Text.ElideMiddle
            visible: menue.letzte !== ""
            color: menue.blass(0.5); font.pixelSize: 10
            text: menue.letzte.split("/").pop()
        }
    }

    component Wahl: Rectangle {
        id: w
        property string text: ""
        property bool an: false
        signal clicked()
        height: 30; radius: 6
        color: an ? Qt.rgba(0.9, 0.28, 0.3, 0.85) : menue.blass(wMaus.containsMouse ? 0.2 : 0.1)
        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: w.text; font.pixelSize: 12; font.bold: w.an; color: w.an ? "white" : menue.textFarbe }
        MouseArea { id: wMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.clicked() }
    }
    component Knopf: Rectangle {
        id: k
        property string text: ""
        property bool aktiv: true
        signal clicked()
        height: 30; radius: 6
        opacity: aktiv ? 1 : 0.4
        color: menue.blass(kMaus.containsMouse ? 0.2 : 0.1)
        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: k.text; font.pixelSize: 12; color: menue.textFarbe }
        MouseArea { id: kMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (k.aktiv) k.clicked() }
    }
}
