// Plasma-Hülle des Spotify-Menüs (Symbol neben der Uhr, klappt beim Klick auf).
// Alles läuft über den Befehl "spotify-menu" (module/spotify-menue.nix): der
// spielt mit spotify_player im Hintergrund, ganz ohne Spotify-Fenster.
// Abgefragt wird nur, solange das Menü offen ist (alle 2 Sekunden).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-spotify-menue"

    property var stand: ({ angemeldet: true, laeuft: false })
    property var playlists: []
    property bool beschaeftigt: false

    toolTipMainText: stand.laeuft && stand.titel ? stand.titel : "Spotify"
    toolTipSubText: stand.laeuft ? (stand.kuenstler || "") : "Klick: Musik steuern, ohne Spotify-Fenster"

    P5Support.DataSource {
        id: befehl
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => {
            befehl.disconnectSource(quelle);
            var aus = String(daten["stdout"] || "").trim();
            var zeile = aus.split("\n").pop();
            try {
                var j = JSON.parse(zeile);
                if (Array.isArray(j)) root.playlists = j;
                else root.stand = j;
            } catch (e) { }
            if (quelle.indexOf(" status") < 0 && quelle.indexOf(" playlists") < 0) root.beschaeftigt = false;
        }
    }
    function ausfuehren(args) {
        if (args !== "status" && args !== "playlists") root.beschaeftigt = true;
        // Zeitstempel: gleicher Befehl zweimal hintereinander geht so auch
        befehl.connectSource("spotify-menu " + args + " # " + Date.now());
    }

    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: root.expanded
        onTriggered: if (!root.beschaeftigt) root.ausfuehren("status")
    }

    fullRepresentation: SpotifyMenue {
        Layout.minimumWidth: 320
        Layout.minimumHeight: implicitHeight
        Layout.preferredWidth: 340
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        textFarbe: Kirigami.Theme.textColor
        stand: root.stand
        playlists: root.playlists
        beschaeftigt: root.beschaeftigt
        onAktion: a => root.ausfuehren(a)
    }
}
