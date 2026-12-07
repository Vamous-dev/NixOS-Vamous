// Tab "Trades": schneller Überblick über die automatisch aufgenommenen Trades.
// Daten: ~/Videos/Trades/trades.jsonl (schreibt der Dienst trade-aufnahme).
// Kommentar und "Plan eingehalten" speichert das Widget selbst.
import QtQuick

Item {
    id: seite
    property var f                       // Farben der Notiz
    property string tradesText: ""       // Inhalt von trades.jsonl
    property string ordner: ""           // Ordner der Videos
    property string notizenJson: "{}"    // { id: { k: "Kommentar", p: true } }
    signal notizenAendern(string json)
    signal kopieren(string text)

    property var trades: []
    property var notizen: ({})
    onTradesTextChanged: einlesen()
    onNotizenJsonChanged: { try { notizen = JSON.parse(notizenJson || "{}"); } catch (e) { notizen = {}; } }
    Component.onCompleted: { einlesen(); notizenJsonChanged(); }

    function einlesen() {
        var liste = [];
        var zeilen = tradesText.split("\n");
        for (var i = 0; i < zeilen.length; i++) {
            if (zeilen[i].trim() === "") continue;
            try { liste.push(JSON.parse(zeilen[i])); } catch (e) { }
        }
        liste.reverse(); // neueste oben
        trades = liste;
    }
    function notizSetzen(id, feld, wert) {
        var n = JSON.parse(JSON.stringify(notizen));
        n[id] = n[id] || {};
        n[id][feld] = wert;
        notizen = n;
        notizenAendern(JSON.stringify(n));
    }

    function tag(t) { var d = new Date(t * 1000); return d.toDateString(); }
    function tagText(t) {
        var d = new Date(t * 1000);
        var namen = ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"];
        var heute = new Date();
        var vorsatz = d.toDateString() === heute.toDateString() ? "Heute, " : "";
        return vorsatz + namen[d.getDay()] + " " + d.getDate() + "." + (d.getMonth() + 1) + "." + d.getFullYear();
    }
    function uhr(t) { return Qt.formatTime(new Date(t * 1000), "HH:mm:ss"); }
    function dauer(s) {
        if (s === undefined || s === null) return "";
        if (s < 60) return s + " s";
        var m = Math.floor(s / 60);
        if (m < 60) return m + " min " + (s % 60) + " s";
        return Math.floor(m / 60) + " h " + (m % 60) + " min";
    }
    function zahl(x) { return x === null || x === undefined ? "–" : String(x); }
    function vorzeichen(x, nachkomma) {
        if (x === null || x === undefined) return "–";
        var t = nachkomma ? Math.abs(x).toFixed(nachkomma) : String(Math.abs(x));
        return (x > 0 ? "+" : x < 0 ? "−" : "±") + t;
    }
    function farbe(x) { return x === null || x === undefined ? f.blass : x > 0 ? f.gruen : x < 0 ? "#B23A2A" : f.blass; }

    // Zusammenfassung für heute
    property var heute: {
        var z = { n: 0, plus: 0, minus: 0, dollar: 0, ticks: 0, dauer: 0, laengste: 0 };
        var h = new Date().toDateString();
        for (var i = 0; i < trades.length; i++) {
            var t = trades[i];
            if (tag(t.start) !== h) continue;
            z.n++;
            if (t.dollar > 0) z.plus++; else if (t.dollar < 0) z.minus++;
            z.dollar += t.dollar || 0;
            z.ticks += (t.ticks || 0) * (t.menge || 1);
            z.dauer += t.dauer || 0;
            z.laengste = Math.max(z.laengste, t.dauer || 0);
        }
        return z;
    }

    Flickable {
        id: liste
        anchors.fill: parent
        anchors.margins: 1
        contentHeight: spalte.height + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: spalte
            x: 12; y: 10
            width: liste.width - 26
            spacing: 8

            // Heute
            Rectangle {
                width: parent.width; height: heute.n > 0 ? 74 : 58; radius: 10
                color: f.pille; border.color: f.kante
                Column {
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        text: "HEUTE: " + heute.n + (heute.n === 1 ? " TRADE" : " TRADES")
                        font.pixelSize: 12; font.bold: true; font.letterSpacing: 1.1; color: f.akzent
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        text: heute.n === 0 ? "noch nichts gehandelt"
                            : heute.plus + " Gewinner · " + heute.minus + " Verlierer · " + vorzeichen(Math.round(heute.ticks * 10) / 10) + " Ticks"
                        font.pixelSize: 13; color: f.tinte
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        visible: heute.n > 0
                        text: "Dauer Ø " + dauer(Math.round(heute.dauer / Math.max(1, heute.n))) + " · längster " + dauer(heute.laengste)
                        font.pixelSize: 12; color: f.blass
                    }
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    anchors.right: parent.right; anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    visible: heute.n > 0
                    text: vorzeichen(heute.dollar, 2) + " $"
                    font.pixelSize: 20; font.bold: true; color: farbe(heute.dollar)
                }
            }

            // Ordner
            Item {
                width: parent.width; height: 22
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    id: ordnerText
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - ordnerKnopf.width - 8
                    text: "Videos: " + (seite.ordner || "~/Videos/Trades")
                    elide: Text.ElideMiddle
                    font.pixelSize: 12; color: f.blass
                }
                Rectangle {
                    id: ordnerKnopf
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: ok.implicitWidth + 16; height: 22; radius: 6
                    color: om.containsMouse ? "#FFF3C4" : f.pille; border.color: "#DCC77A"
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: ok; anchors.centerIn: parent; text: "Ordner öffnen"; font.pixelSize: 12; color: f.tinte }
                    MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.openUrlExternally("file://" + seite.ordner) }
                }
            }

            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                width: parent.width
                visible: trades.length === 0
                topPadding: 20
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                color: f.blass; font.pixelSize: 13
                text: "Noch keine Trades.\n\nSobald in Sierra Chart eine Position offen ist, nimmt der PC auf. "
                    + "Nach dem Schließen steht der Trade hier, mit Video, Einstieg, Ausstieg und Ergebnis."
            }

            Repeater {
                model: trades
                delegate: Column {
                    id: eintrag
                    required property var modelData
                    required property int index
                    property var t: modelData
                    property var n: notizen[t.id] || {}
                    property bool neuerTag: index === 0 || tag(trades[index - 1].start) !== tag(t.start)
                    width: spalte.width
                    spacing: 6

                    // Tages-Überschrift
                    Item {
                        visible: eintrag.neuerTag
                        width: parent.width; height: visible ? 28 : 0
                        Text {
                            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                            id: tagTitel
                            y: 8
                            text: tagText(eintrag.t.start).toUpperCase()
                            font.pixelSize: 12; font.bold: true; font.letterSpacing: 1.1; color: f.akzent
                        }
                        Rectangle { anchors.top: tagTitel.bottom; anchors.topMargin: 2; width: tagTitel.implicitWidth; height: 2; radius: 1; color: f.akzent }
                    }

                    Rectangle {
                        width: parent.width
                        height: karteInhalt.height + 20
                        radius: 10
                        color: f.pille
                        border.color: f.kante
                        Rectangle { // Farbstreifen links: grün/rot
                            width: 4; height: parent.height - 16; y: 8; x: 0; radius: 2
                            color: farbe(eintrag.t.dollar)
                        }

                        Column {
                            id: karteInhalt
                            x: 14; y: 10
                            width: parent.width - 26
                            spacing: 5

                            // Zeile 1: Nr, Symbol, Richtung, Ergebnis
                            Item {
                                width: parent.width; height: 24
                                Row {
                                    spacing: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    Rectangle {
                                        width: 24; height: 20; radius: 10; color: "#F3E3A1"
                                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: eintrag.t.nr || "?"; font.pixelSize: 11; font.bold: true; color: f.akzent }
                                    }
                                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: eintrag.t.symbol; font.pixelSize: 14; font.bold: true; color: f.tinte; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle {
                                        width: rt.implicitWidth + 12; height: 18; radius: 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: eintrag.t.richtung === "Long" ? "#DDF2E3" : "#F8DCD8"
                                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: rt; anchors.centerIn: parent; text: eintrag.t.richtung + " " + eintrag.t.menge; font.pixelSize: 11; font.bold: true
                                            color: eintrag.t.richtung === "Long" ? f.gruen : "#B23A2A" }
                                    }
                                }
                                Text {
                                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                    text: (eintrag.t.ticks !== null && eintrag.t.ticks !== undefined ? vorzeichen(eintrag.t.ticks) + " T   " : "")
                                        + vorzeichen(eintrag.t.dollar, 2) + " $"
                                    font.pixelSize: 14; font.bold: true; color: farbe(eintrag.t.dollar)
                                }
                            }
                            // Zeile 2: Einstieg → Ausstieg
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                width: parent.width; wrapMode: Text.Wrap
                                textFormat: Text.StyledText
                                text: "Ein <b>" + zahl(eintrag.t.einstieg) + "</b> " + uhr(eintrag.t.start)
                                    + "  →  Aus <b>" + zahl(eintrag.t.ausstieg) + "</b> " + uhr(eintrag.t.ende)
                                    + "  · Dauer <b>" + dauer(eintrag.t.dauer) + "</b>"
                                font.pixelSize: 12; color: f.tinte
                            }
                            // Zeile 3: bester / schlechtester Moment
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                visible: eintrag.t.besterTicks !== null && eintrag.t.besterTicks !== undefined
                                text: "Bester Moment " + vorzeichen(eintrag.t.besterTicks) + " T · schlechtester " + vorzeichen(eintrag.t.schlechtesterTicks) + " T"
                                    + (eintrag.t.konto ? " · Konto " + eintrag.t.konto : "")
                                font.pixelSize: 12; color: f.blass
                            }
                            // Zeile 4: Video
                            Item {
                                width: parent.width; height: 24
                                visible: !!eintrag.t.video
                                Rectangle {
                                    id: abspielen
                                    // Video liegt auf dem Backup-PC: nur Name zeigen, nicht abspielen
                                    property bool woanders: (eintrag.t.video || "").indexOf("Backup-PC:") === 0
                                    width: at.implicitWidth + 18; height: 22; radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: abspielen.woanders ? f.pille : (am.containsMouse ? "#2F6FB0" : "#3B82C4")
                                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: at; anchors.centerIn: parent; text: abspielen.woanders ? "Video auf Backup-PC" : "▶  Video"
                                        color: abspielen.woanders ? f.blass : "white"; font.pixelSize: 12; font.bold: true }
                                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; enabled: !abspielen.woanders; cursorShape: Qt.PointingHandCursor
                                        onClicked: Qt.openUrlExternally("file://" + eintrag.t.video) }
                                }
                                Text {
                                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                    anchors.left: abspielen.right; anchors.leftMargin: 8
                                    anchors.right: pfadKopie.left; anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (eintrag.t.video || "").replace("Backup-PC: ", "").split("/").pop()
                                    elide: Text.ElideMiddle
                                    font.family: f.mono; font.pixelSize: 11; color: f.blass
                                }
                                Item { // Pfad kopieren
                                    id: pfadKopie
                                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                    width: 18; height: 18
                                    Rectangle { x: 6; y: 1; width: 10; height: 11; radius: 2; color: "transparent"; border.color: f.akzent; border.width: 2 }
                                    Rectangle { x: 2; y: 5; width: 10; height: 11; radius: 2; color: f.pille; border.color: f.akzent; border.width: 2 }
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                        onClicked: seite.kopieren(eintrag.t.video) }
                                }
                            }
                            // Zeile 5: eigener Kommentar
                            Item {
                                width: parent.width; height: 26
                                TextInput {
                                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                    id: kommentar
                                    anchors.left: parent.left; anchors.right: plan.left; anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: eintrag.n.k || ""
                                    font.pixelSize: 13; color: f.tinte
                                    selectByMouse: true; clip: true
                                    onEditingFinished: if (text !== (eintrag.n.k || "")) notizSetzen(eintrag.t.id, "k", text)
                                }
                                Text {
                                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                    anchors.left: kommentar.left; anchors.verticalCenter: parent.verticalCenter
                                    visible: kommentar.text === "" && !kommentar.activeFocus
                                    text: "Setup / Gedanke …"
                                    font.pixelSize: 13; font.italic: true; color: "#A89F80"
                                }
                                Rectangle { anchors.bottom: parent.bottom; anchors.left: kommentar.left; anchors.right: kommentar.right; height: 1; color: kommentar.activeFocus ? f.akzent : f.kante }
                                Row {
                                    id: plan
                                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6
                                    Rectangle {
                                        width: 16; height: 16; radius: 4
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: eintrag.n.p ? f.gruen : f.pille
                                        border.color: eintrag.n.p ? f.gruen : f.akzent; border.width: 2
                                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 11; font.bold: true; visible: !!eintrag.n.p }
                                    }
                                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: "nach Plan"; font.pixelSize: 12; color: f.tinte; anchors.verticalCenter: parent.verticalCenter }
                                }
                                MouseArea {
                                    anchors.fill: plan; anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: notizSetzen(eintrag.t.id, "p", !eintrag.n.p)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle { // schmaler Rollbalken
        visible: liste.contentHeight > liste.height
        anchors.right: parent.right; anchors.rightMargin: 3
        y: liste.visibleArea.yPosition * liste.height
        width: 4; radius: 2
        height: Math.max(30, liste.visibleArea.heightRatio * liste.height)
        color: "#55B9770E"
    }
}
