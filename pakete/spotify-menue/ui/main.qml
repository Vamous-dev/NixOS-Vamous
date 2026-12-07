// Plasma-Hülle des Spotify-Menüs (Symbol neben der Uhr, klappt beim Klick auf).
// Liest die offizielle Spotify-App über MPRIS (dieselbe Schnittstelle wie die
// Medien-Steuerung von KDE). Aussehen und Knöpfe stehen in SpotifyMenue.qml.
// Läuft nichts im Hintergrund: Spotify selbst startet erst beim Klick.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.icon: "nixos-spotify-menue"

    // Der Spotify-Player (oder null, wenn Spotify nicht läuft)
    property var spieler: null
    readonly property bool laeuft: spieler !== null
    readonly property bool spielt: laeuft && spieler.playbackStatus === Mpris.PlaybackStatus.Playing

    toolTipMainText: laeuft && spieler.track ? spieler.track : "Spotify"
    toolTipSubText: laeuft ? (spieler.artist || "Spotify läuft") : "Klick: Spotify öffnen"

    Mpris.Mpris2Model { id: alleSpieler }
    Instantiator {
        id: suche
        model: alleSpieler
        delegate: QtObject {
            required property var container
            required property string desktopEntry
            required property string identity
            required property bool isMultiplexer
            readonly property bool istSpotify: !isMultiplexer
                && (desktopEntry === "spotify" || identity.toLowerCase().indexOf("spotify") >= 0)
            onIstSpotifyChanged: Qt.callLater(root.neuSuchen)
        }
        onObjectAdded: root.neuSuchen()
        onObjectRemoved: Qt.callLater(root.neuSuchen)
    }
    function neuSuchen() {
        var gefunden = null;
        for (var i = 0; i < suche.count; i++) {
            var o = suche.objectAt(i);
            if (o && o.istSpotify) { gefunden = o.container; break; }
        }
        spieler = gefunden;
    }

    // Spotify starten bzw. nach vorne holen. Ein zweiter Start holt das
    // laufende Fenster nach vorne (Spotify läuft immer nur einmal).
    P5Support.DataSource {
        id: starter
        engine: "executable"
        connectedSources: []
        onNewData: (quelle, daten) => starter.disconnectSource(quelle)
    }
    function oeffnen() {
        if (laeuft && spieler.canRaise) spieler.Raise();
        else starter.connectSource("sh -c 'spotify >/dev/null 2>&1 &'");
        root.expanded = false;
    }

    fullRepresentation: SpotifyMenue {
        Layout.minimumWidth: 300
        Layout.minimumHeight: implicitHeight
        Layout.preferredWidth: 320
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        textFarbe: Kirigami.Theme.textColor
        laeuft: root.laeuft
        spielt: root.spielt
        titel: root.laeuft ? root.spieler.track : ""
        kuenstler: root.laeuft ? root.spieler.artist : ""
        cover: root.laeuft ? root.spieler.artUrl : ""
        onZurueck: if (root.laeuft) root.spieler.Previous()
        onPause: if (root.laeuft) root.spieler.PlayPause()
        onWeiter: if (root.laeuft) root.spieler.Next()
        onOeffnen: root.oeffnen()
    }
}
