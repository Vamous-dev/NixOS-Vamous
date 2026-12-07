// US-News (Forex Factory) mit Wecker: das ganze Aussehen.
// Gleich für Mini-Programm (Schreibtisch), Aufklapp-Menü (Leiste) und App-Fenster.
// Nur QtQuick: liest das JSON von „news-wecker json“, zählt jede Sekunde herunter,
// schickt Änderungen als Befehl („setze minuten 15“) an die Hülle (main.qml).
import QtQuick

Item {
    id: nw
    implicitWidth: 380
    implicitHeight: 600

    property string json: ""
    property bool rahmen: true        // eigener dunkler Hintergrund (Schreibtisch/Fenster)
    property double jetzt: Date.now()
    signal befehl(string text)

    property var d: null
    onJsonChanged: {
        if (json === "") return;
        try { d = JSON.parse(json); } catch (e) { }
    }
    readonly property var ev: d && d.ereignisse ? d.ereignisse : []
    readonly property var es: d && d.einstellungen ? d.einstellungen : ({})
    property bool einstellen: false
    // Responsiv: schmal = Nebeneinander wird Untereinander, niedrig = Zeitstrahl weg.
    // Schrift bleibt gleich groß, mehr Höhe zeigt mehr Zeilen.
    readonly property bool schmal: width < 340
    readonly property bool niedrig: height < 420

    Timer {
        interval: 1000; repeat: true; running: nw.visible
        onTriggered: nw.jetzt = Date.now()
    }

    // ── Farben ──
    readonly property color grund: "#F00D1016"
    readonly property color karte: "#14FFFFFF"
    readonly property color linie: "#1FFFFFFF"
    readonly property color text: "#F3F5F9"
    readonly property color blass: "#8E96A8"
    readonly property color rot: "#FF3B4E"
    readonly property color rotDunkel: "#7A0E1A"
    readonly property color orange: "#FF9F1C"
    readonly property color gelb: "#F5D90A"
    readonly property color gruen: "#34D399"
    readonly property string mono: "monospace"

    function farbe(w) { return w === "High" ? rot : (w === "Medium" ? orange : gelb); }
    function zwei(n) { return (n < 10 ? "0" : "") + n; }
    function uhr(ms) { var t = new Date(ms); return zwei(t.getHours()) + ":" + zwei(t.getMinutes()); }
    readonly property var tage: ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"]
    readonly property var langeTage: ["SONNTAG", "MONTAG", "DIENSTAG", "MITTWOCH", "DONNERSTAG", "FREITAG", "SAMSTAG"]
    function tagKey(ms) { var t = new Date(ms); return t.getFullYear() * 10000 + t.getMonth() * 100 + t.getDate(); }
    function tagName(ms) {
        var t = new Date(ms);
        var heute = tagKey(jetzt), morgen = tagKey(jetzt + 86400000), k = tagKey(ms);
        var datum = zwei(t.getDate()) + "." + zwei(t.getMonth() + 1) + ".";
        if (k === heute || k === morgen) return (k === heute ? "HEUTE" : "MORGEN") + "  ·  " + tage[t.getDay()] + " " + datum;
        return langeTage[t.getDay()] + "  ·  " + datum;
    }
    function countdown(ms) {
        var s = Math.max(0, Math.floor((ms - jetzt) / 1000));
        var tg = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        if (tg > 0) return tg + " T  " + zwei(h) + ":" + zwei(m) + " h";
        return zwei(h) + ":" + zwei(m) + ":" + zwei(s % 60);
    }
    function minuten(ms) {
        var m = Math.round((ms - jetzt) / 60000);
        if (m < 60) return "in " + m + " Min.";
        if (m < 1440) return "in " + Math.floor(m / 60) + " Std. " + (m % 60) + " Min.";
        return "in " + Math.floor(m / 1440) + " Tagen";
    }

    // Nächstes Ereignis (alle mit derselben Uhrzeit zusammen)
    readonly property var naechste: {
        var r = [];
        for (var i = 0; i < ev.length; i++) {
            if (ev[i].zeit > jetzt - 120000) {
                if (r.length === 0 || r[0].zeit === ev[i].zeit) r.push(ev[i]);
                else break;
            }
        }
        return r;
    }
    readonly property bool laeuft: naechste.length > 0 && naechste[0].zeit <= jetzt
    readonly property double weckzeit: naechste.length > 0 ? naechste[0].zeit - (es.minuten || 10) * 60000 : 0

    // ── Bausteine ──
    component Glocke: Canvas {
        property bool an: true
        property color farbe: nw.text
        width: 16; height: 16
        onAnChanged: requestPaint()
        onFarbeChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            c.fillStyle = farbe; c.strokeStyle = farbe; c.lineWidth = 1.4;
            var w = width, h = height;
            c.beginPath();
            c.moveTo(w * 0.5, h * 0.1);
            c.bezierCurveTo(w * 0.22, h * 0.12, w * 0.22, h * 0.45, w * 0.2, h * 0.62);
            c.lineTo(w * 0.1, h * 0.76); c.lineTo(w * 0.9, h * 0.76); c.lineTo(w * 0.8, h * 0.62);
            c.bezierCurveTo(w * 0.78, h * 0.45, w * 0.78, h * 0.12, w * 0.5, h * 0.1);
            c.closePath();
            if (an) c.fill(); else c.stroke();
            c.beginPath(); c.arc(w * 0.5, h * 0.86, w * 0.1, 0, Math.PI * 2); c.fill();
            if (!an) {
                c.beginPath(); c.moveTo(w * 0.1, h * 0.08); c.lineTo(w * 0.92, h * 0.92); c.stroke();
            }
        }
    }
    component Zahnrad: Canvas {
        property color farbe: nw.blass
        width: 16; height: 16
        onFarbeChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            c.fillStyle = farbe;
            c.translate(width / 2, height / 2);
            for (var i = 0; i < 8; i++) {
                c.rotate(Math.PI / 4);
                c.fillRect(-1.6, -width * 0.48, 3.2, width * 0.3);
            }
            c.beginPath(); c.arc(0, 0, width * 0.32, 0, Math.PI * 2); c.fill();
            c.globalCompositeOperation = "destination-out";
            c.beginPath(); c.arc(0, 0, width * 0.14, 0, Math.PI * 2); c.fill();
        }
    }
    component Chip: Rectangle {
        id: chip
        property string label
        property bool aktiv: false
        property color akzent: nw.rot
        signal klick()
        height: 28
        width: chipText.implicitWidth + 22
        radius: 14
        color: aktiv ? Qt.rgba(akzent.r, akzent.g, akzent.b, 0.22) : (chipMaus.containsMouse ? "#22FFFFFF" : "#12FFFFFF")
        border.color: aktiv ? akzent : nw.linie
        border.width: 1
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chip.aktiv ? nw.text : nw.blass
            font.pixelSize: 12
            font.weight: chip.aktiv ? Font.DemiBold : Font.Normal
        }
        MouseArea { id: chipMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.klick() }
    }
    component Schalter: Rectangle {
        id: sch
        property bool an: false
        signal klick()
        width: 42; height: 24; radius: 12
        color: an ? nw.rot : "#33FFFFFF"
        Behavior on color { ColorAnimation { duration: 150 } }
        Rectangle {
            width: 18; height: 18; radius: 9; y: 3
            x: sch.an ? sch.width - width - 3 : 3
            color: "white"
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sch.klick() }
    }
    component Stepper: Row {
        id: st
        property int wert: 0
        property int schritt: 1
        property int min: 0
        property int max: 60
        property string einheit: ""
        property string nullText: ""
        signal neu(int w)
        spacing: 6
        Repeater {
            model: ["−", "+"]
            delegate: Rectangle {
                required property string modelData
                required property int index
                x: 0
                width: 28; height: 28; radius: 8
                color: knopfMaus.containsMouse ? "#2AFFFFFF" : "#14FFFFFF"
                border.color: nw.linie
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: modelData; color: nw.text; font.pixelSize: 16 }
                MouseArea {
                    id: knopfMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        var w = st.wert + (index === 0 ? -st.schritt : st.schritt);
                        w = Math.max(st.min, Math.min(st.max, w));
                        if (w !== st.wert) st.neu(w);
                    }
                }
            }
        }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            width: nw.schmal ? 44 : 64; height: 28
            verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight
            text: st.wert === 0 && st.nullText !== "" ? st.nullText : st.wert + " " + st.einheit
            color: nw.text; font.pixelSize: 13; font.weight: Font.DemiBold
        }
    }

    // ── Hintergrund ──
    Rectangle {
        anchors.fill: parent
        visible: nw.rahmen
        radius: 18
        color: nw.grund
        border.color: nw.linie
        border.width: 1
        // feiner roter Schein oben
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: 120; radius: 18
            gradient: Gradient {
                GradientStop { position: 0; color: "#26FF3B4E" }
                GradientStop { position: 1; color: "#00FF3B4E" }
            }
        }
    }

    // ── Kopf ──
    Item {
        id: kopf
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        height: 34
        Rectangle {
            id: punkt
            width: 10; height: 10; radius: 5
            anchors.verticalCenter: parent.verticalCenter
            color: nw.rot
            SequentialAnimation on opacity {
                loops: Animation.Infinite; running: nw.visible
                NumberAnimation { to: 0.25; duration: 900; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
            }
        }
        Column {
            anchors { left: punkt.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                text: (es.waehrungen && es.waehrungen.length === 1 ? es.waehrungen[0].replace("USD", "US") : "") + " NEWS"
                color: nw.text; font.pixelSize: 15; font.weight: Font.Bold; font.letterSpacing: 2.5
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                visible: !nw.schmal || nw.width > 280
                text: "Forex Factory · " + (es.wichtigkeit && es.wichtigkeit.length === 1 && es.wichtigkeit[0] === "High" ? "nur rot" : "gefiltert")
                color: nw.blass; font.pixelSize: 11; font.letterSpacing: 0.5
            }
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 6
            Rectangle {
                width: 34; height: 30; radius: 10
                color: es.an ? "#33FF3B4E" : "#14FFFFFF"
                border.color: es.an ? nw.rot : nw.linie
                Glocke { anchors.centerIn: parent; an: es.an === true; farbe: es.an ? nw.text : nw.blass }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nw.befehl("setze an " + (es.an ? "0" : "1")) }
            }
            Rectangle {
                width: 34; height: 30; radius: 10
                color: nw.einstellen ? "#2AFFFFFF" : "#14FFFFFF"
                border.color: nw.linie
                Zahnrad { anchors.centerIn: parent; farbe: nw.einstellen ? nw.text : nw.blass }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nw.einstellen = !nw.einstellen }
            }
        }
    }

    // ── Nächste News (groß) ──
    Rectangle {
        id: held
        visible: !nw.einstellen
        anchors { left: parent.left; right: parent.right; top: kopf.bottom; margins: 14; topMargin: 12 }
        height: heldInhalt.implicitHeight + 28
        radius: 14
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: nw.laeuft ? "#66FF3B4E" : "#40FF3B4E" }
            GradientStop { position: 1; color: "#0DFFFFFF" }
        }
        border.color: Qt.rgba(1, 0.23, 0.3, 0.45)
        border.width: 1
        Column {
            id: heldInhalt
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 6
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                width: parent.width; elide: Text.ElideRight
                text: nw.naechste.length === 0 ? "KEINE ROTEN NEWS MEHR DIESE WOCHE"
                    : (nw.laeuft ? "● JETZT" : "NÄCHSTE  ·  " + nw.tagName(nw.naechste[0].zeit).split("  ·  ")[0] + " " + nw.uhr(nw.naechste[0].zeit) + " Uhr")
                color: nw.laeuft ? nw.text : "#FFB3BA"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1.5
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                visible: nw.naechste.length > 0
                text: nw.naechste.length > 0 ? (nw.laeuft ? "LIVE" : nw.countdown(nw.naechste[0].zeit)) : ""
                color: nw.text; font.family: nw.mono; font.pixelSize: nw.schmal || nw.niedrig ? 28 : 38; font.weight: Font.Bold
            }
            Repeater {
                model: nw.naechste
                delegate: Row {
                    required property var modelData
                    width: heldInhalt.width
                    spacing: 8
                    Rectangle { width: 4; height: 18; radius: 2; color: nw.farbe(modelData.wichtig); anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        width: parent.width - (nw.schmal ? 12 : 120)
                        text: modelData.titel; elide: Text.ElideRight
                        color: nw.text; font.pixelSize: 14; font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        visible: !nw.schmal
                        width: 100; horizontalAlignment: Text.AlignRight
                        text: (modelData.prognose ? "P " + modelData.prognose : "") + (modelData.vorher ? "   V " + modelData.vorher : "")
                        color: nw.blass; font.pixelSize: 11; font.family: nw.mono
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
            // Zeitstrahl: Wecker-Punkt bis News
            Item {
                visible: nw.naechste.length > 0 && !nw.laeuft && !nw.niedrig
                width: heldInhalt.width; height: 26
                readonly property double spanne: 60 * 60000
                readonly property double rest: nw.naechste.length > 0 ? nw.naechste[0].zeit - nw.jetzt : 0
                Rectangle { id: bahn; y: 6; width: parent.width; height: 4; radius: 2; color: "#26FFFFFF" }
                Rectangle {
                    y: 6; height: 4; radius: 2; color: nw.rot
                    width: bahn.width * Math.max(0, Math.min(1, 1 - parent.rest / parent.spanne))
                }
                Rectangle {
                    // Wecker-Markierung
                    visible: es.an === true
                    x: bahn.width * (1 - (es.minuten || 10) * 60000 / parent.spanne) - 1
                    y: 2; width: 2; height: 12; color: nw.text
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    y: 13; anchors.left: parent.left
                    text: "−60 Min."; color: nw.blass; font.pixelSize: 10
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    y: 13; anchors.right: parent.right
                    text: !es.an ? "Wecker aus" : (nw.schmal ? "🔔 " + nw.uhr(nw.weckzeit) + " Uhr"
                        : "🔔 " + nw.uhr(nw.weckzeit) + " Uhr (" + es.minuten + " Min. vorher" + (nw.d && nw.d.handy ? ", PC + Handy)" : ")"))
                    color: es.an ? nw.text : nw.blass; font.pixelSize: 10
                }
            }
        }
    }

    // ── Liste der Woche ──
    Flickable {
        id: liste
        visible: !nw.einstellen
        anchors { left: parent.left; right: parent.right; top: held.bottom; bottom: fuss.top; margins: 14; topMargin: 10; bottomMargin: 4 }
        contentHeight: spalte.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: spalte
            width: liste.width
            spacing: 0
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                visible: nw.ev.length === 0
                width: parent.width; topPadding: 20
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: nw.d === null ? "Lade …" : "Diese Woche keine passenden News.\n(Liste kommt alle 2 Stunden neu.)"
                color: nw.blass; font.pixelSize: 12
            }
            Repeater {
                model: nw.ev
                delegate: Column {
                    id: zeile
                    required property var modelData
                    required property int index
                    width: spalte.width
                    readonly property bool neuerTag: index === 0 || nw.tagKey(nw.ev[index - 1].zeit) !== nw.tagKey(modelData.zeit)
                    readonly property bool vorbei: modelData.zeit < nw.jetzt - 120000
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        visible: zeile.neuerTag
                        topPadding: index === 0 ? 2 : 12; bottomPadding: 4
                        text: nw.tagName(zeile.modelData.zeit)
                        color: nw.tagKey(zeile.modelData.zeit) === nw.tagKey(nw.jetzt) ? "#FFB3BA" : nw.blass
                        font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1.4
                    }
                    Rectangle {
                        width: parent.width; height: 38; radius: 9
                        opacity: zeile.vorbei ? 0.38 : 1
                        color: zeileMaus.containsMouse ? "#14FFFFFF" : "transparent"
                        MouseArea { id: zeileMaus; anchors.fill: parent; hoverEnabled: true }
                        Text {
                            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                            id: zeitText
                            x: 6; anchors.verticalCenter: parent.verticalCenter
                            text: nw.uhr(zeile.modelData.zeit)
                            color: nw.text; font.family: nw.mono; font.pixelSize: 13; font.weight: Font.DemiBold
                        }
                        Rectangle {
                            id: balken
                            anchors { left: zeitText.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                            width: 4; height: 20; radius: 2; color: nw.farbe(zeile.modelData.wichtig)
                        }
                        Column {
                            anchors { left: balken.right; leftMargin: 10; right: glocke.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                width: parent.width; elide: Text.ElideRight
                                text: (nw.es.waehrungen && nw.es.waehrungen.length > 1 ? zeile.modelData.waehrung + "  " : "") + zeile.modelData.titel
                                color: nw.text; font.pixelSize: 13
                                font.strikeout: false
                            }
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                visible: zeile.modelData.prognose !== "" || zeile.modelData.vorher !== ""
                                width: parent.width; elide: Text.ElideRight
                                text: nw.schmal ? "P " + (zeile.modelData.prognose || "–") + " · V " + (zeile.modelData.vorher || "–") : "Prognose " + (zeile.modelData.prognose || "–") + "   ·   Vorher " + (zeile.modelData.vorher || "–")
                                color: nw.blass; font.pixelSize: 10; font.family: nw.mono
                            }
                        }
                        Rectangle {
                            id: glocke
                            visible: !zeile.vorbei
                            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                            width: 28; height: 28; radius: 8
                            color: glockeMaus.containsMouse ? "#22FFFFFF" : "transparent"
                            Glocke {
                                anchors.centerIn: parent; width: 14; height: 14
                                an: !zeile.modelData.stumm && nw.es.an === true
                                farbe: an ? nw.rot : nw.blass
                            }
                            MouseArea {
                                id: glockeMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: nw.befehl("stumm " + zeile.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Einstellungen ──
    Flickable {
        id: einst
        visible: nw.einstellen
        anchors { left: parent.left; right: parent.right; top: kopf.bottom; bottom: fuss.top; margins: 16; topMargin: 14 }
        contentHeight: einstSpalte.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: einstSpalte
            width: einst.width
            spacing: 14

            component Zeile: Item {
                property string titel
                property string unter: ""
                default property alias inhalt: rechts.data
                width: einstSpalte.width; height: Math.max(32, links.implicitHeight)
                Column {
                    id: links
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - rechts.width - 8
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: titel; color: nw.text; font.pixelSize: 13; font.weight: Font.DemiBold; width: parent.width; wrapMode: Text.WordWrap }
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: unter !== ""; text: unter; color: nw.blass; font.pixelSize: 11; width: parent.width; wrapMode: Text.WordWrap }
                }
                Item {
                    id: rechts
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: childrenRect.width; height: childrenRect.height
                }
            }
            component Ueberschrift: Text {
                color: nw.blass; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1.4
                topPadding: 4
            }

            Ueberschrift { text: "WECKER" }
            Zeile {
                titel: "Wecker an"; unter: nw.d && nw.d.handy ? "Klingelt auf PC und Handy, Aus auf einem schaltet beide aus" : "Klingelt vor jeder News in der Liste"
                Schalter { an: nw.es.an === true; onKlick: nw.befehl("setze an " + (nw.es.an ? "0" : "1")) }
            }
            Zeile {
                titel: "Minuten vorher"
                Stepper { wert: nw.es.minuten || 10; min: 1; max: 120; einheit: "Min."; onNeu: w => nw.befehl("setze minuten " + w) }
            }
            Zeile {
                titel: "2. Erinnerung"; unter: "Noch einmal kurz davor"
                Stepper { wert: nw.es.zweite || 0; min: 0; max: 60; einheit: "Min."; nullText: "aus"; onNeu: w => nw.befehl("setze zweite " + w) }
            }

            Ueberschrift { text: "TON" }
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: [["wecker", "Wecker"], ["glocke", "Glocke"], ["telefon", "Telefon"], ["kurz", "Kurz"], ["aus", "Nur Meldung"]]
                    delegate: Chip {
                        required property var modelData
                        label: modelData[1]; aktiv: nw.es.ton === modelData[0]
                        onKlick: nw.befehl("setze ton " + modelData[0])
                    }
                }
            }
            Zeile {
                titel: "Lautstärke"
                Stepper { wert: nw.es.lautstaerke || 100; schritt: 10; min: 10; max: 100; einheit: "%"; onNeu: w => nw.befehl("setze lautstaerke " + w) }
            }
            Zeile {
                titel: "Wie oft"
                Stepper { wert: nw.es.wiederholen || 3; min: 1; max: 10; einheit: "×"; onNeu: w => nw.befehl("setze wiederholen " + w) }
            }
            Chip {
                label: "▶  Ton jetzt testen"; aktiv: true; akzent: nw.gruen
                onKlick: nw.befehl("test")
            }

            Ueberschrift { text: "WELCHE NEWS" }
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: [["High", "Rot · hoch"], ["Medium", "Orange · mittel"], ["Low", "Gelb · niedrig"]]
                    delegate: Chip {
                        required property var modelData
                        label: modelData[1]; akzent: nw.farbe(modelData[0])
                        aktiv: (nw.es.wichtigkeit || []).indexOf(modelData[0]) >= 0
                        onKlick: nw.befehl("setze wichtigkeit " + nw.umschalten(nw.es.wichtigkeit, modelData[0]))
                    }
                }
            }
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: ["USD", "EUR", "GBP", "JPY", "CAD", "AUD", "NZD", "CHF", "CNY"]
                    delegate: Chip {
                        required property string modelData
                        label: modelData; akzent: "#60A5FA"
                        aktiv: (nw.es.waehrungen || []).indexOf(modelData) >= 0
                        onKlick: nw.befehl("setze waehrungen " + nw.umschalten(nw.es.waehrungen, modelData))
                    }
                }
            }
            Chip {
                label: "⟳  Liste jetzt neu holen"; aktiv: true; akzent: "#60A5FA"
                onKlick: nw.befehl("holen")
            }
            Item { width: 1; height: 4 }
        }
    }
    function umschalten(liste, wert) {
        var l = (liste || []).slice();
        var i = l.indexOf(wert);
        if (i >= 0) { if (l.length > 1) l.splice(i, 1); } else l.push(wert);
        return l.join(",");
    }

    // ── Fuß ──
    Text {
        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
        id: fuss
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16; bottomMargin: 10 }
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: nw.d === null ? "" : (nw.d.fehler ? "⚠ " + nw.d.fehler
            : "Stand " + (nw.d.stand ? nw.uhr(nw.d.stand) + " Uhr" : "–") + "  ·  Zeiten in deiner Zeitzone  ·  inoffiziell")
        color: nw.d && nw.d.fehler ? nw.orange : nw.blass
        font.pixelSize: 10
    }
}
