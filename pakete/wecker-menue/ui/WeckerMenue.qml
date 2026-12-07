// Wecker-Menü: Aussehen (nur QtQuick). Die Arbeit macht der Befehl wecker-sync.
import QtQuick

Item {
    id: menue
    property color textFarbe: "#EEEEEE"
    property var daten: ({ wecker: [], klingelt: "", link: "", kanal: "", qr: "" })
    property string meldung: ""
    property bool handyOffen: false
    property int leerenNr: 0
    onLeerenNrChanged: leeren()
    signal stellen(string zeit, string text)
    signal loeschen(string id)
    signal aus()
    signal test()
    signal neuerKanal()
    property bool kanalFragen: false

    readonly property color orange: "#F5A524"
    readonly property color rot: "#E5484D"
    readonly property int r: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
    implicitWidth: 320
    implicitHeight: spalte.implicitHeight + 20

    function blass(a) { return Qt.rgba(textFarbe.r, textFarbe.g, textFarbe.b, a); }
    function absenden() {
        if (zeitFeld.text.trim() === "") { zeitFeld.forceActiveFocus(); return; }
        menue.stellen(zeitFeld.text.trim(), textFeld.text.trim());
    }
    function leeren() { zeitFeld.text = ""; textFeld.text = ""; }

    Column {
        id: spalte
        x: 10; y: 10
        width: menue.width - 20
        spacing: 10

        // ── Klingelt gerade ──
        Rectangle {
            visible: menue.daten.klingelt !== ""
            width: parent.width; height: 52; radius: 8
            color: ausMaus.containsMouse ? Qt.lighter(menue.rot, 1.12) : menue.rot
            Column {
                anchors.centerIn: parent
                Text { renderType: menue.r; anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.pixelSize: 15; font.bold: true; text: "⏰  Aus (PC + Handy)" }
                Text { renderType: menue.r; anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.pixelSize: 11; text: menue.daten.klingelt }
            }
            MouseArea { id: ausMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menue.aus() }
        }

        // ── Neuer Wecker ──
        Text { renderType: menue.r; color: menue.textFarbe; font.pixelSize: 14; font.bold: true; text: "Neuer Wecker" }
        Row {
            width: parent.width; spacing: 6
            Feld { id: zeitFeld; width: 96; hinweis: "14:30"; onFertig: textFeld.forceActiveFocus() }
            Feld { id: textFeld; width: parent.width - 96 - 6; hinweis: "Woran erinnern?"; onFertig: menue.absenden() }
        }
        Row {
            width: parent.width; spacing: 6
            Repeater {
                model: ["+10", "+30", "+60"]
                Knopf { width: (parent.width - 18) / 4; text: modelData + " Min"; onClicked: menue.stellen(modelData, textFeld.text.trim()) }
            }
            Rectangle {
                width: (parent.width - 18) / 4; height: 30; radius: 6
                color: stellMaus.containsMouse ? Qt.lighter(menue.orange, 1.1) : menue.orange
                Text { renderType: menue.r; anchors.centerIn: parent; text: "Stellen"; font.pixelSize: 12; font.bold: true; color: "#1a1a1a" }
                MouseArea { id: stellMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menue.absenden() }
            }
        }
        Text {
            renderType: menue.r; width: parent.width; wrapMode: Text.WordWrap
            color: menue.meldung.indexOf("✓") === 0 ? "#46A758" : menue.blass(0.55); font.pixelSize: 11
            text: menue.meldung !== "" ? menue.meldung : "Uhrzeit wie 14:30, +20 (Minuten) oder 8.12. 9:00"
        }

        // ── Kommende Wecker ──
        Text {
            renderType: menue.r; color: menue.textFarbe; font.pixelSize: 14; font.bold: true
            text: "Kommende Wecker" + (menue.daten.wecker.length ? " (" + menue.daten.wecker.length + ")" : "")
        }
        Text {
            visible: menue.daten.wecker.length === 0
            renderType: menue.r; color: menue.blass(0.55); font.pixelSize: 12; text: "Keine."
        }
        Flickable {
            width: parent.width
            height: Math.min(liste.implicitHeight, 260)
            contentHeight: liste.implicitHeight
            clip: true
            visible: menue.daten.wecker.length > 0
            Column {
                id: liste
                width: parent.width
                spacing: 4
                Repeater {
                    model: menue.daten.wecker
                    Rectangle {
                        width: liste.width; height: 40; radius: 6
                        color: menue.blass(0.07)
                        Text {
                            renderType: menue.r
                            x: 8; anchors.verticalCenter: parent.verticalCenter
                            width: 62; horizontalAlignment: Text.AlignLeft
                            color: menue.textFarbe; font.pixelSize: 14; font.bold: true
                            text: modelData.zeit
                        }
                        Column {
                            x: 72; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 72 - 34
                            Text { renderType: menue.r; width: parent.width; elide: Text.ElideRight; color: menue.textFarbe; font.pixelSize: 12; text: modelData.title }
                            Text {
                                renderType: menue.r; width: parent.width; elide: Text.ElideRight; color: menue.blass(0.55); font.pixelSize: 10
                                text: modelData.tag + (modelData.quelle === "news" ? " · News" : "") + (modelData.handy ? " · Handy ✓" : " · Handy folgt")
                            }
                        }
                        Text {
                            renderType: menue.r
                            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            text: "✕"; font.pixelSize: 13; color: xMaus.containsMouse ? menue.rot : menue.blass(0.5)
                            MouseArea { id: xMaus; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menue.loeschen(modelData.id) }
                        }
                    }
                }
            }
        }

        // ── Handy ──
        Row {
            width: parent.width; spacing: 6
            Knopf { width: (parent.width - 6) / 2; text: menue.handyOffen ? "Handy ausblenden" : "Handy verbinden"; onClicked: menue.handyOffen = !menue.handyOffen }
            Knopf { width: (parent.width - 6) / 2; text: "Test in 20 Sek."; onClicked: menue.test() }
        }
        Column {
            visible: menue.handyOffen
            width: parent.width; spacing: 6
            Text {
                renderType: menue.r; width: parent.width; wrapMode: Text.WordWrap; color: menue.textFarbe; font.pixelSize: 11
                text: "1. App „ntfy“ aufs Handy laden.\n2. Code mit der Handy-Kamera scannen (oder in ntfy „+“ und den Kanal unten eintippen).\n3. Android: ntfy → Einstellungen → „Bei höchster Priorität dauerhaft alarmieren“ an.\n4. Am Handy immer den Knopf „Aus (Handy + PC)“ in der Meldung nehmen, nicht wegwischen."
            }
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: menue.daten.qr !== ""
                source: menue.daten.qr !== "" ? "file://" + menue.daten.qr + "?" + menue.daten.kanal : ""
                width: 180; height: 180; smooth: false; cache: false
            }
            Text {
                renderType: menue.r; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WrapAnywhere
                color: menue.blass(0.7); font.pixelSize: 11; font.family: "monospace"
                text: menue.daten.kanal
            }
            Text {
                renderType: menue.r; width: parent.width; wrapMode: Text.WordWrap; color: menue.blass(0.5); font.pixelSize: 10
                text: "Den Kanalnamen niemandem zeigen: wer ihn kennt, sieht deine Wecker. Fremde Meldungen am Handy? Dann neuen Kanal anlegen."
            }
            Knopf {
                width: parent.width
                text: menue.kanalFragen ? "Wirklich? Nochmal klicken = neuer Kanal" : "Neuen Kanal anlegen"
                onClicked: {
                    if (menue.kanalFragen) { menue.kanalFragen = false; menue.neuerKanal(); }
                    else menue.kanalFragen = true;
                }
            }
            Text {
                visible: menue.kanalFragen
                renderType: menue.r; width: parent.width; wrapMode: Text.WordWrap; color: menue.blass(0.6); font.pixelSize: 10
                text: "Danach am Handy in ntfy den alten Kanal löschen und den neuen QR-Code scannen. Deine Wecker bleiben."
            }
        }
    }

    component Knopf: Rectangle {
        id: k
        property string text: ""
        signal clicked()
        height: 30; radius: 6
        color: menue.blass(kMaus.containsMouse ? 0.2 : 0.1)
        Text { renderType: menue.r; anchors.centerIn: parent; text: k.text; font.pixelSize: 12; color: menue.textFarbe }
        MouseArea { id: kMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.clicked() }
    }
    component Feld: Rectangle {
        id: f
        property alias text: eingabe.text
        property string hinweis: ""
        signal fertig()
        function forceActiveFocus() { eingabe.forceActiveFocus(); }
        height: 32; radius: 6
        color: menue.blass(0.08)
        border.width: eingabe.activeFocus ? 1 : 0
        border.color: menue.orange
        TextInput {
            id: eingabe
            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
            verticalAlignment: TextInput.AlignVCenter
            color: menue.textFarbe; font.pixelSize: 13; clip: true
            selectByMouse: true
            onAccepted: f.fertig()
        }
        Text {
            anchors.fill: eingabe; verticalAlignment: Text.AlignVCenter
            visible: eingabe.text === "" && !eingabe.activeFocus
            renderType: menue.r; color: menue.blass(0.4); font.pixelSize: 13; text: f.hinweis
        }
    }
}
