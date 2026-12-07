// PC Performance – das Fenster, das das Dock-Symbol aufklappt.
// Umfang wie die Übersicht des KDE-Systemmonitors, nur kompakter:
//   Ringe für CPU (mit Leistungs-/Effizienzkernen und jedem Kern), Grafik, Arbeitsspeicher, Auslagerung
//   Karten für Datenträger, Netz und Temperatur (mit Kurve der letzten 10 Minuten)
//   Programm-Tabelle mit CPU, Speicher, Lesen, Schreiben (Spaltenkopf anklicken = sortieren)
// Misst NICHT selbst: der PC-Wächter schreibt alle 5 s eine kleine Datei. Die Programm-Tabelle
// rechnet er nur, solange dieses Fenster offen ist.
import QtQuick
import QtQuick.Window

Item {
    id: pf
    implicitWidth: 780
    implicitHeight: 640

    property string json: ""
    property real zoom: 1
    signal systemmonitor()

    property var d: null
    onJsonChanged: {
        if (json === "") { d = null; return; }
        try { d = JSON.parse(json); } catch (e) { }
    }
    readonly property bool frisch: d !== null && d.punkte && d.punkte.length > 0
        && (Date.now() / 1000 - d.punkte[d.punkte.length - 1][0]) < 30
    readonly property var l: frisch && d.leistung ? d.leistung : ({})
    readonly property int textArt: (zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering

    // Farben
    readonly property color text: "#EEF2FA"
    readonly property color blass: "#8E9AB3"
    readonly property color karte: "#B3141B2A"
    readonly property color rand: "#22FFFFFF"
    readonly property color cyan: "#22D3EE"
    readonly property color blau: "#60A5FA"
    readonly property color lila: "#A78BFA"
    readonly property color gruen: "#4ADE80"
    readonly property color gelb: "#FACC15"
    readonly property color orange: "#FB923C"
    readonly property color rot: "#F87171"

    function stufe(p) { return p === null || p === undefined ? blass : p < 50 ? gruen : p < 80 ? gelb : rot; }
    function tempFarbe(t) { return t === null || t === undefined ? blass : t < 70 ? gruen : t < 85 ? gelb : t < (d && d.ab ? d.ab : 92) ? orange : rot; }
    function komma(x) { return String(x).replace(".", ","); }
    function rate(mb) {
        if (mb === null || mb === undefined) return "–";
        return mb >= 1 ? komma(mb.toFixed(1)) + " MB/s" : Math.round(mb * 1024) + " KB/s";
    }
    function speicher(mb) { return mb >= 1024 ? komma((mb / 1024).toFixed(1)) + " GB" : Math.round(mb) + " MB"; }

    // ── Bausteine ─────────────────────────────────────────────
    component Karte: Rectangle {
        radius: 14; color: pf.karte; border.color: pf.rand
    }
    component Ring: Item {
        id: ring
        property string titel
        property var wert: null          // 0–100
        property string mitte
        property string unten
        property color farbe: pf.stufe(wert)
        width: 170; height: 150
        clip: false
        Text { renderType: pf.textArt; anchors.horizontalCenter: parent.horizontalCenter; text: ring.titel; color: pf.blass; font.pixelSize: 12; font.letterSpacing: 1 }
        Canvas {
            id: bogen
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8; width: 128; height: 128
            renderStrategy: Canvas.Cooperative
            property var w: ring.wert
            onWChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset();
                var r = 44, mx = width / 2, my = height / 2;
                var start = Math.PI * 0.75, voll = Math.PI * 1.5;
                c.lineCap = "round"; c.lineWidth = 9;
                c.strokeStyle = "rgba(255,255,255,0.08)";
                c.beginPath(); c.arc(mx, my, r, start, start + voll); c.stroke();
                if (ring.wert === null || ring.wert === undefined) return;
                var a = Math.max(0.01, Math.min(1, ring.wert / 100));
                c.shadowColor = Qt.rgba(ring.farbe.r, ring.farbe.g, ring.farbe.b, 0.6); c.shadowBlur = 10;
                c.strokeStyle = ring.farbe;
                c.beginPath(); c.arc(mx, my, r, start, start + voll * a); c.stroke();
            }
        }
        Text {
            renderType: pf.textArt
            anchors.centerIn: bogen; anchors.verticalCenterOffset: -2
            text: ring.mitte; color: pf.text; font.pixelSize: 22; font.bold: true
        }
        Text {
            renderType: pf.textArt
            anchors.horizontalCenter: parent.horizontalCenter; y: 124; width: parent.width
            horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: ring.unten; color: pf.blass; font.pixelSize: 10; textFormat: Text.StyledText
        }
    }
    component Kurve: Canvas {
        id: kv
        property int spalte: 1
        property color farbe: pf.cyan
        property real maxWert: 0          // 0 = selbst bestimmen
        property real minWert: 0
        renderStrategy: Canvas.Cooperative
        property var punkte: pf.frisch ? pf.d.punkte : []
        onPunkteChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            var p = punkte, w = width, h = height;
            if (!p || p.length < 2) return;
            var oben = maxWert;
            if (!oben) { oben = 0.05; for (var j = 0; j < p.length; j++) if ((p[j][spalte] || 0) > oben) oben = p[j][spalte]; }
            var ende = p[p.length - 1][0];
            function x(z) { return w - (ende - z) / 600 * w; }
            function y(v) { return h - Math.max(0, Math.min(1, (v - minWert) / (oben - minWert))) * (h - 3) - 1; }
            var g = c.createLinearGradient(0, 0, 0, h);
            g.addColorStop(0, Qt.rgba(kv.farbe.r, kv.farbe.g, kv.farbe.b, 0.35));
            g.addColorStop(1, Qt.rgba(kv.farbe.r, kv.farbe.g, kv.farbe.b, 0.0));
            c.beginPath();
            var erst = true, a = 0, b = 0;
            for (var k = 0; k < p.length; k++) {
                var v = p[k][spalte];
                if (v === null || v === undefined) continue;
                if (erst) { c.moveTo(x(p[k][0]), y(v)); a = x(p[k][0]); erst = false; } else c.lineTo(x(p[k][0]), y(v));
                b = x(p[k][0]);
            }
            if (erst) return;
            c.strokeStyle = kv.farbe; c.lineWidth = 1.6; c.stroke();
            c.lineTo(b, h); c.lineTo(a, h); c.closePath(); c.fillStyle = g; c.fill();
        }
    }

    // ── Hintergrund ───────────────────────────────────────────
    Rectangle {
        anchors.fill: parent; radius: 18; border.color: pf.rand
        gradient: Gradient {
            GradientStop { position: 0; color: "#F00E1320" }
            GradientStop { position: 1; color: "#F0171D30" }
        }
    }

    Column {
        anchors { fill: parent; margins: 16 }
        spacing: 12

        // Kopfzeile: Titel + Chips
        Item {
            width: parent.width; height: 28
            Text { renderType: pf.textArt; text: "PC Performance"; color: pf.text; font.pixelSize: 18; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            Row {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Repeater {
                    model: [
                        { t: pf.frisch && pf.d.jetzt !== null ? Math.round(pf.d.jetzt) + " °C" : "– °C", f: pf.tempFarbe(pf.frisch ? pf.d.jetzt : null) },
                        { t: pf.l.watt !== null && pf.l.watt !== undefined ? pf.komma(pf.l.watt.toFixed(1)) + " W" : "– W", f: pf.cyan },
                        { t: pf.l.luefter ? pf.l.luefter + " U/min" : "Lüfter –", f: pf.blass },
                        { t: pf.l.mhz ? pf.komma((pf.l.mhz / 1000).toFixed(1)) + " GHz" : "– GHz", f: pf.blau }
                    ]
                    delegate: Rectangle {
                        height: 24; radius: 12; width: chip.implicitWidth + 20
                        color: "#14FFFFFF"; border.color: Qt.rgba(modelData.f.r, modelData.f.g, modelData.f.b, 0.5)
                        Text { id: chip; renderType: pf.textArt; anchors.centerIn: parent; text: modelData.t; color: modelData.f; font.pixelSize: 11; font.bold: true }
                    }
                }
                Rectangle {
                    height: 24; radius: 12; width: knopf.implicitWidth + 20
                    color: knopfMaus.containsMouse ? "#2A60A5FA" : "#14FFFFFF"; border.color: "#5560A5FA"
                    Text { id: knopf; renderType: pf.textArt; anchors.centerIn: parent; text: "Systemmonitor ↗"; color: pf.blau; font.pixelSize: 11 }
                    MouseArea { id: knopfMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pf.systemmonitor() }
                }
            }
        }

        // Ringe
        Karte {
            width: parent.width; height: 196
            Row {
                anchors.centerIn: parent
                spacing: 8
                Column {
                    spacing: 2
                    Ring {
                        titel: "PROZESSOR"; wert: pf.frisch ? pf.d.cpu : null
                        mitte: pf.frisch ? pf.d.cpu + " %" : "–"
                        unten: pf.l.p !== null && pf.l.p !== undefined
                            ? "<font color='" + pf.blau + "'>P " + pf.l.p + " %</font>  ·  <font color='" + pf.lila + "'>E " + pf.l.e + " %</font>" : ""
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 2
                        Repeater {
                            model: pf.l.jeKern || []
                            delegate: Rectangle {
                                width: Math.max(3, Math.min(8, 150 / Math.max(1, pf.l.jeKern.length) - 2)); height: 20; radius: 2; color: "#1AFFFFFF"
                                Rectangle {
                                    anchors.bottom: parent.bottom; width: parent.width; radius: 2
                                    height: Math.max(2, parent.height * modelData[1] / 100)
                                    color: modelData[2] === "E" ? pf.lila : pf.blau
                                }
                            }
                        }
                    }
                }
                Ring {
                    titel: "GRAFIK"; wert: pf.l.gpu === undefined ? null : pf.l.gpu
                    mitte: pf.l.gpu !== null && pf.l.gpu !== undefined ? pf.l.gpu + " %" : "–"
                    unten: pf.l.gpuMhz ? pf.l.gpuMhz + " von " + pf.l.gpuMhzMax + " MHz" : ""
                }
                Ring {
                    titel: "ARBEITSSPEICHER"; wert: pf.l.ram && pf.l.ramGesamt ? 100 * pf.l.ram / pf.l.ramGesamt : null
                    farbe: pf.cyan
                    mitte: pf.l.ram !== undefined ? pf.komma(pf.l.ram) + " GB" : "–"
                    unten: pf.l.ramGesamt ? "von " + pf.l.ramGesamt + " GB" : ""
                }
                Ring {
                    titel: "AUSLAGERUNG"; wert: pf.l.swap !== undefined ? Math.min(100, 100 * pf.l.swap / Math.max(1, pf.l.ramGesamt || 1)) : null
                    farbe: pf.lila
                    mitte: pf.l.swap !== undefined ? (pf.l.swap < 0.1 ? "0 GB" : pf.komma(pf.l.swap) + " GB") : "–"
                    unten: "auf die SSD ausgelagert"
                }
            }
        }

        // Datenträger, Netz, Temperatur
        Row {
            width: parent.width; height: 118
            spacing: 12
            Karte {
                width: (parent.width - 24) / 3; height: parent.height
                Column {
                    anchors { fill: parent; margins: 12 }
                    spacing: 4
                    Text { renderType: pf.textArt; text: "DATENTRÄGER"; color: pf.blass; font.pixelSize: 11; font.letterSpacing: 1 }
                    Text { renderType: pf.textArt; text: "↓ " + pf.rate(pf.l.leseMB) + "   ↑ " + pf.rate(pf.l.schreibMB); color: pf.text; font.pixelSize: 13; font.bold: true }
                    Repeater {
                        model: pf.l.platten || []
                        delegate: Column {
                            width: parent.width
                            Item {
                                width: parent.width; height: 13
                                Text { renderType: pf.textArt; text: modelData[0]; color: pf.blass; font.pixelSize: 10 }
                                Text { renderType: pf.textArt; anchors.right: parent.right; text: modelData[1] + " / " + modelData[2] + " GB"; color: pf.blass; font.pixelSize: 10 }
                            }
                            Rectangle {
                                width: parent.width; height: 4; radius: 2; color: "#1AFFFFFF"
                                Rectangle { width: parent.width * Math.min(1, modelData[1] / Math.max(1, modelData[2])); height: 4; radius: 2; color: modelData[1] / modelData[2] > 0.9 ? pf.rot : pf.orange }
                            }
                        }
                    }
                    Kurve { width: parent.width; height: 22; spalte: 8; farbe: pf.orange; visible: !(pf.l.platten && pf.l.platten.length > 1) }
                }
            }
            Karte {
                width: (parent.width - 24) / 3; height: parent.height
                Column {
                    anchors { fill: parent; margins: 12 }
                    spacing: 4
                    Text { renderType: pf.textArt; text: "NETZ"; color: pf.blass; font.pixelSize: 11; font.letterSpacing: 1 }
                    Text { renderType: pf.textArt; text: "↓ " + pf.rate(pf.l.netzRein) + "   ↑ " + pf.rate(pf.l.netzRaus); color: pf.text; font.pixelSize: 13; font.bold: true }
                    Kurve { width: parent.width; height: 52; spalte: 7; farbe: pf.blau }
                }
            }
            Karte {
                width: (parent.width - 24) / 3; height: parent.height
                Column {
                    anchors { fill: parent; margins: 12 }
                    spacing: 4
                    Text { renderType: pf.textArt; text: "TEMPERATUR"; color: pf.blass; font.pixelSize: 11; font.letterSpacing: 1 }
                    Text {
                        renderType: pf.textArt
                        text: pf.frisch && pf.d.jetzt !== null ? Math.round(pf.d.jetzt) + " °C" + (pf.d.update ? "  · Update läuft" : "") : "–"
                        color: pf.tempFarbe(pf.frisch ? pf.d.jetzt : null); font.pixelSize: 13; font.bold: true
                    }
                    Kurve { width: parent.width; height: 52; spalte: 1; farbe: pf.tempFarbe(pf.frisch ? pf.d.jetzt : null); minWert: 30; maxWert: 105 }
                }
            }
        }

        // Programme
        Karte {
            id: tabelle
            width: parent.width; height: parent.height - y
            property int sortSpalte: 2       // 1 CPU, 2 Speicher, 3 Lesen, 4 Schreiben
            readonly property var zeilen: {
                var z = (pf.l.programme || []).slice();
                var s = sortSpalte;
                z.sort(function (a, b) { return s === 0 ? a[0].localeCompare(b[0]) : b[s] - a[s]; });
                return z;
            }
            readonly property var spalten: [ { t: "Programm", b: 0.44 }, { t: "CPU", b: 0.12 }, { t: "Speicher", b: 0.16 }, { t: "Lesen", b: 0.14 }, { t: "Schreiben", b: 0.14 } ]
            Column {
                anchors { fill: parent; margins: 12 }
                spacing: 2
                Row {
                    width: parent.width; height: 20
                    Repeater {
                        model: tabelle.spalten
                        delegate: Item {
                            width: parent.width * modelData.b; height: 20
                            Text {
                                renderType: pf.textArt
                                anchors.right: index === 0 ? undefined : parent.right
                                text: modelData.t + (tabelle.sortSpalte === index ? (index === 0 ? " ▲" : " ▼") : "")
                                color: tabelle.sortSpalte === index ? pf.text : pf.blass; font.pixelSize: 11; font.bold: tabelle.sortSpalte === index
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tabelle.sortSpalte = index }
                        }
                    }
                }
                Rectangle { width: parent.width; height: 1; color: pf.rand }
                ListView {
                    width: parent.width; height: parent.height - 24
                    clip: true; interactive: contentHeight > height
                    model: tabelle.zeilen
                    delegate: Rectangle {
                        width: ListView.view.width; height: 22; radius: 4
                        color: index % 2 ? "transparent" : "#08FFFFFF"
                        readonly property var zeile: modelData
                        Row {
                            anchors.fill: parent
                            Text { renderType: pf.textArt; width: parent.width * 0.44; text: zeile[0]; color: pf.text; font.pixelSize: 12; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; leftPadding: 4 }
                            Text { renderType: pf.textArt; width: parent.width * 0.12; horizontalAlignment: Text.AlignRight; text: zeile[1] >= 0.1 ? pf.komma(zeile[1]) + " %" : "–"; color: zeile[1] >= 10 ? pf.gelb : pf.text; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            Text { renderType: pf.textArt; width: parent.width * 0.16; horizontalAlignment: Text.AlignRight; text: pf.speicher(zeile[2]); color: pf.cyan; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            Text { renderType: pf.textArt; width: parent.width * 0.14; horizontalAlignment: Text.AlignRight; text: zeile[3] >= 0.01 ? pf.rate(zeile[3]) : ""; color: pf.text; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            Text { renderType: pf.textArt; width: parent.width * 0.14; horizontalAlignment: Text.AlignRight; text: zeile[4] >= 0.01 ? pf.rate(zeile[4]) : ""; color: pf.text; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter; rightPadding: 4 }
                        }
                    }
                    Text {
                        visible: parent.count === 0
                        anchors.centerIn: parent
                        text: pf.frisch ? "Programme werden gemessen …" : "PC-Wächter läuft nicht"
                        color: pf.blass; font.pixelSize: 12
                    }
                }
            }
        }
    }
}
