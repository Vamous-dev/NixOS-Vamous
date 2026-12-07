// Wetter im Aufklappfenster der Uhr: Vormittag, Mittag, Nachmittag, Abend
// und per Schalter die nächsten 3 Tage. Zeigt nie den Ort an.
// Daten: Open-Meteo (ohne Konto), eine Abfrage alle 30 Minuten.
import QtQuick

Item {
    id: wetter
    property string lage: ""
    property string gespeicherteDaten: ""
    property int ansicht: 0                  // 0 Heute, 1 drei Tage
    property bool automatisch: true
    signal ansichtAendern(int ansicht)
    signal lageAendern(string lage)
    signal datenSpeichern(string json)

    property var d: null
    property string fehler: ""
    property var treffer: []
    property string suchStatus: ""
    property int stundeJetzt: new Date().getHours()
    readonly property var zeiten: [
        { name: "Vormittag", kurz: "Vorm.", h: 9 }, { name: "Mittag", kurz: "Mittag", h: 12 },
        { name: "Nachmittag", kurz: "Nachm.", h: 16 }, { name: "Abend", kurz: "Abend", h: 20 } ]

    property color text: "#F2F4F8"
    property color blass: "#A7B0C0"
    property color linie: "#33FFFFFF"
    function hauch(a) { return Qt.rgba(wetter.text.r, wetter.text.g, wetter.text.b, a); }

    Component.onCompleted: {
        if (gespeicherteDaten !== "") { try { d = JSON.parse(gespeicherteDaten); } catch (e) { } }
        if (automatisch && lage !== "" && (!d || Date.now() - (d.stand || 0) > 20 * 60 * 1000)) laden();
    }
    onLageChanged: if (automatisch && lage !== "") laden()
    Timer {
        interval: 30 * 60 * 1000; repeat: true
        running: wetter.automatisch && wetter.lage !== ""
        onTriggered: { wetter.stundeJetzt = new Date().getHours(); wetter.laden(); }
    }

    function laden() {
        var teile = lage.split(",");
        if (teile.length !== 2) return;
        var url = "https://api.open-meteo.com/v1/forecast?latitude=" + teile[0] + "&longitude=" + teile[1]
            + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day"
            + "&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=4";
        var x = new XMLHttpRequest();
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            if (x.status === 200) {
                try {
                    var neu = JSON.parse(x.responseText);
                    var klein = { hourly: {}, daily: neu.daily, stand: Date.now() };
                    ["temperature_2m", "weather_code", "precipitation_probability", "is_day"].forEach(function (k) {
                        if (neu.hourly[k]) klein.hourly[k] = neu.hourly[k].slice(0, 96);
                    });
                    wetter.stundeJetzt = new Date().getHours();
                    wetter.d = klein; wetter.fehler = "";
                    wetter.datenSpeichern(JSON.stringify(klein));
                    return;
                } catch (e) { }
            }
            wetter.fehler = "keine Verbindung";
        };
        x.open("GET", url);
        x.send();
    }
    function suchen(name) {
        name = name.trim();
        if (name === "") return;
        suchStatus = "suche …"; treffer = [];
        var x = new XMLHttpRequest();
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            try {
                var r = JSON.parse(x.responseText).results || [];
                wetter.treffer = r; wetter.suchStatus = r.length === 0 ? "nichts gefunden" : "";
            } catch (e) { wetter.suchStatus = "keine Verbindung"; }
        };
        x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=4&language=de&format=json&name=" + encodeURIComponent(name));
        x.send();
    }
    function ortNehmen(t) {
        var l = (Math.round(t.latitude * 10) / 10) + "," + (Math.round(t.longitude * 10) / 10);
        treffer = []; suchStatus = "";
        lageAendern(l); lage = l;
    }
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
    function stunde(tag, h) {
        if (!d || !d.hourly || !d.hourly.temperature_2m) return null;
        var i = tag * 24 + h;
        if (i >= d.hourly.temperature_2m.length || d.hourly.temperature_2m[i] === null) return null;
        return { t: d.hourly.temperature_2m[i], c: d.hourly.weather_code[i],
            p: d.hourly.precipitation_probability ? d.hourly.precipitation_probability[i] : null,
            hell: d.hourly.is_day ? d.hourly.is_day[i] !== 0 : (h >= 7 && h < 19) };
    }
    function rund(x) { var r = Math.round(x); return (r < 0 ? "−" + (-r) : String(r)) + "°"; }
    // Heute ab 21 Uhr: schon morgen zeigen
    readonly property int heuteTag: stundeJetzt >= 21 ? 1 : 0
    function tagName(i) {
        if (i === 0) return "Heute";
        if (i === 1) return "Morgen";
        if (!d || !d.daily || !d.daily.time[i]) return "";
        var t = d.daily.time[i].split("-");
        return ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"][new Date(Number(t[0]), Number(t[1]) - 1, Number(t[2])).getDay()];
    }

    // Kopf: "Wetter" + Schalter Heute / 3 Tage
    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: titel; text: "Wetter"; color: wetter.text; font.pixelSize: 15; font.bold: true }
    Row {
        id: schalter
        anchors.right: parent.right; anchors.verticalCenter: titel.verticalCenter
        spacing: 4
        visible: wetter.lage !== ""
        Repeater {
            model: ["Heute", "3 Tage"]
            delegate: Rectangle {
                required property int index
                required property string modelData
                width: st.implicitWidth + 18; height: 24; radius: 12
                color: wetter.ansicht === index ? wetter.hauch(0.25) : sm.containsMouse ? wetter.hauch(0.12) : "transparent"
                border.color: wetter.linie
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: st; anchors.centerIn: parent; text: index === 0 && wetter.heuteTag === 1 ? "Morgen" : modelData
                    color: wetter.ansicht === index ? wetter.text : wetter.blass; font.pixelSize: 12; font.bold: wetter.ansicht === index }
                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { wetter.ansicht = index; wetter.ansichtAendern(index); } }
            }
        }
    }

    Item {
        id: inhalt
        anchors.top: titel.bottom; anchors.topMargin: 8
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom

        // Noch kein Ort: einmal suchen (wird gerundet gespeichert und nie angezeigt)
        Column {
            visible: wetter.lage === ""
            width: parent.width; spacing: 6
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; width: parent.width; wrapMode: Text.WordWrap; color: wetter.blass; font.pixelSize: 12
                text: "Einmal einen Ort in der Nähe suchen. Er wird nur grob gespeichert und nie angezeigt." }
            Rectangle {
                width: parent.width; height: 28; radius: 6; color: wetter.hauch(0.12); border.color: wetter.linie
                TextInput { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: ortFeld; anchors.fill: parent; anchors.margins: 6; color: wetter.text; font.pixelSize: 13
                    clip: true; onAccepted: wetter.suchen(text)
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: ortFeld.text === ""; text: "Ort, dann Enter"; color: wetter.blass; font.pixelSize: 13 } }
            }
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: wetter.suchStatus !== ""; text: wetter.suchStatus; color: wetter.blass; font.pixelSize: 12 }
            Repeater {
                model: wetter.treffer
                delegate: Rectangle {
                    required property var modelData
                    width: parent.width; height: 24; radius: 4
                    color: tm.containsMouse ? wetter.hauch(0.12) : "transparent"
                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.verticalCenter: parent.verticalCenter; x: 6; color: wetter.text; font.pixelSize: 12
                        text: modelData.name + (modelData.admin1 ? ", " + modelData.admin1 : "") + (modelData.country ? " (" + modelData.country + ")" : "") }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: wetter.ortNehmen(modelData) }
                }
            }
        }

        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            anchors.centerIn: parent
            visible: wetter.lage !== "" && wetter.d === null
            text: wetter.fehler !== "" ? "Keine Verbindung zum Wetterdienst." : "Lade Wetter …"
            color: wetter.blass; font.pixelSize: 13
        }

        // Heute: Vormittag, Mittag, Nachmittag, Abend
        Row {
            id: heute
            visible: wetter.lage !== "" && wetter.d !== null && wetter.ansicht === 0
            anchors.fill: parent
            Repeater {
                model: wetter.zeiten
                delegate: Item {
                    required property var modelData
                    property var w: wetter.stunde(wetter.heuteTag, modelData.h)
                    width: heute.width / 4; height: heute.height
                    opacity: wetter.heuteTag === 0 && wetter.stundeJetzt > modelData.h + 1 ? 0.45 : 1
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 2
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: wetter.text; font.pixelSize: 13; font.bold: true }
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.h + " Uhr"; color: wetter.blass; font.pixelSize: 11 }
                        WetterSymbol { anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40
                            art: w ? wetter.art(w.c, w.hell) : "wolke"; opacity: w ? 1 : 0.3 }
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter; text: w ? wetter.rund(w.t) : "–"; color: wetter.text; font.pixelSize: 20 }
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter
                            text: w && w.p !== null && w.p >= 20 ? w.p + " % Regen" : " "; color: "#6CB4EE"; font.pixelSize: 11 }
                    }
                }
            }
        }

        // 3 Tage: je Zeile ein Tag, Spalten Vormittag bis Abend
        Column {
            id: drei
            visible: wetter.lage !== "" && wetter.d !== null && wetter.ansicht === 1
            anchors.fill: parent
            Row {
                width: parent.width; height: 16
                Item { width: drei.width * 0.24; height: 1 }
                Repeater {
                    model: wetter.zeiten
                    delegate: Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; required property var modelData; width: drei.width * 0.19; horizontalAlignment: Text.AlignHCenter
                        text: modelData.kurz + " " + modelData.h; color: wetter.blass; font.pixelSize: 11 }
                }
            }
            Repeater {
                model: 3
                delegate: Row {
                    id: zeile
                    required property int index
                    property int tag: index + 1
                    width: drei.width; height: (drei.height - 16) / 3
                    Column {
                        width: drei.width * 0.24; anchors.verticalCenter: parent.verticalCenter
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: wetter.tagName(zeile.tag); color: wetter.text; font.pixelSize: 13; font.bold: true }
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: wetter.d && wetter.d.daily && wetter.d.daily.temperature_2m_max[zeile.tag] !== undefined
                                ? wetter.rund(wetter.d.daily.temperature_2m_max[zeile.tag]) + " / " + wetter.rund(wetter.d.daily.temperature_2m_min[zeile.tag]) : ""
                            color: wetter.blass; font.pixelSize: 11 }
                    }
                    Repeater {
                        model: wetter.zeiten
                        delegate: Item {
                            required property var modelData
                            property var w: wetter.stunde(zeile.tag, modelData.h)
                            width: drei.width * 0.19; height: zeile.height
                            Row {
                                anchors.centerIn: parent; spacing: 4
                                WetterSymbol { width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter
                                    art: w ? wetter.art(w.c, w.hell) : "wolke"; opacity: w ? 1 : 0.3 }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: w ? wetter.rund(w.t) : "–"; color: wetter.text; font.pixelSize: 14 }
                                    Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: text !== ""; text: w && w.p !== null && w.p >= 20 ? w.p + " %" : ""; color: "#6CB4EE"; font.pixelSize: 10 }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
