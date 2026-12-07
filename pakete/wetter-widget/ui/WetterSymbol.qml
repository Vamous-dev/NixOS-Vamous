// Gezeichnetes Wettersymbol (kein Bild, keine Schriftart nötig).
// art: sonne, mond, teils, teilsNacht, wolke, nebel, niesel, regen, schnee, gewitter
import QtQuick

Canvas {
    id: c
    property string art: "wolke"
    onArtChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        var x = getContext("2d");
        var s = Math.min(width, height);
        x.reset();
        x.lineCap = "round";
        function sonne(mx, my, r) {
            x.fillStyle = "#FFC83D"; x.strokeStyle = "#FFC83D"; x.lineWidth = Math.max(1.5, s * 0.045);
            x.beginPath(); x.arc(mx, my, r, 0, 2 * Math.PI); x.fill();
            for (var i = 0; i < 8; i++) {
                var w = i * Math.PI / 4;
                x.beginPath();
                x.moveTo(mx + Math.cos(w) * r * 1.35, my + Math.sin(w) * r * 1.35);
                x.lineTo(mx + Math.cos(w) * r * 1.75, my + Math.sin(w) * r * 1.75);
                x.stroke();
            }
        }
        function mond(mx, my, r) {
            x.fillStyle = "#D8DEE9";
            x.beginPath(); x.arc(mx, my, r, 0.35 * Math.PI, 1.65 * Math.PI); 
            x.arc(mx + r * 0.75, my, r * 0.95, 1.38 * Math.PI, 0.62 * Math.PI, true);
            x.closePath(); x.fill();
        }
        function wolke(mx, my, b, farbe) {
            x.fillStyle = farbe;
            var kreise = [[-0.22, 0, 0.20], [0.02, -0.13, 0.26], [0.27, 0.01, 0.19]];
            for (var k = 0; k < 3; k++) {
                x.beginPath(); x.arc(mx + b * kreise[k][0], my + b * kreise[k][1], b * kreise[k][2], 0, 2 * Math.PI); x.fill();
            }
            x.fillRect(mx - b * 0.22, my, b * 0.49, b * 0.20);
        }
        function tropfen(n, farbe, schraeg) {
            x.strokeStyle = farbe; x.lineWidth = Math.max(1.5, s * 0.05);
            for (var i = 0; i < n; i++) {
                var tx = s * (0.5 + (i - (n - 1) / 2) * 0.17);
                x.beginPath(); x.moveTo(tx + schraeg, s * 0.70); x.lineTo(tx - schraeg, s * 0.86); x.stroke();
            }
        }
        var hell = "#E5E9F0", grau = "#AEB6C4";
        if (art === "sonne") sonne(s * 0.5, s * 0.5, s * 0.21);
        else if (art === "mond") mond(s * 0.48, s * 0.5, s * 0.27);
        else if (art === "teils") { sonne(s * 0.36, s * 0.36, s * 0.15); wolke(s * 0.54, s * 0.60, s * 0.82, hell); }
        else if (art === "teilsNacht") { mond(s * 0.34, s * 0.36, s * 0.19); wolke(s * 0.54, s * 0.60, s * 0.82, hell); }
        else if (art === "wolke") wolke(s * 0.5, s * 0.52, s * 0.95, hell);
        else if (art === "nebel") {
            x.strokeStyle = grau; x.lineWidth = Math.max(2, s * 0.07);
            for (var i = 0; i < 4; i++) {
                x.beginPath(); x.moveTo(s * (0.18 + (i % 2) * 0.08), s * (0.30 + i * 0.14)); x.lineTo(s * (0.76 + (i % 2) * 0.08), s * (0.30 + i * 0.14)); x.stroke();
            }
        }
        else if (art === "niesel") { wolke(s * 0.5, s * 0.42, s * 0.90, hell); tropfen(2, "#6CB4EE", s * 0.015); }
        else if (art === "regen") { wolke(s * 0.5, s * 0.42, s * 0.90, grau); tropfen(3, "#4FA3F0", s * 0.03); }
        else if (art === "schnee") {
            wolke(s * 0.5, s * 0.42, s * 0.90, hell);
            x.fillStyle = "#FFFFFF";
            for (var j = 0; j < 3; j++) { x.beginPath(); x.arc(s * (0.33 + j * 0.17), s * (0.76 + (j % 2) * 0.07), s * 0.04, 0, 2 * Math.PI); x.fill(); }
        }
        else if (art === "gewitter") {
            wolke(s * 0.5, s * 0.40, s * 0.90, grau);
            x.fillStyle = "#FFC83D";
            x.beginPath();
            x.moveTo(s * 0.54, s * 0.56); x.lineTo(s * 0.38, s * 0.78); x.lineTo(s * 0.49, s * 0.78);
            x.lineTo(s * 0.43, s * 0.96); x.lineTo(s * 0.64, s * 0.70); x.lineTo(s * 0.52, s * 0.70);
            x.closePath(); x.fill();
        }
    }
}
