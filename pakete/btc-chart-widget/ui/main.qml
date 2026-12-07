// Live-Chart auf dem Schreibtisch: liegt hinter allen Fenstern wie ein Hintergrund,
// lässt sich aber anklicken, zoomen (Mausrad), verschieben und umstellen.
// Welche Seite: btcChartAdresse (eigene Seite) oder TradingView-Chart mit
// btcChartSymbol / btcChartZeitrahmen (einstellungen.nix).
import QtQuick
import QtQuick.Layouts
import QtWebEngine // Pfad dazu: module/plasma-webengine.nix
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // werden beim Bauen eingesetzt: eigene Seite (btcChartAdresse, leer = keine)
    // bzw. der TradingView-Chart als HTML. Das HTML bekommt eine https-Herkunft,
    // weil Chart-Widgets aus einer lokalen Datei (file://) oft nicht laden.
    readonly property string startseite: @STARTSEITE@
    readonly property string seitenHtml: @SEITENHTML@

    // Das Chart liegt UNTER den anderen Schreibtisch-Widgets (Uhren, Wetter, Notizen),
    // obwohl es den ganzen Bildschirm füllt: den eigenen Rahmen nach hinten legen.
    function nachHinten() {
        var p = root;
        while (p && p.parent) {
            if (String(p.parent).indexOf("AppletsLayout") >= 0) { p.z = -1000; return; }
            p = p.parent;
        }
    }
    Component.onCompleted: Qt.callLater(nachHinten)

    fullRepresentation: Item {
        Layout.minimumWidth: 400
        Layout.minimumHeight: 300
        Layout.preferredWidth: 1600
        Layout.preferredHeight: 900

        WebEngineView {
            id: ansicht
            anchors.fill: parent
            Component.onCompleted: {
                if (root.startseite !== "") ansicht.url = root.startseite;
                else ansicht.loadHtml(root.seitenHtml, "https://chart.nixos-vamous.local/");
            }
            backgroundColor: "#131722"
            // eigenes, dauerhaftes Profil: Einstellungen/Anmeldung bei TradingView bleiben
            profile: WebEngineProfile {
                storageName: "btc-chart"
                offTheRecord: false
                persistentCookiesPolicy: WebEngineProfile.AllowPersistentCookies
                httpCacheType: WebEngineProfile.DiskHttpCache
            }
            settings.localContentCanAccessRemoteUrls: true
            settings.javascriptCanOpenWindows: true
            // Links, die ein neues Fenster wollen, im normalen Browser (Brave) öffnen
            onNewWindowRequested: function (anfrage) {
                Qt.openUrlExternally(anfrage.requestedUrl);
            }
            // abgestürzte Seite nach 5 Sekunden neu laden
            onRenderProcessTerminated: neuLaden.start()
            Timer {
                id: neuLaden
                interval: 5000
                onTriggered: {
                    if (root.startseite !== "") ansicht.reload();
                    else ansicht.loadHtml(root.seitenHtml, "https://chart.nixos-vamous.local/");
                }
            }
        }
    }
}
