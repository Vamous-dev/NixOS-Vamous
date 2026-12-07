// Plasma-Hülle des Kalender-Widgets. Aussehen steht in Kalender.qml.
// Die Termine holt das Hilfsprogramm kalender-abruf (nur lesen) aus dem
// Freigabe-Link; der Link liegt nur auf diesem PC (~/.config/nixos-config).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string datenJson: ""
    property bool laedt: false

    P5Support.DataSource {
        id: befehl
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            if (quelle.indexOf("kalender-abruf") === 0) {
                var aus = String(daten["stdout"] || "").trim();
                if (aus !== "") root.datenJson = aus;
                root.laedt = false;
            }
            befehl.disconnectSource(quelle);
        }
    }
    // Sonderzeichen sicher an die Befehlszeile übergeben: alles außer Buchstaben/Ziffern als %XX
    function sicher(text) {
        return encodeURIComponent(text).replace(/[!'()*~]/g, function (z) { return "%" + z.charCodeAt(0).toString(16).toUpperCase(); });
    }
    function abrufen() { laedt = true; befehl.connectSource("kalender-abruf #" + Date.now()); }

    Component.onCompleted: { befehl.connectSource("kalender-abruf --cache"); erster.start(); }
    Timer { id: erster; interval: 4000; onTriggered: root.abrufen() }
    // alle 15 Minuten neu holen (ein kurzer Aufruf, sonst läuft nichts)
    Timer { interval: 15 * 60 * 1000; running: true; repeat: true; onTriggered: root.abrufen() }

    fullRepresentation: Kalender {
        Layout.minimumWidth: 320
        Layout.minimumHeight: 300
        Layout.preferredWidth: 560
        Layout.preferredHeight: 600
        datenJson: root.datenJson
        laedt: root.laedt
        ansicht: Plasmoid.configuration.ansicht
        erinnerung: Plasmoid.configuration.erinnerung
        gemeldetJson: Plasmoid.configuration.gemeldet
        onAnsichtAendern: a => Plasmoid.configuration.ansicht = a
        onErinnerungAendern: m => Plasmoid.configuration.erinnerung = m
        onGemeldetAendern: j => Plasmoid.configuration.gemeldet = j
        onAbrufen: root.abrufen()
        onLinkSetzen: link => { root.laedt = true; befehl.connectSource("kalender-abruf --link " + root.sicher(link)); }
        onMelden: (titel, text) => befehl.connectSource("kalender-melden " + root.sicher(titel) + " " + root.sicher(text) + " #" + Date.now())
    }
}
