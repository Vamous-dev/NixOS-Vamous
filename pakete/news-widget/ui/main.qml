// Plasma-Hülle von „US-News“. Aussehen steht in NewsAnsicht.qml.
//   Schreibtisch: liegt dauerhaft da (Mini-Programm).
//   Leiste/neben der Uhr: kleines Symbol mit Countdown, Klick klappt auf.
//   Dock-Symbol „US-News“: dasselbe als eigenes Fenster (plasmawindowed).
// Holt NICHTS selbst aus dem Netz: liest nur „news-wecker json“ (Datei auf dem PC).
// Den Feed holt und den Wecker stellt der Hintergrund-Dienst news-wecker.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    readonly property bool imPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
        || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: "nixos-news-wecker"
    preferredRepresentation: imPanel ? compactRepresentation : fullRepresentation
    toolTipMainText: "US-News"
    toolTipSubText: naechste ? naechste.titel + " um " + uhr(naechste.zeit) + " Uhr" : "Keine roten US-News mehr diese Woche"

    property string daten: ""
    property double jetzt: Date.now()
    readonly property string leseBefehl: "news-wecker json"

    readonly property var naechste: {
        try {
            var l = JSON.parse(daten).ereignisse || [];
            for (var i = 0; i < l.length; i++) if (l[i].zeit > jetzt - 120000) return l[i];
        } catch (e) { }
        return null;
    }
    function zwei(n) { return (n < 10 ? "0" : "") + n; }
    function uhr(ms) { var t = new Date(ms); return zwei(t.getHours()) + ":" + zwei(t.getMinutes()); }
    function kurz(ms) {
        var m = Math.ceil((ms - jetzt) / 60000);
        if (m <= 0) return "JETZT";
        if (m < 60) return m + " Min";
        if (m < 600) return Math.floor(m / 60) + ":" + zwei(m % 60) + " h";
        return "";
    }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, d) => {
            if (quelle === root.leseBefehl) {
                if (String(d["stdout"] || "") !== "") root.daten = String(d["stdout"]);
            } else {
                root.laden(); // nach einer Änderung gleich neu anzeigen
            }
            shell.disconnectSource(quelle);
        }
    }
    function laden() { shell.connectSource(leseBefehl) }
    function befehl(text) {
        // Nur harmlose Zeichen durchlassen
        shell.connectSource("news-wecker " + text.replace(/[^A-Za-z0-9 ,._-]/g, "") + " # " + Date.now());
    }
    Timer {
        interval: 30000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: root.laden()
    }
    Timer {
        interval: 15000; repeat: true; running: root.imPanel
        onTriggered: root.jetzt = Date.now()
    }
    onExpandedChanged: if (expanded) laden()

    compactRepresentation: MouseArea {
        id: kompakt
        Layout.minimumWidth: zeile.implicitWidth + 6
        Layout.preferredWidth: zeile.implicitWidth + 6
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        readonly property string rest: root.naechste ? root.kurz(root.naechste.zeit) : ""
        Row {
            id: zeile
            anchors.centerIn: parent
            spacing: 4
            Kirigami.Icon {
                source: "nixos-news-wecker"
                width: Math.min(kompakt.height, 24); height: width
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                visible: kompakt.rest !== ""
                text: kompakt.rest
                anchors.verticalCenter: parent.verticalCenter
                color: kompakt.rest === "JETZT" || (root.naechste && root.naechste.zeit - root.jetzt < 15 * 60000)
                    ? "#FF3B4E" : Kirigami.Theme.textColor
                font.pixelSize: Math.max(11, Math.round(kompakt.height * 0.36))
                font.weight: Font.DemiBold
            }
        }
    }

    fullRepresentation: NewsAnsicht {
        Layout.minimumWidth: 240
        Layout.minimumHeight: 240
        Layout.preferredWidth: 380
        Layout.preferredHeight: 600
        json: root.daten
        rahmen: true
        onBefehl: text => root.befehl(text)
    }
}
