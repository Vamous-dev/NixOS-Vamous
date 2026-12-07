// CME Liquidity Tool auf dem Schreibtisch, OHNE Webseite: zeigt die Charts, die der
// PC jeden Abend abholt (Dienst cme-sammeln, Bilder in ~/.local/share/nixos-config/cme).
// Oben: Produkt (ES, NQ ...) und Analyse umschalten, ⟳ jetzt neu holen, „Live“ öffnet
// das Tool im eigenen Fenster. Klick aufs Bild öffnet es auch.
// Die Produktliste kommt aus einstellungen.nix (Produkte.qml wird beim Bauen erzeugt).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Produkte { id: vorgabe }
    property string heim: ""
    property var stand: ({})
    property bool holtGerade: false
    property string produkt: Plasmoid.configuration.produkt || vorgabe.start
    property string analyse: Plasmoid.configuration.analyse || "kosten"
    readonly property var analysen: [
        { kurz: "kosten", name: "Cost To Trade" },
        { kurz: "spread", name: "Bid-Ask Spread" },
        { kurz: "tiefe", name: "Book Depth" }
    ]
    readonly property string bildName: produkt + "-" + analyse
    // Format 2 = nur der Chart mit Lot Size 100. Ältere Bilder (ganze Seite) nicht zeigen,
    // sondern einmal von selbst neu holen.
    readonly property bool neuesFormat: stand.format === 2
    property bool neuGeholt: false
    readonly property bool hatBild: neuesFormat && stand.bilder !== undefined && stand.bilder[bildName] !== undefined

    readonly property color grund: "#E61B2230"
    readonly property color schrift: "#F2F4F8"
    readonly property color blass: "#A7B0C0"
    readonly property color linie: "#33FFFFFF"
    readonly property color blau: "#2B6CC4"

    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            var aus = String(daten["stdout"] || "");
            if (quelle.indexOf("STAND") >= 0) {
                var teile = aus.split("\n---\n");
                root.heim = teile[0].trim();
                try { root.stand = JSON.parse(teile[1] || "{}"); } catch (e) { root.stand = {}; }
                root.holtGerade = (teile[2] || "").trim() === "laeuft";
                if (!root.neuesFormat && !root.holtGerade && !root.neuGeholt && root.stand.bilder !== undefined) {
                    root.neuGeholt = true;
                    root.ausfuehren("systemctl --user start --no-block cme-sammeln-jetzt.service");
                    root.holtGerade = true;
                }
            }
            shell.disconnectSource(quelle);
        }
    }
    function lesen() {
        shell.connectSource("sh -c 'echo $HOME; echo ---; cat \"$HOME/.local/share/nixos-config/cme/stand.json\" 2>/dev/null; echo; echo ---; "
            + "systemctl --user is-active cme-sammeln.service cme-sammeln-jetzt.service 2>/dev/null | grep -qx active && echo laeuft; true' # STAND " + Date.now());
    }
    function ausfuehren(befehl) { shell.connectSource("sh -c '" + befehl + " >/dev/null 2>&1 &' # " + Date.now()); }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.lesen() }
    Timer { interval: 5000; running: root.holtGerade; repeat: true; onTriggered: root.lesen() }

    function zeitText(s) {
        if (!s) return "";
        var d = new Date(s * 1000);
        return Qt.formatDateTime(d, "dd.MM. hh:mm");
    }

    fullRepresentation: Rectangle {
        Layout.minimumWidth: 280
        Layout.minimumHeight: 220
        Layout.preferredWidth: 820
        Layout.preferredHeight: 560
        color: root.grund
        radius: 14
        border.color: root.linie

        component Knopf: Rectangle {
            id: k
            property string text
            property bool an: false
            signal geklickt()
            implicitWidth: t.implicitWidth + 16
            implicitHeight: 24
            radius: 6
            color: an ? root.blau : (m.containsMouse ? "#33FFFFFF" : "transparent")
            border.color: an ? root.blau : root.linie
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; id: t; anchors.centerIn: parent; text: k.text; color: root.schrift; font.pixelSize: 12; font.bold: k.an }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: k.geklickt() }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; text: "CME Liquidity"; color: root.schrift; font.bold: true; font.pixelSize: 13; Layout.rightMargin: 6 }
                Text {
                    renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    color: root.blass
                    font.pixelSize: 11
                    text: root.holtGerade ? "holt gerade …" : (root.stand.zeit ? "Stand " + root.zeitText(root.stand.zeit) : "")
                }
                Knopf { text: "⟳"; onGeklickt: { root.ausfuehren("systemctl --user start --no-block cme-sammeln-jetzt.service"); root.holtGerade = true; } }
                Knopf { text: "Live"; onGeklickt: root.ausfuehren("cme-liquidity") }
            }
            // Produkte (Indizes, Rohstoffe, Zinsen): bricht um, wenn das Widget schmal ist
            Flow {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: vorgabe.liste
                    delegate: Knopf {
                        required property string modelData
                        text: modelData
                        an: root.produkt === modelData
                        onGeklickt: Plasmoid.configuration.produkt = modelData
                    }
                }
            }
            // Analyse-Knöpfe und Hinweis: brechen um, wenn das Widget schmal ist
            Flow {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: root.analysen
                    delegate: Knopf {
                        required property var modelData
                        text: modelData.name
                        an: root.analyse === modelData.kurz
                        onGeklickt: Plasmoid.configuration.analyse = modelData.kurz
                    }
                }
                Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; color: root.blass; font.pixelSize: 11; height: 24; verticalAlignment: Text.AlignVCenter; leftPadding: 6; text: "1D · Lot Size 100 · Chicago" }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: "white"
                clip: true
                Image {
                    id: bild
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: root.hatBild
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    cache: false
                    asynchronous: true
                    source: root.hatBild && root.heim !== ""
                        ? "file://" + root.heim + "/.local/share/nixos-config/cme/" + root.bildName + ".png?" + root.stand.bilder[root.bildName].zeit
                        : ""
                }
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    spacing: 8
                    visible: !root.hatBild
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        color: "#333"
                        text: root.holtGerade ? "Die Werte werden gerade geholt …"
                            : root.stand.status === "login" ? "Bitte einmal auf „Live“ klicken und bei CME anmelden. Danach holt der PC die Werte jeden Abend um " + vorgabe.zeit + " Uhr von selbst."
                            : (root.stand.fehler && root.stand.fehler[root.bildName]) ? "Der Chart für " + root.produkt + " ließ sich diesmal nicht ausschneiden. Bitte einmal ⟳ drücken. Klappt es wieder nicht: Befehl cme-log ausführen und mir das Ergebnis schicken. Bis dahin zeigt „Live“ die Seite."
                            : "Noch keine Werte für " + root.produkt + ". Der PC holt sie jeden Abend um " + vorgabe.zeit + " Uhr (oder jetzt mit ⟳). Beim ersten Mal: „Live“ öffnen und bei CME anmelden."
                    }
                }
                MouseArea { anchors.fill: parent; enabled: root.hatBild; cursorShape: Qt.PointingHandCursor; onClicked: root.ausfuehren("cme-liquidity") }
            }
        }
    }
}
