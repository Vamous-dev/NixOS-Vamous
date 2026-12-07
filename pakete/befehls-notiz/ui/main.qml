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

    // ── Abgleich des Notizen-Tabs mit Standard Notes (nur wenn eingeschaltet) ──
    // Der Helfer notizen-abgleich fasst nur die Notiz "PC-Notizblock" an. Gibt es
    // ihn nicht (Schalter notizenAbgleich aus), passiert hier gar nichts.
    property bool abgleichAktiv: false
    property bool abgleichLaeuft: false
    property string abgleichGesendet: ""
    property string abgleichStatus: ""
    function abgleichen() {
        if (!abgleichAktiv || abgleichLaeuft) return;
        var text = Plasmoid.configuration.notizen;
        var kodiert = encodeURIComponent(text).replace(/'/g, "%27");
        if (kodiert.length > 100000) { abgleichStatus = "Standard Notes: Text zu lang"; return; }
        abgleichLaeuft = true; abgleichGesendet = text;
        abgleicher.connectSource("notizen-abgleich abgleich '" + kodiert + "' #" + Date.now());
    }
    P5Support.DataSource {
        id: abgleicher
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            abgleicher.disconnectSource(quelle);
            var a = null;
            try { a = JSON.parse(String(daten["stdout"] || "").trim()); } catch (e) { }
            if (quelle.indexOf("notizen-abgleich status") === 0) {
                root.abgleichGeprueft = true;
                root.abgleichAktiv = !!(a && a.aktiv);
                if (!root.abgleichAktiv) return;
                root.abgleichStatus = a.verbunden ? "Standard Notes …" : "Standard Notes: notes-connect";
                if (a.verbunden) root.abgleichen();
                return;
            }
            root.abgleichLaeuft = false;
            if (!a) { root.abgleichStatus = "Standard Notes: Fehler"; return; }
            if (!a.ok) {
                root.abgleichStatus = a.verbunden === false ? "Standard Notes: notes-connect" : "Standard Notes: Fehler";
                if (a.fehler) console.warn("notizen-abgleich:", a.fehler);
                return;
            }
            root.abgleichStatus = "Standard Notes ✓ " + a.zeit;
            var jetzt = Plasmoid.configuration.notizen;
            if (a.geaendert) {
                // inzwischen weitergetippt? Dann beides behalten, sonst die neue Fassung nehmen
                Plasmoid.configuration.notizen = jetzt === root.abgleichGesendet ? a.text
                    : jetzt.replace(/\n+$/, "") + "\n\n----- vom Handy -----\n" + a.text;
            }
            if (Plasmoid.configuration.notizen !== a.text) nachTippen.restart();
        }
    }
    // 20 Sekunden nach dem letzten Tippen senden
    Timer { id: nachTippen; interval: 20000; onTriggered: root.abgleichen() }
    property string notizenJetzt: Plasmoid.configuration.notizen
    onNotizenJetztChanged: if (abgleichAktiv) nachTippen.restart()
    property int tabJetzt: Plasmoid.configuration.tab
    onTabJetztChanged: if (tabJetzt === 2) abgleichen()
    // Immer verbunden: beim Start und beim Öffnen des Tabs "Notizen" abgleichen, dann
    // alle 5 Minuten (Tab offen) bzw. alle 15 Minuten (Tab zu). Ist der Abgleich
    // ausgeschaltet, wird nur einmal beim Start nachgesehen.
    property bool abgleichGeprueft: false
    Timer {
        interval: Plasmoid.configuration.tab === 2 ? 300000 : 900000
        repeat: true; triggeredOnStart: true
        running: !root.abgleichGeprueft || root.abgleichAktiv
        onTriggered: root.abgleichAktiv ? root.abgleichen() : abgleicher.connectSource("notizen-abgleich status #" + Date.now())
    }

    fullRepresentation: Notiz {
        notizenAbgleich: root.abgleichAktiv ? root.abgleichStatus : ""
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
