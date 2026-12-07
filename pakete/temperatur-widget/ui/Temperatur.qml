// CPU-Temperatur mit Kurve der letzten 10 Minuten (im Stil des Wetter-Widgets).
// Nur QtQuick. Zeichnet nur neu, wenn neue Daten kommen (alle 5 Sekunden).
// Farben: grün unter 70 °C, gelb bis 85, orange bis zur Warnschwelle, dann rot.
import QtQuick

Item {
    id: tw
    // Größer oder kleiner gezogen: die Hülle (main.qml) vergrößert alles gleichmäßig.
    property real zoom: 1
    implicitWidth: 320
    implicitHeight: 210

    property string json: ""
    property int berichtStand: 0
    signal berichtAnfordern()

    property var d: null
    onJsonChanged: {
        if (json === "") { d = null; return; }
        try { d = JSON.parse(json); } catch (e) { return; }
        kurve.requestPaint();
    }
    // Daten älter als 30 s = Wächter läuft nicht
    readonly property bool frisch: d !== null && d.punkte && d.punkte.length > 0
        && (Date.now() / 1000 - d.punkte[d.punkte.length - 1][0]) < 30
    readonly property var jetzt: frisch && d.jetzt !== null ? Math.round(d.jetzt) : null
    readonly property real ab: d && d.ab ? d.ab : 92

    readonly property color grund: "#E61B2230"
    readonly property color text: "#F2F4F8"
    readonly property color blass: "#A7B0C0"
    readonly property color linie: "#33FFFFFF"

    function farbe(t) {
        if (t === null || t === undefined) return blass;
        if (t < 70) return "#4ADE80";
        if (t < 85) return "#FACC15";
        if (t < ab) return "#FB923C";
        return "#F87171";
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: tw.grund
        border.color: tw.linie
    }

    Column {
        id: kopf
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 2
        Item {
            width: parent.width; height: gross.height
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { renderType: (tw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: "CPU-Temperatur"; color: tw.text; font.pixelSize: 15; font.bold: true }
                Text {
                    renderType: (tw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                    text: !tw.frisch ? "PC-Wächter läuft nicht"
                        : tw.d.update ? "NixOS-Update läuft – Hitze normal"
                        : "CPU-Last " + tw.d.cpu + " %"
                    color: tw.d && tw.d.update ? "#67E8F9" : tw.blass; font.pixelSize: 12
                }
            }
            Text {
                renderType: (tw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                id: gross
                anchors.right: parent.right
                text: tw.jetzt === null ? "–" : tw.jetzt + "°"
                color: tw.farbe(tw.jetzt)
                font.pixelSize: 40; font.weight: Font.Light
            }
        }
        Text {
            renderType: (tw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
            width: parent.width
            visible: tw.frisch && tw.d.top !== ""
            text: tw.frisch ? "Am meisten: " + tw.d.top : ""
            color: tw.blass; font.pixelSize: 11; elide: Text.ElideRight
        }
    }

    Item {
        anchors { left: parent.left; right: parent.right; top: kopf.bottom; bottom: fuss.top; margins: 14; topMargin: 6; bottomMargin: 4 }
    Canvas {
        id: kurve
        // in echter Pixelgröße gezeichnet, damit die Kurve auch vergrößert scharf bleibt
        width: parent.width * tw.zoom; height: parent.height * tw.zoom
        scale: 1 / tw.zoom; transformOrigin: Item.TopLeft
        renderStrategy: Canvas.Cooperative
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            c.scale(tw.zoom, tw.zoom);
            var w = width / tw.zoom, h = height / tw.zoom, unten = 30, oben = 105;
            function y(t) { return h - (Math.max(unten, Math.min(oben, t)) - unten) / (oben - unten) * h; }
            // Hilfslinien 50 / 70 / 90
            c.font = "10px sans-serif";
            [50, 70, 90].forEach(function (g) {
                c.strokeStyle = "rgba(255,255,255,0.08)"; c.lineWidth = 1;
                c.beginPath(); c.moveTo(0, y(g)); c.lineTo(w, y(g)); c.stroke();
                c.fillStyle = "rgba(167,176,192,0.6)"; c.fillText(g + "°", 2, y(g) - 2);
            });
            // Warnschwelle
            c.strokeStyle = "rgba(248,113,113,0.55)"; c.setLineDash([4, 4]);
            c.beginPath(); c.moveTo(0, y(tw.ab)); c.lineTo(w, y(tw.ab)); c.stroke();
            c.setLineDash([]);
            if (!tw.d || !tw.d.punkte || tw.d.punkte.length < 2) return;
            var p = tw.d.punkte, ende = p[p.length - 1][0], spanne = 600;
            function x(z) { return w - (ende - z) / spanne * w; }
            // CPU-Last als blasse Fläche (0–100 % = ganze Höhe)
            c.fillStyle = "rgba(147,197,253,0.13)";
            c.beginPath(); c.moveTo(x(p[0][0]), h);
            for (var i = 0; i < p.length; i++) c.lineTo(x(p[i][0]), h - (p[i][2] || 0) / 100 * h);
            c.lineTo(x(ende), h); c.closePath(); c.fill();
            // Temperatur: Fläche mit Verlauf + Linie
            var g = c.createLinearGradient(0, y(oben), 0, h);
            g.addColorStop(0, "rgba(248,113,113,0.45)");
            g.addColorStop(0.35, "rgba(251,146,60,0.30)");
            g.addColorStop(1, "rgba(74,222,128,0.05)");
            c.fillStyle = g;
            c.beginPath();
            var erst = true, letztX = 0;
            for (var j = 0; j < p.length; j++) {
                if (p[j][1] === null) continue;
                if (erst) { c.moveTo(x(p[j][0]), h); erst = false; }
                c.lineTo(x(p[j][0]), y(p[j][1])); letztX = x(p[j][0]);
            }
            c.lineTo(letztX, h); c.closePath(); c.fill();
            c.lineWidth = 2; c.lineJoin = "round";
            for (var k = 1; k < p.length; k++) {
                if (p[k][1] === null || p[k - 1][1] === null) continue;
                c.strokeStyle = tw.farbe(p[k][1]);
                c.beginPath(); c.moveTo(x(p[k - 1][0]), y(p[k - 1][1])); c.lineTo(x(p[k][0]), y(p[k][1])); c.stroke();
            }
        }
    }
    }

    Item {
        id: fuss
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14; bottomMargin: 10 }
        height: 16
        Text { renderType: (tw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: "vor 10 min"; color: tw.blass; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
        Text {
            renderType: (tw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
            anchors.centerIn: parent
            text: tw.berichtStand === 1 ? "Bericht wird erstellt …"
                : tw.berichtStand === 2 ? "✓ Bericht kopiert – bei Claude einfügen"
                : tw.berichtStand === 3 ? "Bericht ging nicht – heat-report im Terminal"
                : maus.containsMouse ? "Klick: Bericht für Claude kopieren" : ""
            color: tw.berichtStand === 2 ? "#4ADE80" : tw.blass; font.pixelSize: 10
        }
        Text { renderType: (tw.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; anchors.right: parent.right; text: "jetzt"; color: tw.blass; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
    }

    MouseArea {
        id: maus
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tw.berichtAnfordern()
    }
}
