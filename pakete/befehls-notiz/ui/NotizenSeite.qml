// Tab "Notizen": freies Textfeld im Look von VS Code (dunkel, Zeilennummern,
// aktuelle Zeile hervorgehoben, Statusleiste). Speichert automatisch.
import QtQuick

Rectangle {
    id: seite
    property string text: ""           // gespeicherter Text (von außen)
    signal aendern(string text)        // neuer Text zum Speichern
    property string abgleich: ""       // Stand des Abgleichs mit Standard Notes ("" = aus)
    signal abgleichKlick()             // Klick auf den Stand in der Statusleiste

    color: "#1E1E1E"
    readonly property string mono: "monospace"
    readonly property real zeilenHoehe: editor.lineCount > 0 && editor.contentHeight > 0 ? editor.contentHeight / editor.lineCount : Math.max(1, masse.lineSpacing)
    property bool gespeichert: true

    FontMetrics { id: masse; font.family: seite.mono; font.pixelSize: 14 }

    Component.onCompleted: editor.text = seite.text
    // Tab gewechselt: ungespeicherten Text sofort sichern
    Component.onDestruction: if (!seite.gespeichert) seite.aendern(editor.text)
    // Text von außen (z. B. vom Handy über Standard Notes): übernehmen. Tippst du
    // gerade und es ist noch nicht gespeichert, bleibt beides stehen (untereinander).
    onTextChanged: {
        if (editor.text === seite.text) return;
        var stelle = editor.cursorPosition;
        if (seite.gespeichert) {
            editor.text = seite.text;
        } else {
            // wird gleich wie getippter Text automatisch gespeichert
            editor.text = editor.text.replace(/\n+$/, "") + "\n\n----- vom Handy -----\n" + seite.text;
        }
        editor.cursorPosition = Math.min(stelle, editor.length);
    }

    Timer {
        id: speichern
        interval: 700
        onTriggered: { seite.aendern(editor.text); seite.gespeichert = true; }
    }

    // Reiter wie in VS Code
    Rectangle {
        id: reiterLeiste
        width: parent.width; height: 34
        color: "#252526"
        Rectangle {
            width: reiterText.implicitWidth + 50; height: parent.height
            color: "#1E1E1E"
            Rectangle { width: parent.width; height: 1; color: "#0078D4" }
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "≡"; color: "#75BEFF"; font.pixelSize: 14 }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                id: reiterText
                x: 28; anchors.verticalCenter: parent.verticalCenter
                text: "Notes"; color: "#FFFFFF"; font.pixelSize: 13
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                anchors.right: parent.right; anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                text: seite.gespeichert ? "×" : "●"
                color: "#C5C5C5"; font.pixelSize: seite.gespeichert ? 15 : 10
            }
        }
    }
    // Pfadzeile
    Text {
        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
        id: pfad
        anchors.top: reiterLeiste.bottom; anchors.topMargin: 3
        x: 14
        text: "≡ Notes"
        color: "#A9A9A9"; font.pixelSize: 12
    }

    // Zeilennummern
    Item {
        id: rand
        anchors.top: pfad.bottom; anchors.topMargin: 4
        anchors.bottom: status.top
        x: 0; width: 46
        clip: true
        Repeater {
            model: editor.lineCount
            delegate: Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                required property int index
                y: index * seite.zeilenHoehe - flick.contentY + editor.topPadding
                width: 34
                horizontalAlignment: Text.AlignRight
                text: index + 1
                font.family: seite.mono; font.pixelSize: 14
                color: aktuelleZeile.zeile === index ? "#C6C6C6" : "#6E7681"
            }
        }
    }

    Flickable {
        id: flick
        anchors.top: rand.top; anchors.bottom: status.top
        anchors.left: rand.right; anchors.right: parent.right
        clip: true
        contentWidth: Math.max(width, editor.implicitWidth)
        contentHeight: Math.max(height, editor.implicitHeight)
        boundsBehavior: Flickable.StopAtBounds

        function sichtbarMachen(r) {
            if (contentX >= r.x) contentX = r.x;
            else if (contentX + width <= r.x + r.width + 8) contentX = r.x + r.width + 8 - width;
            if (contentY >= r.y) contentY = r.y;
            else if (contentY + height <= r.y + r.height) contentY = r.y + r.height - height;
        }

        // aktuelle Zeile
        Rectangle {
            id: aktuelleZeile
            property int zeile: Math.floor((editor.cursorRectangle.y + 1) / seite.zeilenHoehe)
            visible: editor.activeFocus
            x: flick.contentX - 4; y: editor.cursorRectangle.y + editor.topPadding
            width: flick.width + 4; height: seite.zeilenHoehe
            color: "transparent"
            border.color: "#282828"; border.width: 2
        }

        TextEdit {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            id: editor
            width: Math.max(flick.width, implicitWidth)
            height: Math.max(flick.height, implicitHeight)
            leftPadding: 6; rightPadding: 12; topPadding: 0; bottomPadding: 40
            wrapMode: TextEdit.NoWrap
            font.family: seite.mono; font.pixelSize: 14
            color: "#D4D4D4"
            selectionColor: "#264F78"
            selectedTextColor: "#D4D4D4"
            selectByMouse: true
            persistentSelection: true
            textFormat: TextEdit.PlainText
            tabStopDistance: masse.averageCharacterWidth * 4
            cursorDelegate: Rectangle { width: 2; color: "#AEAFAD" }
            onCursorRectangleChanged: flick.sichtbarMachen(cursorRectangle)
            onTextChanged: if (text !== seite.text) { seite.gespeichert = false; speichern.restart(); }
            onActiveFocusChanged: if (!activeFocus && !seite.gespeichert) { speichern.stop(); seite.aendern(text); seite.gespeichert = true; }
        }
        // Klick unter den Text setzt den Cursor ans Ende
        MouseArea {
            y: editor.contentHeight; width: flick.contentWidth
            height: Math.max(0, flick.contentHeight - editor.contentHeight)
            cursorShape: Qt.IBeamCursor
            onClicked: { editor.forceActiveFocus(); editor.cursorPosition = editor.length; }
        }
    }

    // Leer-Hinweis
    Text {
        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
        x: rand.width + 8; y: rand.y
        visible: editor.length === 0 && !editor.activeFocus
        text: "Hier tippen … (speichert automatisch)"
        color: "#5A5A5A"; font.family: seite.mono; font.pixelSize: 14; font.italic: true
    }

    // Statusleiste
    Rectangle {
        id: status
        anchors.bottom: parent.bottom
        width: parent.width; height: 24
        color: "#007ACC"
        radius: 11 // untere Ecken der Karte
        Rectangle { width: parent.width; height: 12; color: parent.color }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            x: 10; anchors.verticalCenter: parent.verticalCenter
            visible: seite.abgleich === "" || seite.width > 420
            text: "Zeile " + (aktuelleZeile.zeile + 1) + ", Spalte " + (editor.cursorPosition - editor.text.lastIndexOf("\n", editor.cursorPosition - 1))
            color: "white"; font.pixelSize: 12
        }
        Text {
            renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
            anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: (seite.abgleich !== "" ? seite.abgleich + "   " : "") + (seite.gespeichert ? "gespeichert" : "…") + "   " + editor.lineCount + " Zeilen"
            color: "white"; font.pixelSize: 12
            MouseArea {
                anchors.fill: parent; anchors.margins: -5
                enabled: seite.abgleich !== ""
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: seite.abgleichKlick()
            }
        }
    }
}
