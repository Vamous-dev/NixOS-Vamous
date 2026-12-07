// Plasma-Hülle des Wecker-Menüs (Symbol neben der Uhr, klappt beim Klick auf).
// Aussehen in WeckerMenue.qml, die Arbeit macht der Befehl wecker-sync.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    property var daten: ({ wecker: [], klingelt: "", link: "", kanal: "", qr: "" })
    property string meldung: ""
    property int leerenNr: 0
    readonly property bool klingelt: daten.klingelt !== ""
    Plasmoid.icon: klingelt ? "alarm-symbolic" : "chronometer"
    Plasmoid.status: klingelt ? PlasmaCore.Types.NeedsAttentionStatus : PlasmaCore.Types.ActiveStatus
    toolTipMainText: klingelt ? "Wecker klingelt" : "Wecker (PC + Handy)"
    toolTipSubText: klingelt ? daten.klingelt
        : (daten.wecker.length ? "Nächster: " + daten.wecker[0].tag + " " + daten.wecker[0].zeit + " " + daten.wecker[0].title : "Kein Wecker gestellt")

    // Text sicher an die Shell geben
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }

    P5Support.DataSource {
        id: ausfuehren
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, d) => {
            disconnectSource(quelle);
            var aus = String(d["stdout"] || "").trim();
            if (quelle.indexOf("wecker-sync menue") === 0) {
                try { root.daten = JSON.parse(aus); } catch (e) { }
                return;
            }
            if (quelle.indexOf("wecker-sync neu") === 0) {
                try {
                    var r = JSON.parse(aus);
                    root.meldung = r.ok ? "✓ Gestellt für " + r.zeit + " (PC + Handy)" : r.fehler;
                    if (r.ok) root.leerenNr++;
                } catch (e) { root.meldung = "Hat nicht geklappt."; }
            }
            root.abfragen();
        }
    }
    function abfragen() { ausfuehren.connectSource("wecker-sync menue #" + Date.now()); }
    function los(befehl) { ausfuehren.connectSource(befehl + " #" + Date.now()); }

    // Sparsam: alle 2 s nur bei offenem Menü oder während es klingelt, sonst jede Minute
    Timer { interval: (root.expanded || root.klingelt) ? 2000 : 60000; repeat: true; running: true; onTriggered: root.abfragen() }
    Component.onCompleted: abfragen()
    onExpandedChanged: if (expanded) { meldung = ""; abfragen(); }

    fullRepresentation: Item {
        Layout.minimumWidth: 320
        Layout.preferredWidth: 340
        Layout.minimumHeight: inhalt.implicitHeight
        Layout.preferredHeight: inhalt.implicitHeight
        Layout.maximumHeight: inhalt.implicitHeight
        WeckerMenue {
            id: inhalt
            anchors.fill: parent
            textFarbe: Kirigami.Theme.textColor
            daten: root.daten
            meldung: root.meldung
            leerenNr: root.leerenNr
            onStellen: (zeit, text) => root.los("wecker-sync neu " + root.q(zeit) + " " + root.q(text))
            onLoeschen: id => root.los("wecker-sync remove --id " + root.q(id))
            onAus: root.los("wecker-sync aus")
            onNeuerKanal: { root.los("wecker-sync neuer-kanal"); root.meldung = "✓ Neuer Kanal. Am Handy alten Kanal löschen, neuen Code scannen."; }
            onTest: { root.los("wecker-sync test"); root.meldung = "✓ Test-Wecker in 20 Sekunden"; }
        }
    }
}
