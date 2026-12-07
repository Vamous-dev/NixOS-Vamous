// Plasma-Hülle der Befehls-Notiz. Das Aussehen steht in Notiz.qml.
// Speichert To-dos, Notizen und Trade-Kommentare in den Widget-Einstellungen
// (~/.config/plasma-org.kde.plasma.desktop-appletsrc), liest die Trades aus
// ~/Videos/Trades/trades.jsonl (schreibt der Dienst trade-aufnahme).
// Tabs: 0 Befehle, 1 Shortcuts, 2 Notizen, 3 Trades
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string tradesText: ""
    property string tradeOrdner: ""
    readonly property string leseBefehl: "sh -c 'echo \"$HOME/Videos/Trades\"; tail -n 500 \"$HOME/Videos/Trades/trades.jsonl\" 2>/dev/null; true'"

    P5Support.DataSource {
        id: leser
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            var aus = String(daten["stdout"] || "");
            var i = aus.indexOf("\n");
            root.tradeOrdner = i >= 0 ? aus.substring(0, i) : aus.trim();
            root.tradesText = i >= 0 ? aus.substring(i + 1) : "";
            leser.disconnectSource(quelle);
        }
    }
    // Trades neu einlesen: nur solange der Tab "Trades" offen ist, alle 10 Sekunden.
    // Sonst läuft im Hintergrund nichts (kein Timer, keine Abfrage).
    Timer {
        interval: 10000; repeat: true; triggeredOnStart: true
        running: Plasmoid.configuration.tab === 3
        onTriggered: leser.connectSource(root.leseBefehl)
    }

    fullRepresentation: Notiz {
        Layout.minimumWidth: 280
        Layout.minimumHeight: 240
        Layout.preferredWidth: 440
        Layout.preferredHeight: 820
        tab: Plasmoid.configuration.tab
        todosJson: Plasmoid.configuration.todos
        zuJson: Plasmoid.configuration.zugeklappt
        notizenText: Plasmoid.configuration.notizen
        tradeNotizenJson: Plasmoid.configuration.tradeNotizen
        tradesText: root.tradesText
        tradeOrdner: root.tradeOrdner
        onTodosAendern: json => Plasmoid.configuration.todos = json
        onZuAendern: json => Plasmoid.configuration.zugeklappt = json
        onNotizenAendern: text => Plasmoid.configuration.notizen = text
        onTradeNotizenAendern: json => Plasmoid.configuration.tradeNotizen = json
        onTabAendern: t => Plasmoid.configuration.tab = t
    }
}
