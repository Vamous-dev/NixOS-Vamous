// Plasma-Hülle des Aufnahme-Menüs (Symbol neben der Uhr, klappt beim Klick auf).
// Aussehen in AufnahmeMenue.qml, die Aufnahme macht der Befehl screen-record.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    property bool laeuft: false
    property int sekunden: 0
    property string letzte: ""
    Plasmoid.icon: laeuft ? "media-playback-stop" : "media-record"
    Plasmoid.status: laeuft ? PlasmaCore.Types.NeedsAttentionStatus : PlasmaCore.Types.ActiveStatus
    toolTipMainText: laeuft ? "Aufnahme läuft" : "Bildschirm aufnehmen"
    toolTipSubText: laeuft ? "Klick, dann Stopp" : "Bildschirm oder Bereich, mit Ton"

    P5Support.DataSource {
        id: ausfuehren
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            disconnectSource(quelle);
            if (quelle.indexOf("screen-record status") !== 0) { root.abfragen(); return; }
            try {
                var s = JSON.parse(String(daten["stdout"] || "").trim());
                root.laeuft = s.laeuft; root.sekunden = s.sekunden; root.letzte = s.letzte || "";
            } catch (e) { }
        }
    }
    function abfragen() { ausfuehren.connectSource("screen-record status #" + Date.now()); }
    function los(befehl) { ausfuehren.connectSource(befehl + " #" + Date.now()); }
    // Nur abfragen, wenn das Menü offen ist oder eine Aufnahme läuft (sonst passiert nichts)
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.expanded || root.laeuft; onTriggered: root.abfragen() }
    Component.onCompleted: abfragen()

    fullRepresentation: AufnahmeMenue {
        Layout.minimumWidth: 280
        Layout.preferredWidth: 300
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        textFarbe: Kirigami.Theme.textColor
        laeuft: root.laeuft
        sekunden: root.sekunden
        letzte: root.letzte
        bereich: Plasmoid.configuration.bereich
        pcTon: Plasmoid.configuration.pcTon
        mikro: Plasmoid.configuration.mikro
        fuenfMinuten: Plasmoid.configuration.fuenfMinuten
        onOption: (name, wert) => Plasmoid.configuration[name] = wert
        onStarten: {
            var c = Plasmoid.configuration;
            root.los("screen-record start " + (c.bereich ? "pick" : "screen") + (c.pcTon ? " audio" : "") + (c.mikro ? " mic" : "") + (c.fuenfMinuten ? " 5min" : ""));
            root.expanded = false;
        }
        onStoppen: { root.los("screen-record stop"); root.expanded = false; }
        onBefehl: was => {
            if (was === "loom") Qt.openUrlExternally("https://www.loom.com/looms/videos");
            else root.los("screen-record " + was);
            root.expanded = false;
        }
    }
}
