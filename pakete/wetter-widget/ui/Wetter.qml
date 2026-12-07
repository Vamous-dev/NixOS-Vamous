// Wetter-Widget ohne Ortsanzeige (zum Streamen geeignet).
// Zeigt: Symbol, Temperatur, gefühlt, Wind, Luftfeuchte und darunter umschaltbar
// "Heute" (Mittag, Nachmittag, Abend), "3 Tage" (je Mittag/Nachmittag/Abend) oder "7 Tage".
// Der Ort wird einmal im Widget eingerichtet, auf 0,1 Grad gerundet (etwa 10 km)
// gespeichert und danach nie wieder angezeigt. Daten: Open-Meteo, ohne Konto.
// Nur QtQuick. Eine Abfrage alle 30 Minuten, sonst läuft nichts.
import QtQuick

Item {
    id: wetter
    // Größer oder kleiner gezogen: die Hülle (main.qml) vergrößert alles gleichmäßig.
    property real zoom: 1
    implicitWidth: 320
    implicitHeight: 330

    property string lage: ""                 // "52.5,13.4" oder leer
    property string gespeicherteDaten: ""    // letzte Antwort (JSON)
    property bool automatisch: true          // false nur für Tests
    property int ansicht: 0                  // 0 Heute, 1 drei Tage, 2 sieben Tage
    signal ansichtAendern(int ansicht)
    signal lageAendern(string lage)
    signal datenSpeichern(string json)

    property var d: null                     // aktuelle Wetterdaten
    property string fehler: ""
    property bool einrichten: lage === ""
    property var treffer: []
    property string suchStatus: ""
    property int stundeJetzt: new Date().getHours()
    // Tageszeiten für "Heute" und "3 Tage": Name, Uhrzeit
    readonly property var zeiten: [ { name: "Mittag", kurz: "Mittag", h: 12 }, { name: "Nachmittag", kurz: "Nachm.", h: 16 }, { name: "Abend", kurz: "Abend", h: 20 } ]

    readonly property color grund: "#E61B2230"
    readonly property color text: "#F2F4F8"
    readonly property color blass: "#A7B0C0"
    readonly property color linie: "#33FFFFFF"

    Component.onCompleted: {
        if (gespeicherteDaten !== "") { try { d = JSON.parse(gespeicherteDaten); } catch (e) { } }
        if (automatisch && lage !== "") laden();
    }
    onLageChanged: if (automatisch && lage !== "") laden()

    Timer {
        interval: 30 * 60 * 1000
        running: wetter.automatisch && wetter.lage !== ""
        repeat: true
        onTriggered: { wetter.stundeJetzt = new Date().getHours(); wetter.laden(); }
    }
    Timer { id: nochmal; interval: 5 * 60 * 1000; onTriggered: wetter.laden() }

    function laden() {
        var teile = lage.split(",");
        if (teile.length !== 2) return;
        var url = "https://api.open-meteo.com/v1/forecast?latitude=" + teile[0] + "&longitude=" + teile[1]
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,wind_direction_10m,is_day"
            + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
            + "&timezone=auto&forecast_days=7";
        var x = new XMLHttpRequest();
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            if (x.status === 200) {
                try {
                    var neu = JSON.parse(x.responseText);
                    if (!neu.current || !neu.daily) throw "unvollständig";
                    // nur das Nötige behalten (ohne Koordinaten und Zeitzonen-Namen)
                    var klein = { current: neu.current, daily: neu.daily, stand: Date.now() };
                    if (neu.hourly && neu.hourly.time) {
                        // Stunden nur für 3 Tage behalten (hält die gespeicherten Daten klein)
                        klein.hourly = {};
                        ["temperature_2m", "weather_code", "precipitation_probability", "is_day"].forEach(function (k) {
                            if (neu.hourly[k]) klein.hourly[k] = neu.hourly[k].slice(0, 72);
                        });
                    }
                    wetter.stundeJetzt = new Date().getHours();
                    wetter.d = klein;
                    wetter.fehler = "";
                    wetter.datenSpeichern(JSON.stringify(klein));
                    return;
                } catch (e) { }
            }
            wetter.fehler = "keine Verbindung";
            nochmal.restart();
        };
        x.open("GET", url);
        x.send();
    }

    function suchen(name) {
        name = name.trim();
        if (name === "") return;
        suchStatus = "suche …";
        treffer = [];
        var x = new XMLHttpRequest();
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            try {
                var r = JSON.parse(x.responseText).results || [];
                wetter.treffer = r;
                wetter.suchStatus = r.length === 0 ? "nichts gefunden" : "";
            } catch (e) { wetter.suchStatus = "keine Verbindung"; }
        };
        x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=5&language=de&format=json&name=" + encodeURIComponent(name));
        x.send();
    }
    function ortNehmen(t) {
        var l = (Math.round(t.latitude * 10) / 10) + "," + (Math.round(t.longitude * 10) / 10);
        treffer = []; suchStatus = "";
        einrichten = false;
        lageAendern(l);
        lage = l;
    }

    // Wetter-Code (WMO) → Symbol und Text
    function art(code, tag) {
        if (code === 0 || code === 1) return tag ? "sonne" : "mond";
        if (code === 2) return tag ? "teils" : "teilsNacht";
        if (code === 3) return "wolke";
        if (code === 45 || code === 48) return "nebel";
        if (code >= 51 && code <= 57) return "niesel";
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return "regen";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "schnee";
        if (code >= 95) return "gewitter";
        return "wolke";
    }
    function beschreibung(code) {
        var t = { 0: "Klar", 1: "Überwiegend klar", 2: "Teils bewölkt", 3: "Bedeckt", 45: "Nebel", 48: "Reifnebel",
            51: "Leichter Niesel", 53: "Niesel", 55: "Starker Niesel", 56: "Gefrierender Niesel", 57: "Gefrierender Niesel",
            61: "Leichter Regen", 63: "Regen", 65: "Starker Regen", 66: "Gefrierender Regen", 67: "Gefrierender Regen",
            71: "Leichter Schnee", 73: "Schnee", 75: "Starker Schnee", 77: "Schneegriesel",
            80: "Leichte Schauer", 81: "Schauer", 82: "Starke Schauer", 85: "Schneeschauer", 86: "Starke Schneeschauer",
            95: "Gewitter", 96: "Gewitter mit Hagel", 99: "Gewitter mit Hagel" };
        return t[code] || "Wetter";
    }
    // Wetter zu einer Uhrzeit: tag 0 = heute, 1 = morgen, 2 = übermorgen
    function stunde(tag, h) {
        if (!d || !d.hourly || !d.hourly.temperature_2m) return null;
        var i = tag * 24 + h;
        if (i >= d.hourly.temperature_2m.length || d.hourly.temperature_2m[i] === null) return null;
        return { t: d.hourly.temperature_2m[i], c: d.hourly.weather_code[i],
            p: d.hourly.precipitation_probability ? d.hourly.precipitation_probability[i] : null,
            hell: d.hourly.is_day ? d.hourly.is_day[i] !== 0 : (h >= 7 && h < 19) };
    }
    // "Heute" zeigt ab 21 Uhr schon morgen
    readonly property int heuteTag: stundeJetzt >= 21 ? 1 : 0
    function tagName(i) {
        if (i === 0) return "Heute";
        if (i === 1) return "Morgen";
        return d && d.daily.time[i] ? wochentag(d.daily.time[i], i) : "";
    }
    function richtung(grad) { return ["N", "NO", "O", "SO", "S", "SW", "W", "NW"][Math.round(grad / 45) % 8]; }
    function rund(x) { var r = Math.round(x); return (r < 0 ? "−" + (-r) : String(r === 0 ? 0 : r)) + "°"; }
    function wochentag(datum, i) {
        if (i === 0) return "Heute";
        var t = datum.split("-");
        return ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"][new Date(Number(t[0]), Number(t[1]) - 1, Number(t[2])).getDay()];
    }

    Rectangle {
        id: karte
        anchors.fill: parent
        anchors.margins: 6
        radius: 14
        color: grund
        border.color: linie
        clip: true

        // ── Anzeige ──
        Item {
            anchors.fill: parent
            anchors.margins: 14
            visible: !wetter.einrichten

            Text {
                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                anchors.centerIn: parent
                visible: wetter.d === null
                text: wetter.fehler !== "" ? "Keine Verbindung.\nKlick = nochmal versuchen" : "Lade Wetter …"
                horizontalAlignment: Text.AlignHCenter
                color: blass; font.pixelSize: 14
            }

            Item {
                id: oben
                visible: wetter.d !== null
                width: parent.width; height: 100
                WetterSymbol {
                    id: gross
                    width: 76; height: 76
                    art: wetter.d ? wetter.art(wetter.d.current.weather_code, wetter.d.current.is_day !== 0) : "wolke"
                }
                Text {
                    renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                    id: temperatur
                    anchors.left: gross.right; anchors.leftMargin: 10
                    y: 0
                    text: wetter.d ? wetter.rund(wetter.d.current.temperature_2m) : ""
                    color: wetter.text; font.pixelSize: 46; font.weight: Font.Light
                }
                Text {
                    renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                    anchors.left: temperatur.left; anchors.top: temperatur.bottom; anchors.topMargin: -4
                    anchors.right: parent.right
                    text: wetter.d ? wetter.beschreibung(wetter.d.current.weather_code) : ""
                    color: wetter.text; font.pixelSize: 15; elide: Text.ElideRight
                }
                Text {
                    renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                    anchors.bottom: parent.bottom
                    width: parent.width
                    text: wetter.d ? "gefühlt " + wetter.rund(wetter.d.current.apparent_temperature)
                        + "  ·  Wind " + Math.round(wetter.d.current.wind_speed_10m) + " km/h " + wetter.richtung(wetter.d.current.wind_direction_10m)
                        + "  ·  " + Math.round(wetter.d.current.relative_humidity_2m) + " %" : ""
                    color: blass; font.pixelSize: 12; elide: Text.ElideRight
                }
            }
            Rectangle { id: trenner; visible: wetter.d !== null; anchors.top: oben.bottom; anchors.topMargin: 8; width: parent.width; height: 1; color: linie }

            // Umschalter Heute / 3 Tage / 7 Tage
            Row {
                id: schalter
                visible: wetter.d !== null
                anchors.top: trenner.bottom; anchors.topMargin: 8
                z: 2
                spacing: 4
                Repeater {
                    model: ["Heute", "3 Tage", "7 Tage"]
                    delegate: Rectangle {
                        required property int index
                        required property string modelData
                        width: st.implicitWidth + 16; height: 22; radius: 11
                        color: wetter.ansicht === index ? "#40FFFFFF" : sm.containsMouse ? "#22FFFFFF" : "transparent"
                        Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; id: st; anchors.centerIn: parent; text: index === 0 && wetter.heuteTag === 1 ? "Morgen" : modelData
                            color: wetter.ansicht === index ? wetter.text : blass; font.pixelSize: 12; font.bold: wetter.ansicht === index }
                        MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { wetter.ansicht = index; wetter.ansichtAendern(index); } }
                    }
                }
            }

            // Heute: Mittag, Nachmittag, Abend
            Row {
                id: heute
                visible: wetter.d !== null && wetter.ansicht === 0
                anchors.top: schalter.bottom; anchors.topMargin: 8
                anchors.bottom: fuss.top; anchors.bottomMargin: 6
                width: parent.width
                Repeater {
                    model: wetter.zeiten
                    delegate: Item {
                        required property var modelData
                        property var w: wetter.stunde(wetter.heuteTag, modelData.h)
                        property bool vorbei: wetter.heuteTag === 0 && wetter.stundeJetzt > modelData.h + 1
                        width: heute.width / 3; height: heute.height
                        opacity: vorbei ? 0.45 : 1
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 3
                            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: wetter.text; font.pixelSize: 13; font.bold: true }
                            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.h + " Uhr"; color: blass; font.pixelSize: 11 }
                            WetterSymbol { anchors.horizontalCenter: parent.horizontalCenter; width: 34; height: 34
                                art: w ? wetter.art(w.c, w.hell) : "wolke"; opacity: w ? 1 : 0.3 }
                            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter; text: w ? wetter.rund(w.t) : "–"; color: wetter.text; font.pixelSize: 20 }
                            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter
                                text: w && w.p !== null && w.p >= 20 ? w.p + " % Regen" : " "; color: "#6CB4EE"; font.pixelSize: 11 }
                        }
                    }
                }
            }

            // 3 Tage: je Zeile ein Tag mit Mittag, Nachmittag, Abend
            Column {
                id: drei
                visible: wetter.d !== null && wetter.ansicht === 1
                anchors.top: schalter.bottom; anchors.topMargin: 6
                anchors.bottom: fuss.top; anchors.bottomMargin: 6
                width: parent.width
                Row {
                    width: parent.width; height: 16
                    Item { width: drei.width * 0.22; height: 1 }
                    Repeater {
                        model: wetter.zeiten
                        delegate: Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; required property var modelData; width: drei.width * 0.26; horizontalAlignment: Text.AlignHCenter
                            text: modelData.kurz; color: blass; font.pixelSize: 11 }
                    }
                }
                Repeater {
                    model: 3
                    delegate: Row {
                        id: zeile
                        required property int index
                        width: drei.width; height: (drei.height - 16) / 3
                        Column {
                            width: drei.width * 0.22; anchors.verticalCenter: parent.verticalCenter
                            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: wetter.tagName(zeile.index); color: wetter.text; font.pixelSize: 13; font.bold: zeile.index === 0 }
                            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: wetter.d && wetter.d.daily.time[zeile.index] !== undefined
                                    ? wetter.rund(wetter.d.daily.temperature_2m_max[zeile.index]) + " / " + wetter.rund(wetter.d.daily.temperature_2m_min[zeile.index]) : ""
                                color: blass; font.pixelSize: 11 }
                        }
                        Repeater {
                            model: wetter.zeiten
                            delegate: Item {
                                required property var modelData
                                property var w: wetter.stunde(zeile.index, modelData.h)
                                width: drei.width * 0.26; height: zeile.height
                                opacity: zeile.index === 0 && wetter.stundeJetzt > modelData.h + 1 ? 0.45 : 1
                                Row {
                                    anchors.centerIn: parent; spacing: 4
                                    WetterSymbol { width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter
                                        art: w ? wetter.art(w.c, w.hell) : "wolke"; opacity: w ? 1 : 0.3 }
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: w ? wetter.rund(w.t) : "–"; color: wetter.text; font.pixelSize: 15 }
                                        Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; visible: text !== ""; text: w && w.p !== null && w.p >= 20 ? w.p + " %" : ""; color: "#6CB4EE"; font.pixelSize: 10 }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 7 Tage
            Row {
                id: tage
                visible: wetter.d !== null && wetter.ansicht === 2
                anchors.top: schalter.bottom; anchors.topMargin: 8
                anchors.bottom: fuss.top; anchors.bottomMargin: 6
                width: parent.width
                Repeater {
                    model: wetter.d ? Math.min(7, wetter.d.daily.time.length) : 0
                    delegate: Item {
                        required property int index
                        width: tage.width / 7; height: tage.height
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 4
                            Text {
                                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: wetter.wochentag(wetter.d.daily.time[index], index)
                                color: index === 0 ? wetter.text : blass
                                font.pixelSize: 12; font.bold: index === 0
                            }
                            WetterSymbol {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 30; height: 30
                                art: wetter.art(wetter.d.daily.weather_code[index], true)
                            }
                            Text {
                                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: wetter.rund(wetter.d.daily.temperature_2m_max[index])
                                color: wetter.text; font.pixelSize: 14; font.bold: true
                            }
                            Text {
                                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: wetter.rund(wetter.d.daily.temperature_2m_min[index])
                                color: blass; font.pixelSize: 13
                            }
                            Text {
                                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                                anchors.horizontalCenter: parent.horizontalCenter
                                property var p: wetter.d.daily.precipitation_probability_max ? wetter.d.daily.precipitation_probability_max[index] : null
                                text: p !== null && p >= 20 ? p + " %" : " "
                                color: "#6CB4EE"; font.pixelSize: 11
                            }
                        }
                    }
                }
            }

            Text {
                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                id: fuss
                anchors.bottom: parent.bottom
                width: parent.width - zahnrad.width - 6
                visible: wetter.d !== null
                text: (wetter.fehler !== "" ? "offline · " : "") + "Stand " + Qt.formatTime(new Date(wetter.d ? wetter.d.stand : 0), "HH:mm") + " · Open-Meteo.com"
                color: "#7C869A"; font.pixelSize: 10; elide: Text.ElideRight
            }
            MouseArea { anchors.fill: parent; z: -1; onClicked: wetter.laden() }
            // Ort ändern (klein, unten rechts)
            Text {
                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                id: zahnrad
                anchors.right: parent.right; anchors.bottom: parent.bottom
                text: "Ort ändern"
                color: zm.containsMouse ? wetter.text : "#5E6779"; font.pixelSize: 10
                MouseArea { id: zm; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { wetter.einrichten = true; ortFeld.text = ""; ortFeld.forceActiveFocus(); } }
            }
        }

        // ── Einrichtung: Ort einmal suchen (wird danach nie angezeigt) ──
        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8
            visible: wetter.einrichten
            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; text: "Wetter einrichten"; color: wetter.text; font.pixelSize: 17; font.bold: true }
            Text {
                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                width: parent.width; wrapMode: Text.Wrap
                text: "Ort einmal eintippen, Enter. Er wird nur grob (etwa 10 km) gespeichert und danach nie angezeigt."
                color: blass; font.pixelSize: 12
            }
            Rectangle {
                width: parent.width; height: 30; radius: 8
                color: "#22FFFFFF"; border.color: ortFeld.activeFocus ? "#6CB4EE" : linie
                TextInput {
                    renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                    id: ortFeld
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    color: wetter.text; font.pixelSize: 14; selectByMouse: true; clip: true
                    onAccepted: wetter.suchen(text)
                }
                Text {
                    renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    visible: ortFeld.text === "" && !ortFeld.activeFocus
                    text: "Stadt oder Postleitzahl"; color: "#7C869A"; font.pixelSize: 14
                }
            }
            Text { renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering; visible: wetter.suchStatus !== ""; text: wetter.suchStatus; color: blass; font.pixelSize: 12 }
            Repeater {
                model: wetter.treffer
                delegate: Rectangle {
                    required property var modelData
                    width: parent.width; height: 28; radius: 6
                    color: tm.containsMouse ? "#33FFFFFF" : "#18FFFFFF"
                    Text {
                        renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                        x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name + (modelData.admin1 ? ", " + modelData.admin1 : "") + (modelData.country_code ? " (" + modelData.country_code + ")" : "")
                        color: wetter.text; font.pixelSize: 13; elide: Text.ElideRight
                    }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wetter.ortNehmen(modelData) }
                }
            }
            Text {
                renderType: (wetter.zoom !== 1 || Screen.devicePixelRatio % 1 !== 0) ? Text.QtRendering : Text.NativeRendering
                visible: wetter.lage !== ""
                text: "Abbrechen"
                color: blass; font.pixelSize: 12; font.underline: true
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: wetter.einrichten = false }
            }
        }
    }
}
