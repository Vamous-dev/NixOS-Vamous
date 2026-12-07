// Befehls-Notiz: gelbe Karte mit Suche, eigenen To-dos zum Abhaken und den
// wichtigsten Befehlen/Tasten. Klick auf einen Befehl kopiert ihn.
// Nur QtQuick, keine Zusatz-Bibliotheken: braucht kaum Speicher.
// Der Inhalt kommt aus inhalt.js (wird aus module/befehls-notiz.nix erzeugt).
import QtQuick
import "inhalt.js" as Inhalt

Item {
    id: notiz
    implicitWidth: 440
    implicitHeight: 820

    // Gespeicherte Daten (kommen aus den Widget-Einstellungen)
    property string todosJson: "[]"
    property string zuJson: "[]"
    property string notizenText: ""
    property string notizenAbgleich: ""
    property bool notizenVerbunden: false
    signal notizenAbgleichKlick()
    property string tradesText: ""
    property string tradeOrdner: ""
    property string tradeNotizenJson: "{}"
    property int tab: 0                 // 0 Befehle, 1 Shortcuts, 2 Notizen, 3 Trades
    readonly property bool listenTab: tab === 0 || tab === 1
    signal todosAendern(string json)
    signal zuAendern(string json)
    signal notizenAendern(string text)
    signal tradeNotizenAendern(string json)
    signal tabAendern(int tab)

    // Farben
    readonly property color papier: "#FFF8D8"
    readonly property color kante: "#E8D68A"
    readonly property color kopfFarbe: "#FBE58A"
    readonly property color tinte: "#2D2A20"
    readonly property color blass: "#6F6750"
    readonly property color akzent: "#B9770E"
    readonly property color pille: "#FFFDF3"
    readonly property color gruen: "#2E8B57"
    readonly property string mono: "monospace"

    property var abschnitte: Inhalt.abschnitte
    property var todos: []
    property var zu: []
    property string suche: ""

    function laden() {
        try { todos = JSON.parse(todosJson || "[]"); } catch (e) { todos = []; }
        try { zu = JSON.parse(zuJson || "[]"); } catch (e) { zu = []; }
    }
    onTodosJsonChanged: laden()
    onZuJsonChanged: laden()
    Component.onCompleted: laden()

    function todosSetzen(neu) { todos = neu; todosAendern(JSON.stringify(neu)); }
    function todoNeu(text) {
        text = text.trim();
        if (text === "") return;
        var n = todos.slice(); n.push({ t: text, f: false }); todosSetzen(n);
    }
    function todoUmschalten(i) {
        var n = todos.slice(); n[i] = { t: n[i].t, f: !n[i].f }; todosSetzen(n);
    }
    function todoLoeschen(i) { var n = todos.slice(); n.splice(i, 1); todosSetzen(n); }
    function erledigt() { var z = 0; for (var i = 0; i < todos.length; i++) if (todos[i].f) z++; return z; }

    function istZu(titel) { return suche === "" && zu.indexOf(titel) >= 0; }
    function umklappen(titel) {
        var n = zu.slice(); var i = n.indexOf(titel);
        if (i >= 0) n.splice(i, 1); else n.push(titel);
        zu = n; zuAendern(JSON.stringify(n));
    }
    function passt(e) {
        if (suche === "") return true;
        var s = ((e.befehl || "") + " " + (e.taste || "") + " " + (e.text || "")).toLowerCase();
        return s.indexOf(suche.toLowerCase()) >= 0;
    }
    function anzahlTreffer(a) { var z = 0; for (var i = 0; i < a.eintraege.length; i++) if (passt(a.eintraege[i])) z++; return z; }

    function kopieren(text) {
        helfer.text = text;
        helfer.selectAll();
        helfer.copy();
        helfer.text = "";
        meldung.zeigen("Kopiert: " + text.trim());
    }
    // unsichtbares Textfeld, nur für die Zwischenablage
    TextEdit { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: helfer; visible: false }

    // ── Karte ──────────────────────────────────────────────────────────
    Rectangle { // Schatten
        anchors.fill: karte
        anchors.topMargin: 4; anchors.leftMargin: 2; anchors.rightMargin: -2; anchors.bottomMargin: -4
        radius: karte.radius
        color: "#33000000"
    }
    Rectangle {
        id: karte
        anchors.fill: parent
        anchors.margins: 6
        radius: 12
        color: papier
        border.color: kante
        clip: true

        // Kopf: Titel + Suche
        Rectangle {
            id: kopf
            width: parent.width
            height: listenTab ? 100 : 66
            color: kopfFarbe
            radius: karte.radius
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: karte.radius; color: kopfFarbe }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: kante }

            // Reiter
            Row {
                id: reiter
                x: 10; y: 9
                // schmale Notiz: Reiter rücken zusammen, damit alle vier sichtbar bleiben
                readonly property real eng: Math.max(0.7, Math.min(1, (kopf.width - 20) / 335))
                spacing: eng < 1 ? 1 : 4
                Repeater {
                    model: ["Befehle", "Shortcuts", "Notizen", "Trades"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        property bool aktiv: notiz.tab === index
                        width: rText.implicitWidth + Math.round(24 * reiter.eng); height: 30; radius: 8
                        color: aktiv ? papier : (rMaus.containsMouse ? "#F7DC6F" : "transparent")
                        border.color: aktiv ? kante : "transparent"
                        Text {
                            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                            id: rText
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.pixelSize: Math.round(15 * reiter.eng); font.bold: parent.aktiv
                            color: parent.aktiv ? tinte : blass
                        }
                        MouseArea { id: rMaus; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { notiz.tab = parent.index; notiz.tabAendern(parent.index); } }
                    }
                }
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                x: 16; y: 44
                width: parent.width - 28
                elide: Text.ElideRight
                text: tab === 0 ? "Klick auf einen Befehl = kopieren, dann im Terminal einfügen"
                    : tab === 1 ? "Tastenkürzel · Meta = Windows-Taste"
                    : tab === 2 ? (notizenAbgleich === "" ? "Speichert automatisch, bleibt nur auf diesem PC"
                        : notizenVerbunden ? "Speichert automatisch, auch aufs Handy (Standard Notes: PC-Notizblock)"
                        : "Speichert automatisch · fürs Handy einmal unten auf die blaue Leiste klicken")
                    : "Automatisch aus Sierra Chart · ▶ öffnet das Video"
                font.pixelSize: 12
                color: blass
            }
            Rectangle {
                visible: listenTab
                x: 12; y: 64
                width: parent.width - 24; height: 28
                radius: 8
                color: pille
                border.color: sucheFeld.activeFocus ? akzent : kante
                // Lupe
                Rectangle { x: 10; y: 7; width: 11; height: 11; radius: 6; color: "transparent"; border.color: blass; border.width: 2 }
                Rectangle { x: 19; y: 17; width: 6; height: 2; radius: 1; color: blass; rotation: 45 }
                TextInput {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    id: sucheFeld
                    anchors.fill: parent
                    anchors.leftMargin: 32; anchors.rightMargin: 28
                    verticalAlignment: TextInput.AlignVCenter
                    font.pixelSize: 13
                    color: tinte
                    selectByMouse: true
                    clip: true
                    onTextChanged: notiz.suche = text.trim()
                    Keys.onEscapePressed: text = ""
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    anchors.verticalCenter: parent.verticalCenter
                    x: 32
                    text: "Suchen …  (z. B. sierra, video, Meta)"
                    font.pixelSize: 13
                    color: "#A89F80"
                    visible: sucheFeld.text === ""
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    anchors.right: parent.right; anchors.rightMargin: 9
                    anchors.verticalCenter: parent.verticalCenter
                    text: "×"; font.pixelSize: 17; color: blass
                    visible: sucheFeld.text !== ""
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: sucheFeld.text = "" }
                }
            }
        }

        Flickable {
            id: liste
            visible: listenTab
            anchors.top: kopf.bottom
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 1
            contentHeight: spalte.height + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: spalte
                x: 14; y: 10
                width: liste.width - 30
                spacing: 4

                // ── Meine To-dos ──
                AbschnittKopf {
                    titel: "Meine To-dos"
                    zusatz: todos.length > 0 ? (erledigt() + " von " + todos.length + " erledigt") : ""
                    visible: suche === "" && tab === 0
                }
                Column {
                    width: parent.width
                    spacing: 2
                    visible: suche === "" && tab === 0 && !istZu("Meine To-dos")
                    Repeater {
                        model: todos
                        delegate: Item {
                            id: todoZeile
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: Math.max(26, todoText.implicitHeight + 8)
                            HoverHandler { id: todoHover }
                            Rectangle {
                                id: haken
                                x: 4; anchors.verticalCenter: parent.verticalCenter
                                width: 18; height: 18; radius: 5
                                color: todoZeile.modelData.f ? gruen : pille
                                border.color: todoZeile.modelData.f ? gruen : akzent
                                border.width: 2
                                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 13; font.bold: true; visible: todoZeile.modelData.f }
                                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: todoUmschalten(todoZeile.index) }
                            }
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                id: todoText
                                anchors.left: haken.right; anchors.leftMargin: 10
                                anchors.right: weg.left; anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: todoZeile.modelData.t
                                wrapMode: Text.Wrap
                                font.pixelSize: 14
                                font.strikeout: todoZeile.modelData.f
                                color: todoZeile.modelData.f ? "#A39B7E" : tinte
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: todoUmschalten(todoZeile.index) }
                            }
                            Text {
                                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                                id: weg
                                anchors.right: parent.right; anchors.rightMargin: 2
                                anchors.verticalCenter: parent.verticalCenter
                                text: "×"; font.pixelSize: 17
                                color: todoHover.hovered ? "#B23A2A" : "#CFC5A0"
                                MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: todoLoeschen(todoZeile.index) }
                            }
                        }
                    }
                    // neue Aufgabe
                    Item {
                        width: parent.width; height: 30
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; x: 7; anchors.verticalCenter: parent.verticalCenter; text: "+"; font.pixelSize: 18; font.bold: true; color: akzent }
                        TextInput {
                            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                            id: neuFeld
                            anchors.left: parent.left; anchors.leftMargin: 32
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            font.pixelSize: 14
                            color: tinte
                            selectByMouse: true
                            clip: true
                            onAccepted: { todoNeu(text); text = ""; }
                        }
                        Text {
                            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                            anchors.left: neuFeld.left; anchors.verticalCenter: parent.verticalCenter
                            text: "Neue Aufgabe eintippen, Enter drücken"
                            font.pixelSize: 14; font.italic: true
                            color: "#A89F80"
                            visible: neuFeld.text === "" && !neuFeld.activeFocus
                        }
                        Rectangle { anchors.bottom: parent.bottom; x: 32; width: parent.width - 32; height: 1; color: kante }
                    }
                }

                // ── Befehle, Tasten, Notfall, Sierra ──
                Repeater {
                    model: abschnitte
                    delegate: Column {
                        id: abschnitt
                        required property var modelData
                        width: spalte.width
                        spacing: 3
                        visible: (modelData.tab || 0) === tab && anzahlTreffer(modelData) > 0

                        AbschnittKopf { titel: abschnitt.modelData.titel; zusatz: abschnitt.modelData.hinweis || "" }
                        Repeater {
                            model: istZu(abschnitt.modelData.titel) ? [] : abschnitt.modelData.eintraege
                            delegate: Eintrag {}
                        }
                    }
                }

                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    width: parent.width
                    visible: suche !== "" && spalte.treffer === 0
                    text: "Nichts gefunden für „" + suche + "“."
                    color: blass; font.pixelSize: 13; topPadding: 12
                    horizontalAlignment: Text.AlignHCenter
                }
                property int treffer: {
                    var z = 0;
                    for (var i = 0; i < abschnitte.length; i++) if ((abschnitte[i].tab || 0) === tab) z += anzahlTreffer(abschnitte[i]);
                    return z;
                }
            }
        }

        // schmaler Rollbalken
        Rectangle {
            visible: listenTab && liste.contentHeight > liste.height
            anchors.right: parent.right; anchors.rightMargin: 3
            y: liste.y + liste.visibleArea.yPosition * liste.height
            width: 4; radius: 2
            height: Math.max(30, liste.visibleArea.heightRatio * liste.height)
            color: "#55B9770E"
        }

        // Notizen und Trades werden nur geladen, solange ihr Tab offen ist (spart Speicher)
        Loader {
            active: tab === 2
            anchors.top: kopf.bottom
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 1
            sourceComponent: NotizenSeite {
                text: notiz.notizenText
                abgleich: notiz.notizenAbgleich
                onAbgleichKlick: notiz.notizenAbgleichKlick()
                onAendern: t => notiz.notizenAendern(t)
            }
        }
        Loader {
            active: tab === 3
            anchors.top: kopf.bottom
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            sourceComponent: TradesSeite {
                f: notiz
                tradesText: notiz.tradesText
                ordner: notiz.tradeOrdner
                notizenJson: notiz.tradeNotizenJson
                onNotizenAendern: j => notiz.tradeNotizenAendern(j)
                onKopieren: t => notiz.kopieren(t)
            }
        }

        // Meldung "Kopiert"
        Rectangle {
            id: meldung
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 14
            width: Math.min(parent.width - 30, meldungText.implicitWidth + 28)
            height: 32; radius: 16
            color: "#2D2A20"
            opacity: 0
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                id: meldungText
                anchors.centerIn: parent
                width: parent.width - 24
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                color: "white"; font.pixelSize: 13
            }
            function zeigen(t) { meldungText.text = "✓  " + t; opacity = 0.93; ausblenden.restart(); }
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Timer { id: ausblenden; interval: 1600; onTriggered: meldung.opacity = 0 }
        }
    }

    // ── Bausteine ──────────────────────────────────────────────────────
    component AbschnittKopf: Item {
        id: ak
        property string titel
        property string zusatz
        width: spalte.width
        height: 34
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (suche === "") umklappen(ak.titel) }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            id: pfeil
            x: 2; y: 10
            text: "›"; font.pixelSize: 18; font.bold: true; color: akzent
            rotation: istZu(ak.titel) ? 0 : 90
            Behavior on rotation { NumberAnimation { duration: 120 } }
        }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            id: akText
            x: 18; y: 10
            text: ak.titel.toUpperCase()
            font.pixelSize: 13; font.bold: true; font.letterSpacing: 1.2
            color: akzent
        }
        Rectangle { // Unterstrich
            anchors.left: akText.left; anchors.top: akText.bottom; anchors.topMargin: 2
            width: akText.implicitWidth; height: 2; radius: 1
            color: akzent
        }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            anchors.left: akText.right; anchors.leftMargin: 8
            anchors.baseline: akText.baseline
            text: ak.zusatz; font.pixelSize: 12; color: blass
        }
    }

    component Taste: Rectangle {
        property string t
        width: tt.implicitWidth + 12; height: 20; radius: 4
        color: "white"
        border.color: "#CDBF8E"
        Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width - 2; height: 2; radius: 2; color: "#E2D6A8" }
        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: tt; anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: parent.t; font.pixelSize: 12; font.bold: true; color: tinte }
    }

    component Eintrag: Item {
        id: ein
        required property var modelData
        required property int index
        visible: passt(modelData)
        width: spalte.width
        // schmale Notiz: Beschreibung unter den Befehl statt daneben
        readonly property bool unter: spalte.width < 340 && !!(modelData.befehl || modelData.taste)
        height: !visible ? 0 : unter ? links.height + beschreibung.implicitHeight + 12
            : Math.max(links.height, beschreibung.implicitHeight) + 8
        property bool kopiert: false
        Timer { id: zurueck; interval: 1200; onTriggered: ein.kopiert = false }

        // Nummer
        Rectangle {
            id: nummer
            x: 0; y: 5
            width: 20; height: 20; radius: 10
            color: "#F3E3A1"
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.centerIn: parent; text: ein.index + 1; font.pixelSize: 11; font.bold: true; color: akzent }
        }

        Item {
            id: links
            anchors.left: nummer.right; anchors.leftMargin: 8
            y: 3
            width: ein.modelData.befehl ? befehlPille.width : (ein.modelData.taste ? tasten.width : 0)
            height: ein.modelData.befehl ? befehlPille.height : (ein.modelData.taste ? tasten.height : 24)

            // Befehl mit Kopier-Knopf
            Rectangle {
                id: befehlPille
                visible: !!ein.modelData.befehl
                width: Math.min(befehlText.implicitWidth, ein.unter ? spalte.width - 70 : spalte.width * 0.52) + 36
                height: 24; radius: 6
                color: ein.kopiert ? "#DDF2E3" : (pillenMaus.containsMouse ? "#FFF3C4" : pille)
                border.color: ein.kopiert ? gruen : "#DCC77A"
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    id: befehlText
                    x: 8; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 36
                    elide: Text.ElideRight
                    text: (ein.modelData.befehl || "").trim()
                    font.family: mono; font.pixelSize: 13; font.bold: true
                    color: ein.kopiert ? gruen : tinte
                }
                // Kopier-Symbol (zwei Blätter) bzw. Haken
                Item {
                    anchors.right: parent.right; anchors.rightMargin: 7
                    anchors.verticalCenter: parent.verticalCenter
                    width: 15; height: 15
                    visible: !ein.kopiert
                    Rectangle { x: 4; y: 0; width: 10; height: 11; radius: 2; color: "transparent"; border.color: akzent; border.width: 2 }
                    Rectangle { x: 0; y: 4; width: 10; height: 11; radius: 2; color: befehlPille.color; border.color: akzent; border.width: 2 }
                }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    anchors.right: parent.right; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    visible: ein.kopiert
                    text: "✓"; font.pixelSize: 14; font.bold: true; color: gruen
                }
                MouseArea {
                    id: pillenMaus
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { kopieren(ein.modelData.befehl); ein.kopiert = true; zurueck.restart(); }
                }
            }

            // Tasten als Tastenkappen
            Row {
                id: tasten
                visible: !!ein.modelData.taste
                spacing: 3
                y: 2
                Repeater {
                    model: (ein.modelData.taste || "").split("+")
                    delegate: Row {
                        required property string modelData
                        required property int index
                        spacing: 3
                        Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; visible: parent.index > 0; text: "+"; font.pixelSize: 11; color: blass; anchors.verticalCenter: parent.verticalCenter }
                        Taste { t: parent.modelData }
                    }
                }
            }
        }

        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            id: beschreibung
            anchors.left: ein.unter ? nummer.right : links.right
            anchors.leftMargin: ein.unter ? 8 : links.width > 0 ? 10 : 0
            anchors.right: parent.right
            y: ein.unter ? links.y + links.height + 3 : links.width > 0 ? 7 : 5
            text: ein.modelData.text || ""
            wrapMode: Text.Wrap
            font.pixelSize: 13
            lineHeight: 1.05
            color: tinte
            textFormat: Text.StyledText
        }
    }
}
