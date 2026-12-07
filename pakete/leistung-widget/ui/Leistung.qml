// PC-Leistung auf einen Blick (im Stil von Wetter- und Temperatur-Widget):
// CPU mit Leistungs- (P) und Effizienzkernen (E), Arbeitsspeicher, Grafik und
// Temperatur, je mit Balken und kleiner Kurve der letzten 10 Minuten.
// Nur QtQuick, zeichnet nur neu, wenn neue Daten kommen (alle 5 Sekunden).
import QtQuick

Item {
    id: lw
    implicitWidth: 320
    implicitHeight: 250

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

    function stufe(p) {   // Farbe nach Auslastung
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
    function zahl(x, e) { return x === null || x === undefined ? "–" : x + (e || ""); }
    function ghz(m) { return m ? (m / 1000).toFixed(1).replace(".", ",") + " GHz" : ""; }

    readonly property var zeilen: [
        { name: "CPU", spalte: 2, wert: frisch ? d.cpu : null, max: 100,
          gross: zahl(frisch ? d.cpu : null, " %"),
          klein: (l.p !== null && l.p !== undefined ? "P " + l.p + " %  ·  E " + l.e + " %" : "") + (l.mhz ? "  ·  " + ghz(l.mhz) : "") },
        { name: "RAM", spalte: 5, wert: l.ram && l.ramGesamt ? Math.round(100 * l.ram / l.ramGesamt) : null, max: 100,
          gross: l.ram !== undefined ? String(l.ram).replace(".", ",") + " GB" : "–",
          klein: l.ramGesamt ? "von " + l.ramGesamt + " GB" + (l.swap > 0.1 ? "  ·  ausgelagert " + String(l.swap).replace(".", ",") + " GB" : "") : "" },
        { name: "GPU", spalte: 6, wert: l.gpu, max: 100,
          gross: zahl(l.gpu, " %"),
          klein: l.gpuMhz ? l.gpuMhz + " von " + l.gpuMhzMax + " MHz" : (l.gpu === undefined ? "nicht lesbar" : "") },
        { name: "Temp.", spalte: 1, wert: frisch ? d.jetzt : null, max: 105, temp: true,
          gross: frisch && d.jetzt !== null ? Math.round(d.jetzt) + " °C" : "–",
          klein: frisch && d.update ? "NixOS-Update läuft" : "" }
    ]

    Rectangle { anchors.fill: parent; radius: 14; color: lw.grund; border.color: lw.linie }

    Column {
        anchors { fill: parent; margins: 14 }
        spacing: 6
        Item {
            width: parent.width; height: 20
            Text { text: "PC-Leistung"; color: lw.text; font.pixelSize: 15; font.bold: true }
            Text {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: !lw.frisch ? "PC-Wächter läuft nicht" : maus.containsMouse ? "Klick: Systemmonitor" : "letzte 10 min"
                color: lw.blass; font.pixelSize: 10
            }
        }
        Repeater {
            model: lw.zeilen
            delegate: Item {
                width: parent.width
                height: 46
                readonly property color farbe: modelData.temp ? lw.tempFarbe(modelData.wert) : lw.stufe(modelData.wert)
                Text { id: n; text: modelData.name; color: lw.blass; font.pixelSize: 12; width: 44; y: 2 }
                Text { x: 48; y: -3; text: modelData.gross; color: farbe; font.pixelSize: 18; font.bold: true }
                Text {
                    x: 0; y: 24; width: parent.width * 0.6 - 8
                    text: modelData.klein; color: lw.blass; font.pixelSize: 10; elide: Text.ElideRight
                }
                // Balken
                Rectangle {
                    x: 0; y: 40; width: parent.width * 0.6 - 8; height: 4; radius: 2; color: "#22FFFFFF"
                    Rectangle {
                        width: modelData.wert === null || modelData.wert === undefined ? 0
                            : parent.width * Math.max(0, Math.min(1, (modelData.temp ? (modelData.wert - 30) / 75 : modelData.wert / 100)))
                        height: parent.height; radius: 2; color: farbe
                    }
                }
                // kleine Kurve
                Canvas {
                    x: parent.width * 0.6; y: 2; width: parent.width * 0.4; height: 42
                    renderStrategy: Canvas.Cooperative
                    property var punkte: lw.frisch ? lw.d.punkte : []
                    onPunkteChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d");
                        c.reset();
                        var p = punkte, i = modelData.spalte, w = width, h = height;
                        c.fillStyle = "rgba(255,255,255,0.04)"; c.fillRect(0, 0, w, h);
                        if (!p || p.length < 2) return;
                        var ende = p[p.length - 1][0];
                        function x(z) { return w - (ende - z) / 600 * w; }
                        function y(v) {
                            var a = modelData.temp ? (v - 30) / 75 : v / 100;
                            return h - Math.max(0, Math.min(1, a)) * (h - 2) - 1;
                        }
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
                        c.strokeStyle = farbe; c.lineWidth = 1.5; c.stroke();
                        c.lineTo(letzt, h); c.lineTo(anfang, h); c.closePath();
                        c.globalAlpha = 0.18; c.fillStyle = farbe; c.fill();
                    }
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
