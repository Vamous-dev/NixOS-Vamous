// Aufklappfenster der Uhr: links Datum, Städte (Ort, Uhrzeit, Abstand zu UTC/GMT)
// mit Plus-Knopf, darunter das Wetter; rechts der Kalender (kommt von außen).
// Nur QtQuick, damit es sich auch ohne Plasma testen lässt.
import QtQuick

Item {
    id: p
    implicitWidth: 880
    implicitHeight: Math.max(500, 310 + (zonen.length + 2) * 34)

    property date jetzt: new Date()          // Ortszeit
    property int lokalOffset: 3600           // Sekunden zu UTC (Berlin: 3600 / 7200)
    property string lokalName: "Berlin"
    property var zonen: []                   // ["Europe/London", ...]
    property var offsets: ({})               // Zone → Sekunden zu UTC
    property Component kalender: null
    // Wetter: Daten und Einstellungen kommen von außen (Plasma speichert sie)
    property string lage: ""
    property string gespeicherteDaten: ""
    property int wetterAnsicht: 0
    signal wetterAnsichtAendern(int ansicht)
    signal lageAendern(string lage)
    signal datenSpeichern(string json)
    signal zoneHinzu(string zone)
    signal zoneWeg(string zone)

    // Farben kommen vom KDE-Design (hell oder dunkel), hier nur Ersatzwerte
    property color text: "#F2F4F8"
    property color blass: "#A7B0C0"
    property color grund: p.grund
    readonly property color linie: Qt.rgba(text.r, text.g, text.b, 0.2)
    function hauch(a) { return Qt.rgba(p.text.r, p.text.g, p.text.b, a); }

    Staedte { id: staedte }

    function zwei(n) { return (n < 10 ? "0" : "") + n; }
    function zeitIn(offset) {
        var d = new Date(p.jetzt.getTime() + offset * 1000);
        return zwei(d.getUTCHours()) + ":" + zwei(d.getUTCMinutes());
    }
    function tagIn(offset) {
        var d = new Date(p.jetzt.getTime() + offset * 1000);
        var l = new Date(p.jetzt.getTime() + p.lokalOffset * 1000);
        var diff = Math.round((Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()) - Date.UTC(l.getUTCFullYear(), l.getUTCMonth(), l.getUTCDate())) / 86400000);
        return diff === 0 ? "" : diff > 0 ? "morgen" : "gestern";
    }
    function abstand(offset) {
        if (offset === 0) return "±0";
        var h = Math.floor(Math.abs(offset) / 3600), m = Math.round((Math.abs(offset) % 3600) / 60);
        return (offset < 0 ? "−" : "+") + h + (m ? ":" + zwei(m) : "");
    }
    function unterschied(offset) {
        var s = (offset - p.lokalOffset) / 3600;
        if (s === 0) return "gleiche Zeit wie " + p.lokalName;
        var b = Math.abs(s);
        var t = (b % 1 === 0 ? String(b) : b.toFixed(1).replace(".", ",")) + " Std.";
        return s < 0 ? t + " früher" : t + " später";
    }
    readonly property var wochentage: ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]
    readonly property var monate: ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"]

    // ── Linke Seite ──
    Item {
        id: links
        x: 14; y: 12
        width: 430; height: parent.height - 24

        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: datum; text: p.wochentage[p.jetzt.getDay()] + ", " + p.jetzt.getDate() + ". " + p.monate[p.jetzt.getMonth()] + " " + p.jetzt.getFullYear()
            color: p.text; font.pixelSize: 20 }

        // Kopf der Städte-Liste mit Plus-Knopf
        Item {
            id: kopf
            anchors.top: datum.bottom; anchors.topMargin: 12
            width: parent.width; height: 28
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.verticalCenter: parent.verticalCenter; text: "Städte"; color: p.text; font.pixelSize: 15; font.bold: true }
            Rectangle {
                id: plus
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                width: plusText.implicitWidth + 22; height: 26; radius: 13
                color: pm.containsMouse || suche.visible ? p.hauch(0.25) : p.hauch(0.12); border.color: p.linie
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: plusText; anchors.centerIn: parent; text: suche.visible ? "✕  Fertig" : "＋  Stadt"; color: p.text; font.pixelSize: 13 }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { suche.visible = !suche.visible; feld.text = ""; if (suche.visible) feld.forceActiveFocus(); } }
            }
        }

        // Suchfeld für eine neue Stadt
        Column {
            id: suche
            visible: false
            anchors.top: kopf.bottom; anchors.topMargin: 6
            width: parent.width; spacing: 2
            z: 5
            Rectangle {
                width: parent.width; height: 30; radius: 6; color: p.grund; border.color: p.hauch(0.4)
                TextInput { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: feld; anchors.fill: parent; anchors.margins: 7; color: p.text; font.pixelSize: 13; clip: true
                    onAccepted: { var t = staedte.suchen(text); if (t.length > 0) { p.zoneHinzu(t[0].zone); suche.visible = false; } }
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: feld.text === ""; text: "Stadt tippen, z. B. Tokio, Sydney, Singapur …"; color: p.blass; font.pixelSize: 13 } }
            }
            Repeater {
                model: staedte.suchen(feld.text)
                delegate: Rectangle {
                    required property var modelData
                    width: suche.width; height: 26; radius: 4
                    color: sm.containsMouse ? p.hauch(0.25) : p.grund
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.verticalCenter: parent.verticalCenter; x: 8; text: modelData.name; color: p.text; font.pixelSize: 13 }
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 8
                        text: modelData.zone; color: p.blass; font.pixelSize: 11 }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { p.zoneHinzu(modelData.zone); suche.visible = false; } }
                }
            }
        }

        // Liste: hier (fett), Weltzeit, dann die Städte
        Column {
            id: liste
            anchors.top: kopf.bottom; anchors.topMargin: 6
            width: parent.width
            Repeater {
                model: [{ zone: "", lokal: true }, { zone: "UTC", utc: true }].concat(p.zonen.map(function (z) { return { zone: z }; }))
                delegate: Item {
                    id: zeile
                    required property var modelData
                    required property int index
                    property int off: modelData.lokal ? p.lokalOffset : modelData.utc ? 0 : (p.offsets[modelData.zone] !== undefined ? p.offsets[modelData.zone] : 0)
                    property bool bekannt: modelData.lokal || modelData.utc || p.offsets[modelData.zone] !== undefined
                    width: liste.width; height: 34
                    Rectangle { anchors.fill: parent; radius: 6; color: zm.containsMouse ? p.hauch(0.07) : "transparent" }
                    MouseArea { id: zm; anchors.fill: parent; hoverEnabled: true }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        id: ort
                        x: 6; anchors.verticalCenter: parent.verticalCenter
                        width: 150; elide: Text.ElideRight
                        text: zeile.modelData.lokal ? p.lokalName : zeile.modelData.utc ? "UTC / GMT" : staedte.name(zeile.modelData.zone)
                        color: p.text; font.pixelSize: 14; font.bold: !!zeile.modelData.lokal
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.left: ort.right; anchors.leftMargin: 4; anchors.verticalCenter: parent.verticalCenter
                        text: zeile.modelData.utc ? "Weltzeit" : zeile.bekannt ? "UTC" + p.abstand(zeile.off) + " · GMT" + p.abstand(zeile.off) : "unbekannte Zeitzone"
                        color: p.blass; font.pixelSize: 12
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        id: uhr
                        anchors.right: weg.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                        text: zeile.bekannt ? p.zeitIn(zeile.off) : "–"
                        color: p.text; font.pixelSize: 16; font.bold: !!zeile.modelData.lokal
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.right: uhr.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                        visible: !zeile.modelData.lokal && zeile.bekannt
                        text: p.tagIn(zeile.off) !== "" ? p.tagIn(zeile.off) : (zm.containsMouse || wm.containsMouse) ? p.unterschied(zeile.off) : ""
                        color: p.blass; font.pixelSize: 11
                    }
                    // Entfernen (nur bei Städten, erscheint beim Drüberfahren)
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        id: weg
                        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                        width: 16; horizontalAlignment: Text.AlignHCenter
                        text: "✕"; color: wm.containsMouse ? "#FF7A7A" : p.blass; font.pixelSize: 12
                        opacity: !zeile.modelData.lokal && !zeile.modelData.utc && (zm.containsMouse || wm.containsMouse) ? 1 : 0
                        MouseArea { id: wm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            enabled: !zeile.modelData.lokal && !zeile.modelData.utc
                            onClicked: p.zoneWeg(zeile.modelData.zone) }
                    }
                }
            }
        }

        Rectangle { id: strich; anchors.top: liste.bottom; anchors.topMargin: 8; width: parent.width; height: 1; color: p.linie }

        WetterTeil {
            id: wetterTeil
            anchors.top: strich.bottom; anchors.topMargin: 10
            anchors.bottom: parent.bottom
            width: parent.width
            text: p.text; blass: p.blass; linie: p.linie
            lage: p.lage
            gespeicherteDaten: p.gespeicherteDaten
            ansicht: p.wetterAnsicht
            onAnsichtAendern: a => p.wetterAnsichtAendern(a)
            onLageAendern: l => p.lageAendern(l)
            onDatenSpeichern: d => p.datenSpeichern(d)
        }
    }

    Rectangle { x: links.x + links.width + 12; y: 0; width: 1; height: parent.height; color: p.linie }

    // ── Rechte Seite: Kalender ──
    Loader {
        x: links.x + links.width + 25; y: 8
        width: parent.width - x - 10; height: parent.height - 16
        sourceComponent: p.kalender
    }
}
