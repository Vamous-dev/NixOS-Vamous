// Kalender-Widget: zeigt die Termine aus einem Kalender-Freigabe-Link (z. B. Proton
// Calendar) als Tag, Woche oder Liste und erinnert per KDE-Benachrichtigung.
// Nur lesen: neue Termine trägst du in Proton Calendar ein ("+ Termin" öffnet es).
// Nur QtQuick. Im Hintergrund läuft nur ein Zeitgeber alle 30 Sekunden (Uhrzeit-Linie
// und Erinnerungen), die Termine werden alle 15 Minuten geholt.
import QtQuick

Item {
    id: kal
    implicitWidth: 560
    implicitHeight: 600

    property string datenJson: ""
    property bool laedt: false
    property int ansicht: 1               // 0 Tag, 1 Woche, 2 Liste
    property int erinnerung: 10           // Minuten vorher, -1 = aus
    property string gemeldetJson: "[]"
    property real jetzt: Date.now()       // für Tests von außen setzbar
    property bool uhrLaeuft: true
    signal ansichtAendern(int ansicht)
    signal erinnerungAendern(int minuten)
    signal gemeldetAendern(string json)
    signal abrufen()
    signal linkSetzen(string link)
    signal melden(string titel, string text)

    property var daten: ({ stand: 0, eingerichtet: false, termine: [], fehler: "" })
    property var termine: daten.termine || []
    property bool einrichten: false
    property bool eingerichtet: !!daten.eingerichtet
    property var anker: tagBeginn(new Date(jetzt))   // erster sichtbarer Tag
    property int versatz: 0                           // geblätterte Tage/Wochen
    readonly property int tageZahl: ansicht === 0 ? 1 : 7
    readonly property var ersterTag: {
        var d = new Date(anker);
        if (ansicht === 1) d.setDate(d.getDate() - ((d.getDay() + 6) % 7)); // Montag
        d.setDate(d.getDate() + versatz * tageZahl);
        return d;
    }

    readonly property color grund: "#E61B2230"
    readonly property color text: "#F2F4F8"
    readonly property color blass: "#A7B0C0"
    readonly property color linie: "#2AFFFFFF"
    readonly property color akzent: "#8A6DFF"
    readonly property var farben: ["#6D4AFF", "#2E8B57", "#D9822B", "#C2417B", "#2F7FD1"]
    readonly property var tagNamen: ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"]
    readonly property var monate: ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"]
    readonly property int stundenHoehe: 36

    onDatenJsonChanged: {
        if (datenJson === "") return;
        try { daten = JSON.parse(datenJson); } catch (e) { }
        pruefen();
    }
    onAnsichtChanged: versatz = 0

    Timer {
        interval: 30000; repeat: true; running: kal.uhrLaeuft
        onTriggered: { kal.jetzt = Date.now(); kal.pruefen(); }
    }

    // ── Zeit-Helfer ──
    function tagBeginn(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
    function tagPlus(d, n) { var e = new Date(d); e.setDate(e.getDate() + n); return e; }
    function uhr(sek) { return Qt.formatTime(new Date(sek * 1000), "HH:mm"); }
    function istHeute(d) { return tagBeginn(new Date(jetzt)).getTime() === d.getTime(); }
    function kw(d) {
        var t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        var wt = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - wt);
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    function bereichText() {
        var a = ersterTag, b = tagPlus(ersterTag, tageZahl - 1);
        if (ansicht === 2) return "Die nächsten 30 Tage";
        if (ansicht === 0) return tagNamen[a.getDay()] + ", " + a.getDate() + ". " + monate[a.getMonth()] + " " + a.getFullYear();
        return a.getDate() + "." + (a.getMonth() !== b.getMonth() ? " " + monate[a.getMonth()] : "") + " – " + b.getDate() + ". " + monate[b.getMonth()] + " " + b.getFullYear() + " · KW " + kw(a);
    }

    // Termine eines Tages (mit Uhrzeit), mit Spalten für Überschneidungen
    function tagesTermine(tag) {
        var von = tag.getTime() / 1000, bis = tagPlus(tag, 1).getTime() / 1000;
        var liste = [];
        for (var i = 0; i < termine.length; i++) {
            var t = termine[i];
            if (t.ganztags || t.start >= bis || Math.max(t.ende, t.start + 1) <= von) continue;
            liste.push({ t: t, a: Math.max(t.start, von), e: Math.min(Math.max(t.ende, t.start + 1500), bis), spalte: 0, spalten: 1 });
        }
        var gruppe = [], gruppenEnde = 0, spaltenEnden = [];
        function abschliessen() { for (var g = 0; g < gruppe.length; g++) gruppe[g].spalten = spaltenEnden.length; }
        for (var k = 0; k < liste.length; k++) {
            var x = liste[k];
            if (gruppe.length > 0 && x.a >= gruppenEnde) { abschliessen(); gruppe = []; spaltenEnden = []; }
            var s = 0;
            while (s < spaltenEnden.length && spaltenEnden[s] > x.a) s++;
            spaltenEnden[s] = x.e;
            x.spalte = s;
            gruppe.push(x);
            gruppenEnde = Math.max(gruppenEnde, x.e);
        }
        abschliessen();
        return liste;
    }
    function ganztagsTermine(tag) {
        var von = tag.getTime() / 1000, bis = tagPlus(tag, 1).getTime() / 1000;
        var liste = [];
        for (var i = 0; i < termine.length; i++) {
            var t = termine[i];
            if (t.ganztags && t.start < bis && Math.max(t.ende, t.start + 1) > von) liste.push(t);
        }
        return liste;
    }
    // Liste: kommende Termine, nach Tagen
    function listenZeilen() {
        var heute = tagBeginn(new Date(jetzt)).getTime() / 1000, ende = heute + 30 * 86400;
        var zeilen = [], letzterTag = -1;
        for (var i = 0; i < termine.length; i++) {
            var t = termine[i];
            if (Math.max(t.ende, t.start + 1) <= jetzt / 1000 && !(t.ganztags && t.ende > heute)) continue;
            if (t.start >= ende) break;
            var tag = tagBeginn(new Date(Math.max(t.start, heute) * 1000)).getTime();
            zeilen.push({ t: t, kopf: tag !== letzterTag, tag: tag });
            letzterTag = tag;
        }
        return zeilen;
    }
    function tagTitel(ms) {
        var d = new Date(ms), heute = tagBeginn(new Date(jetzt)).getTime();
        var vor = ms === heute ? "Heute · " : ms === heute + 86400000 || tagBeginn(tagPlus(new Date(heute), 1)).getTime() === ms ? "Morgen · " : "";
        return vor + tagNamen[d.getDay()] + " " + d.getDate() + ". " + monate[d.getMonth()];
    }

    // ── Erinnerungen ──
    function pruefen() {
        var gemeldet;
        try { gemeldet = JSON.parse(gemeldetJson || "[]"); } catch (e) { gemeldet = []; }
        var sek = jetzt / 1000, neu = false;
        for (var i = 0; i < termine.length; i++) {
            var t = termine[i];
            if (t.ganztags || t.start < sek - 86400) continue;
            if (t.start > sek + 8 * 86400) break;
            var minuten = t.erinnerungen && t.erinnerungen.length > 0 ? t.erinnerungen : (erinnerung >= 0 ? [erinnerung] : []);
            var faellig = false;
            for (var m = 0; m < minuten.length; m++) {
                var schluessel = t.id + "#" + minuten[m];
                if (sek >= t.start - minuten[m] * 60 && gemeldet.indexOf(schluessel) < 0) {
                    gemeldet.push(schluessel); neu = true;
                    if (sek < Math.max(t.ende, t.start + 300)) faellig = true; // längst vorbei: nicht mehr melden
                }
            }
            if (faellig) {
                var rest = Math.round((t.start - sek) / 60);
                var wann = rest > 90 ? "in " + Math.round(rest / 60) + " Stunden" : rest > 1 ? "in " + rest + " Minuten" : rest >= 0 ? "jetzt" : "läuft seit " + (-rest) + " Minuten";
                melden(t.titel, wann + " · " + uhr(t.start) + "–" + uhr(t.ende) + (t.ort ? " · " + t.ort : ""));
            }
        }
        if (neu) {
            // alte Einträge (Termin länger als 2 Tage her) wegwerfen
            var behalten = [];
            for (var g = 0; g < gemeldet.length; g++) {
                var start = Number(gemeldet[g].split("@").pop().split("#")[0]);
                if (!(start < sek - 2 * 86400)) behalten.push(gemeldet[g]);
            }
            gemeldetJson = JSON.stringify(behalten);
            gemeldetAendern(gemeldetJson);
        }
    }

    Rectangle {
        id: karte
        anchors.fill: parent
        anchors.margins: 6
        radius: 14
        color: grund
        border.color: linie
        clip: true

        // ── Kopf ──
        Item {
            id: kopf
            x: 14; y: 10
            width: parent.width - 28; height: 62
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: titel; text: "Kalender"; color: kal.text; font.pixelSize: 18; font.bold: true; opacity: kopf.width > 380 ? 1 : 0 }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                anchors.left: titel.left; anchors.top: titel.bottom; anchors.topMargin: 6
                width: parent.width - nav.width - 10
                text: kal.eingerichtet ? kal.bereichText() : "noch nicht verbunden"
                color: blass; font.pixelSize: 13; elide: Text.ElideRight
            }
            // Ansicht
            Row {
                id: schalter
                visible: kal.eingerichtet
                anchors.right: neu.left; anchors.rightMargin: 10
                y: 0; spacing: 2
                Repeater {
                    model: ["Tag", "Woche", "Liste"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: st.implicitWidth + 16; height: 24; radius: 7
                        color: kal.ansicht === index ? "#33FFFFFF" : (sm.containsMouse ? "#18FFFFFF" : "transparent")
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: st; anchors.centerIn: parent; text: parent.modelData; color: kal.ansicht === parent.index ? kal.text : blass; font.pixelSize: 12; font.bold: kal.ansicht === parent.index }
                        MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { kal.ansicht = parent.index; kal.ansichtAendern(parent.index); } }
                    }
                }
            }
            Rectangle {
                id: neu
                anchors.right: parent.right; y: 0
                width: nt.implicitWidth + 18; height: 24; radius: 7
                color: nm.containsMouse ? "#7D5CFF" : "#6D4AFF"
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: nt; anchors.centerIn: parent; text: "+ Termin"; color: "white"; font.pixelSize: 12; font.bold: true }
                MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: Qt.openUrlExternally("https://calendar.proton.me/") }
            }
            // Blättern
            Row {
                id: nav
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                spacing: 4
                visible: kal.ansicht !== 2 && kal.eingerichtet
                Repeater {
                    model: ["‹", "Heute", "›"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: Math.max(24, bt.implicitWidth + 14); height: 22; radius: 6
                        color: bm.containsMouse ? "#33FFFFFF" : "#18FFFFFF"
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: bt; anchors.centerIn: parent; text: parent.modelData; color: kal.text; font.pixelSize: parent.index === 1 ? 12 : 15 }
                        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: kal.versatz = parent.index === 1 ? 0 : kal.versatz + parent.index - 1 }
                    }
                }
            }
        }

        // ── Einrichtung ──
        Column {
            visible: !kal.eingerichtet || kal.einrichten
            anchors.top: kopf.bottom; anchors.topMargin: 6
            x: 16; width: parent.width - 32
            spacing: 8
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                width: parent.width; wrapMode: Text.Wrap
                color: kal.text; font.pixelSize: 13; lineHeight: 1.25
                text: "So verbindest du deinen Proton-Kalender (einmalig):\n"
                    + "1.  calendar.proton.me öffnen → Zahnrad → Alle Einstellungen → Kalender → deinen Kalender anklicken\n"
                    + "2.  „Mit jedem teilen“ → Link erstellen → Vollansicht → Link kopieren\n"
                    + "3.  Link hier einfügen (Strg+V) und Enter drücken"
            }
            Rectangle {
                width: parent.width; height: 30; radius: 8
                color: "#22FFFFFF"; border.color: linkFeld.activeFocus ? akzent : linie
                TextInput {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    id: linkFeld
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    color: kal.text; font.pixelSize: 13; selectByMouse: true; clip: true
                    echoMode: TextInput.Password   // der Link ist geheim (Streaming)
                    onAccepted: if (text.trim() !== "") { kal.linkSetzen(text.trim()); text = ""; kal.einrichten = false; }
                }
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; x: 10; anchors.verticalCenter: parent.verticalCenter; visible: linkFeld.text === "" && !linkFeld.activeFocus
                    text: "Link einfügen …"; color: "#7C869A"; font.pixelSize: 13 }
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                width: parent.width; wrapMode: Text.Wrap
                color: blass; font.pixelSize: 12
                text: "Der Link bleibt nur auf diesem PC und wird hier nie angezeigt. Wer ihn kennt, kann deine Termine lesen."
            }
            Row {
                spacing: 14
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: "Proton Calendar öffnen"; color: akzent; font.pixelSize: 13; font.underline: true
                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Qt.openUrlExternally("https://calendar.proton.me/u/0/calendar/calendars") } }
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: kal.eingerichtet; text: "Abbrechen"; color: blass; font.pixelSize: 13; font.underline: true
                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: kal.einrichten = false } }
            }
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: !!kal.daten.fehler; text: kal.daten.fehler || ""; color: "#FF8A7A"; font.pixelSize: 12 }
        }

        // ── Tag / Woche ──
        Item {
            id: raster
            visible: kal.eingerichtet && !kal.einrichten && kal.ansicht !== 2
            anchors.top: kopf.bottom; anchors.topMargin: 4
            anchors.bottom: fuss.top; anchors.bottomMargin: 4
            x: 8; width: parent.width - 16
            readonly property int randBreite: 38
            readonly property real spaltenBreite: (width - randBreite - 6) / kal.tageZahl

            // Tagesköpfe + ganztägige Termine
            Row {
                id: koepfe
                x: raster.randBreite
                Repeater {
                    model: kal.tageZahl
                    delegate: Column {
                        id: kopfSpalte
                        required property int index
                        property var tag: kal.tagPlus(kal.ersterTag, index)
                        property var ganz: kal.ganztagsTermine(tag)
                        width: raster.spaltenBreite
                        spacing: 2
                        Rectangle {
                            width: parent.width - 4; height: 24; radius: 6
                            color: kal.istHeute(kopfSpalte.tag) ? "#6D4AFF" : "transparent"
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                anchors.centerIn: parent
                                text: kal.tagNamen[kopfSpalte.tag.getDay()] + " " + kopfSpalte.tag.getDate() + "."
                                color: kal.istHeute(kopfSpalte.tag) ? "white" : (kopfSpalte.tag.getDay() % 6 === 0 ? blass : kal.text)
                                font.pixelSize: 12; font.bold: kal.istHeute(kopfSpalte.tag)
                            }
                        }
                        Repeater {
                            model: kopfSpalte.ganz
                            delegate: Rectangle {
                                required property var modelData
                                width: kopfSpalte.width - 4; height: 18; radius: 4
                                color: kal.farben[(modelData.kalender || 0) % kal.farben.length]
                                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; x: 5; width: parent.width - 8; anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.titel; color: "white"; font.pixelSize: 11; elide: Text.ElideRight }
                            }
                        }
                    }
                }
            }

            Flickable {
                id: stunden
                anchors.top: koepfe.bottom; anchors.topMargin: 4
                anchors.bottom: parent.bottom
                width: parent.width
                contentHeight: 24 * kal.stundenHoehe + 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Component.onCompleted: contentY = Math.max(0, Math.min(contentHeight - height, (new Date(kal.jetzt).getHours() - 2) * kal.stundenHoehe))

                // Stundenlinien
                Repeater {
                    model: 24
                    delegate: Item {
                        required property int index
                        y: index * kal.stundenHoehe + 4
                        width: stunden.width; height: kal.stundenHoehe
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; width: raster.randBreite - 6; horizontalAlignment: Text.AlignRight; y: -7
                            text: (index < 10 ? "0" : "") + index + ":00"; color: "#7C869A"; font.pixelSize: 10; visible: index > 0 }
                        Rectangle { x: raster.randBreite; width: parent.width - raster.randBreite - 6; height: 1; color: "#14FFFFFF" }
                    }
                }
                // Tagesspalten
                Repeater {
                    model: kal.tageZahl
                    delegate: Item {
                        id: spalte
                        required property int index
                        property var tag: kal.tagPlus(kal.ersterTag, index)
                        property var eintraege: kal.tagesTermine(tag)
                        x: raster.randBreite + index * raster.spaltenBreite; y: 4
                        width: raster.spaltenBreite; height: 24 * kal.stundenHoehe
                        Rectangle { width: 1; height: parent.height; color: "#14FFFFFF" }
                        Rectangle { anchors.fill: parent; color: "#0CFFFFFF"; visible: kal.istHeute(spalte.tag) }
                        Repeater {
                            model: spalte.eintraege
                            delegate: Rectangle {
                                required property var modelData
                                property real tagStart: spalte.tag.getTime() / 1000
                                x: 2 + modelData.spalte * (spalte.width - 4) / modelData.spalten
                                y: (modelData.a - tagStart) / 3600 * kal.stundenHoehe
                                width: (spalte.width - 4) / modelData.spalten - 1
                                height: Math.max(15, (modelData.e - modelData.a) / 3600 * kal.stundenHoehe - 1)
                                radius: 5
                                color: kal.farben[(modelData.t.kalender || 0) % kal.farben.length]
                                opacity: modelData.t.ende * 1000 < kal.jetzt ? 0.55 : 1
                                clip: true
                                Text {
                                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                    x: 5; y: 2; width: parent.width - 8
                                    text: (parent.height > 30 || kal.tageZahl === 1 ? kal.uhr(modelData.t.start) + " " : "") + modelData.t.titel
                                    color: "white"; font.pixelSize: 11; font.bold: true
                                    wrapMode: Text.Wrap; maximumLineCount: Math.max(1, Math.floor((parent.height - 2) / 14)); elide: Text.ElideRight
                                }
                                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true }
                                // Einzelheiten beim Darüberfahren stehen unten im Fuß
                                property bool zeigt: tm.containsMouse
                                onZeigtChanged: kal.hinweis = zeigt ? modelData.t.titel + " · " + kal.uhr(modelData.t.start) + "–" + kal.uhr(modelData.t.ende) + (modelData.t.ort ? " · " + modelData.t.ort : "") : ""
                            }
                        }
                        // Jetzt-Linie
                        Rectangle {
                            visible: kal.istHeute(spalte.tag)
                            y: (kal.jetzt / 1000 - spalte.tag.getTime() / 1000) / 3600 * kal.stundenHoehe
                            width: parent.width; height: 2; color: "#FF5C5C"
                            Rectangle { x: -3; y: -3; width: 8; height: 8; radius: 4; color: "#FF5C5C" }
                        }
                    }
                }
            }
        }

        // ── Liste ──
        Flickable {
            id: listenSicht
            visible: kal.eingerichtet && !kal.einrichten && kal.ansicht === 2
            anchors.top: kopf.bottom; anchors.topMargin: 4
            anchors.bottom: fuss.top; anchors.bottomMargin: 4
            x: 14; width: parent.width - 28
            contentHeight: listenSpalte.height + 10
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: listenSpalte
                width: parent.width
                spacing: 4
                property var zeilen: listenSicht.visible ? kal.listenZeilen() : []
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: listenSpalte.zeilen.length === 0; topPadding: 30; width: parent.width; horizontalAlignment: Text.AlignHCenter
                    text: "Keine Termine in den nächsten 30 Tagen."; color: blass; font.pixelSize: 13 }
                Repeater {
                    model: listenSpalte.zeilen
                    delegate: Column {
                        required property var modelData
                        width: listenSpalte.width
                        spacing: 4
                        Text {
                            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                            visible: modelData.kopf
                            topPadding: 8
                            text: kal.tagTitel(modelData.tag).toUpperCase()
                            color: akzent; font.pixelSize: 12; font.bold: true; font.letterSpacing: 1
                        }
                        Rectangle {
                            width: parent.width; height: 40; radius: 8; color: "#14FFFFFF"
                            Rectangle { x: 6; y: 7; width: 4; height: 26; radius: 2; color: kal.farben[(modelData.t.kalender || 0) % kal.farben.length] }
                            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; x: 18; y: 5; width: parent.width - 26; text: modelData.t.titel; color: kal.text; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight }
                            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; x: 18; y: 22; width: parent.width - 26; elide: Text.ElideRight
                                text: (modelData.t.ganztags ? "ganztägig" : kal.uhr(modelData.t.start) + " – " + kal.uhr(modelData.t.ende)) + (modelData.t.ort ? " · " + modelData.t.ort : "")
                                color: blass; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }

        // ── Fuß ──
        Item {
            id: fuss
            anchors.bottom: parent.bottom; anchors.bottomMargin: 8
            x: 14; width: parent.width - 28; height: 16
            visible: kal.eingerichtet && !kal.einrichten
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                id: fussText
                width: parent.width - rechts.width - 10
                elide: Text.ElideRight
                color: kal.hinweis !== "" ? kal.text : "#7C869A"; font.pixelSize: 11
                text: kal.hinweis !== "" ? kal.hinweis
                    : (kal.daten.fehler ? kal.daten.fehler + " · " : "") + (kal.laedt ? "lädt … " : "") + "Stand " + (kal.daten.stand ? Qt.formatTime(new Date(kal.daten.stand * 1000), "HH:mm") : "–")
            }
            Row {
                id: rechts
                anchors.right: parent.right
                spacing: 12
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    text: kal.erinnerung < 0 ? "Erinnerung aus" : kal.erinnerung === 0 ? "Erinnerung zum Beginn" : "Erinnerung " + kal.erinnerung + " min vorher"
                    color: em.containsMouse ? kal.text : "#7C869A"; font.pixelSize: 11
                    MouseArea { id: em; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var stufen = [-1, 0, 5, 10, 15, 30, 60];
                            var n = stufen[(stufen.indexOf(kal.erinnerung) + 1) % stufen.length];
                            kal.erinnerung = n; kal.erinnerungAendern(n);
                        } }
                }
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: "↻"; color: am.containsMouse ? kal.text : "#7C869A"; font.pixelSize: 13
                    MouseArea { id: am; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kal.abrufen() } }
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: "Link ändern"; color: lm.containsMouse ? kal.text : "#7C869A"; font.pixelSize: 11
                    MouseArea { id: lm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kal.einrichten = true } }
            }
        }
    }
    property string hinweis: ""
}
