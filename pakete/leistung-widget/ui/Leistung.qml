// PC Performance im Detail (im Stil von Wetter- und Temperatur-Widget):
//   CPU gesamt + Leistungs- (P) und Effizienzkerne (E) + Takt, jeder Kern als Säule,
//   die Programme mit der meisten CPU, Arbeitsspeicher + die größten Programme,
//   Grafik, Temperatur (je mit Balken und Kurve der letzten 10 Minuten),
//   Datenträger, Netz, Watt und Lüfter.
// Nur QtQuick, zeichnet nur neu, wenn neue Daten kommen (alle 5 Sekunden).
import QtQuick

Item {
    id: lw
    // Größer oder kleiner gezogen: die Hülle (main.qml) vergrößert alles gleichmäßig.
    property real zoom: 1
    implicitWidth: 360
    implicitHeight: 530

    property string json: ""
    signal oeffnen()

    property var d: null
    onJsonChanged: {
        if (json === "") { d = null; return; }
        try { d = JSON.parse(json); } catch (e) { }
    }
    readonly property bool frisch: d !== null && d.punkte && d.punkte.length > 0
        && (Date.now() / 1000 - d.punkte[d.punkte.length - 1][0]) < 30
    readonly property var l: frisch && d.leistung ? d.leistung : ({})

    readonly property color grund: "#E61B2230"
    readonly property color text: "#F2F4F8"
    readonly property color blass: "#A7B0C0"
    readonly property color linie: "#33FFFFFF"
    readonly property color pFarbe: "#60A5FA"
    readonly property color eFarbe: "#A78BFA"

    function stufe(p) {
        if (p === null || p === undefined) return blass;
        if (p < 50) return "#4ADE80";
        if (p < 80) return "#FACC15";
        return "#F87171";
    }
    function tempFarbe(t) {
        if (t === null || t === undefined) return blass;
        if (t < 70) return "#4ADE80";
        if (t < 85) return "#FACC15";
        if (t < (d && d.ab ? d.ab : 92)) return "#FB923C";
        return "#F87171";
    }
    function komma(x) { return String(x).replace(".", ","); }
    function zahl(x, e) { return x === null || x === undefined ? "–" : x + (e || ""); }
    function ghz(m) { return m ? (m / 1000).toFixed(1).replace(".", ",") + " GHz" : ""; }
    function rate(mb) {
        if (mb === null || mb === undefined) return "–";
        return mb >= 1 ? komma(mb.toFixed(1)) + " MB/s" : Math.round(mb * 1024) + " KB/s";
    }

    // ── Bausteine ──
    component Wertzeile: Item {
        id: z
        property string name
        property string gross
        property string klein
        property var wert: null
        property bool temp: false
        property int spalte: 2
        readonly property color farbe: temp ? lw.tempFarbe(wert) : lw.stufe(wert)
        width: parent ? parent.width : 0
        height: 46
        Text { renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: z.name; color: lw.blass; font.pixelSize: 12; y: 2 }
        Text { renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; x: 48; y: -3; text: z.gross; color: z.farbe; font.pixelSize: 18; font.bold: true }
        Text { renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; x: 0; y: 24; width: z.width * 0.6 - 8; text: z.klein; color: lw.blass; font.pixelSize: 10; elide: Text.ElideRight }
        Rectangle {
            x: 0; y: 40; width: z.width * 0.6 - 8; height: 4; radius: 2; color: "#22FFFFFF"
            Rectangle {
                width: z.wert === null || z.wert === undefined ? 0
                    : parent.width * Math.max(0, Math.min(1, z.temp ? (z.wert - 30) / 75 : z.wert / 100))
                height: parent.height; radius: 2; color: z.farbe
            }
        }
        Canvas {
            x: z.width * 0.6; y: 2; width: z.width * 0.4 * lw.zoom; height: 42 * lw.zoom
            scale: 1 / lw.zoom; transformOrigin: Item.TopLeft
            onWidthChanged: requestPaint()
            renderStrategy: Canvas.Cooperative
            property var punkte: lw.frisch ? lw.d.punkte : []
            onPunkteChanged: requestPaint()
            onPaint: {
                var c = getContext("2d");
                c.reset();
                c.scale(lw.zoom, lw.zoom);
                var p = punkte, i = z.spalte, w = width / lw.zoom, h = height / lw.zoom;
                c.fillStyle = "rgba(255,255,255,0.04)"; c.fillRect(0, 0, w, h);
                if (!p || p.length < 2) return;
                var ende = p[p.length - 1][0];
                function x(t) { return w - (ende - t) / 600 * w; }
                function y(v) { var a = z.temp ? (v - 30) / 75 : v / 100; return h - Math.max(0, Math.min(1, a)) * (h - 2) - 1; }
                c.beginPath();
                var erst = true, letzt = 0, anfang = 0;
                for (var k = 0; k < p.length; k++) {
                    var v = p[k][i];
                    if (v === null || v === undefined) continue;
                    if (erst) { c.moveTo(x(p[k][0]), y(v)); anfang = x(p[k][0]); erst = false; }
                    else c.lineTo(x(p[k][0]), y(v));
                    letzt = x(p[k][0]);
                }
                if (erst) return;
                c.strokeStyle = z.farbe; c.lineWidth = 1.5; c.stroke();
                c.lineTo(letzt, h); c.lineTo(anfang, h); c.closePath();
                c.globalAlpha = 0.18; c.fillStyle = z.farbe; c.fill();
            }
        }
    }
    // Liste "am meisten": Name, kleiner Balken, Wert
    component TopListe: Column {
        id: tl
        property var eintraege: []
        property real voll: 100       // Wert für vollen Balken
        property string einheit: " %"
        property bool gb: false
        width: parent ? parent.width : 0
        spacing: 1
        visible: eintraege && eintraege.length > 0
        Repeater {
            model: tl.eintraege
            delegate: Item {
                width: tl.width; height: 14
                Text { renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; width: tl.width * 0.6 - 8; text: modelData[0]; color: lw.text; font.pixelSize: 10; elide: Text.ElideRight; opacity: 0.85 }
                Rectangle {
                    x: tl.width * 0.6; y: 5; width: tl.width * 0.28; height: 4; radius: 2; color: "#18FFFFFF"
                    Rectangle { width: parent.width * Math.min(1, modelData[1] / tl.voll); height: 4; radius: 2; color: "#93C5FD" }
                }
                Text {
                    renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                    anchors.right: parent.right
                    text: (tl.gb || modelData[1] < 10 ? lw.komma(modelData[1]) : Math.round(modelData[1])) + (tl.gb ? " GB" : tl.einheit)
                    color: lw.blass; font.pixelSize: 10
                }
            }
        }
    }

    Rectangle { anchors.fill: parent; radius: 14; color: lw.grund; border.color: lw.linie }

    Column {
        id: inhalt
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 6
        Item {
            width: parent.width; height: 20
            Text { renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: "PC Performance"; color: lw.text; font.pixelSize: 15; font.bold: true }
            Text {
                renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: !lw.frisch ? "PC-Wächter läuft nicht" : maus.containsMouse ? "Klick: Systemmonitor" : "letzte 10 min"
                color: lw.blass; font.pixelSize: 10
            }
        }

        Wertzeile {
            name: "CPU"; spalte: 2; wert: lw.frisch ? lw.d.cpu : null
            gross: lw.zahl(lw.frisch ? lw.d.cpu : null, " %")
            klein: (lw.l.p !== null && lw.l.p !== undefined ? "P " + lw.l.p + " %  ·  E " + lw.l.e + " %" : "") + (lw.l.mhz ? "  ·  " + lw.ghz(lw.l.mhz) : "")
        }
        // jeder Kern als Säule: blau = Leistungskern (P), lila = Effizienzkern (E)
        Item {
            width: parent.width; height: 34
            visible: lw.l.jeKern !== undefined && lw.l.jeKern.length > 0
            Row {
                id: saeulen
                spacing: 2
                Repeater {
                    model: lw.l.jeKern || []
                    delegate: Rectangle {
                        width: Math.max(4, Math.min(24, (inhalt.width - 2 * (lw.l.jeKern.length - 1)) / lw.l.jeKern.length))
                        height: 24; radius: 2; color: "#26FFFFFF"
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: 2
                            height: Math.max(2, parent.height * modelData[1] / 100)
                            color: modelData[2] === "E" ? lw.eFarbe : lw.pFarbe
                            opacity: 0.5 + 0.5 * modelData[1] / 100
                        }
                    }
                }
            }
            Text {
                renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                anchors.top: saeulen.bottom; anchors.topMargin: 1
                textFormat: Text.StyledText
                text: (lw.l.jeKern && lw.l.jeKern.length ? "stärkster Kern " + Math.max.apply(null, lw.l.jeKern.map(function (k) { return k[1]; })) + " %  ·  " : "")
                    + (lw.l.pAnzahl ? "  <font color='" + lw.pFarbe + "'>■</font> P schnell  <font color='" + lw.eFarbe + "'>■</font> E sparsam" : "")
                color: lw.blass; font.pixelSize: 9
            }
        }
        TopListe { eintraege: lw.l.cpuTop || []; voll: Math.max(5, eintraege.length ? eintraege[0][1] : 5) }
        Text {
            renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
            visible: lw.frisch && lw.l.cpuTop !== undefined && lw.l.cpuTop.length === 0
            text: "Gerade rechnet kein Programm nennenswert."
            color: lw.blass; font.pixelSize: 10
        }

        Wertzeile {
            name: "RAM"; spalte: 5
            wert: lw.l.ram && lw.l.ramGesamt ? Math.round(100 * lw.l.ram / lw.l.ramGesamt) : null
            gross: lw.l.ram !== undefined ? lw.komma(lw.l.ram) + " GB" : "–"
            klein: lw.l.ramGesamt ? "von " + lw.l.ramGesamt + " GB" + (lw.l.swap > 0.1 ? "  ·  ausgelagert " + lw.komma(lw.l.swap) + " GB" : "") : ""
        }
        TopListe { eintraege: lw.l.ramTop || []; gb: true; voll: lw.l.ramGesamt ? lw.l.ramGesamt / 4 : 16 }

        Wertzeile {
            name: "GPU"; spalte: 6; wert: lw.l.gpu
            gross: lw.zahl(lw.l.gpu, " %")
            klein: lw.l.gpuMhz ? lw.l.gpuMhz + " von " + lw.l.gpuMhzMax + " MHz" : (lw.frisch && lw.l.gpu === null ? "nicht lesbar" : "")
        }
        Wertzeile {
            name: "Temp."; spalte: 1; temp: true; wert: lw.frisch ? lw.d.jetzt : null
            gross: lw.frisch && lw.d.jetzt !== null ? Math.round(lw.d.jetzt) + " °C" : "–"
            klein: lw.frisch && lw.d.update ? "NixOS-Update läuft" : ""
        }

        // Datenträger, Netz, Watt, Lüfter
        Grid {
            width: parent.width
            columns: 2; rowSpacing: 3; columnSpacing: 10
            Repeater {
                model: [
                    ["Festplatte", "↓ " + lw.rate(lw.l.leseMB) + "   ↑ " + lw.rate(lw.l.schreibMB)],
                    ["Netz", "↓ " + lw.rate(lw.l.netzRein) + "   ↑ " + lw.rate(lw.l.netzRaus)],
                    ["CPU-Strom", lw.l.watt !== null && lw.l.watt !== undefined ? lw.komma(lw.l.watt.toFixed(1)) + " Watt" : "–"],
                    ["Lüfter", lw.l.luefter ? lw.l.luefter + " U/min" : "zeigt der PC nicht"]
                ]
                delegate: Column {
                    width: (inhalt.width - 10) / 2
                    Text { renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: modelData[0]; color: lw.blass; font.pixelSize: 10 }
                    Text { renderType: (lw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: modelData[1]; color: lw.text; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width }
                }
            }
        }
    }

    MouseArea {
        id: maus
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: lw.oeffnen()
    }
}
