// CME Liquidity Tool direkt auf dem Schreibtisch: die Webseite von CME Group in
// einem Widget (Qt WebEngine, eigenes Profil „cme-liquiditaet“, kein Brave).
// - Login bleibt gespeichert (einmal mit dem kostenlosen CME-Konto anmelden).
// - Menge (QTY / Lot Size) wird beim Laden auf den Wunschwert gesetzt (menge.js).
// - Oben eine schmale Leiste: Startseite, neu laden, kleiner/größer.
// Nur Qt, ohne Plasma: so lässt es sich auch außerhalb von Plasma testen.
// Inoffiziell, kein Produkt von CME Group.
import QtQuick
import QtQuick.Layouts
import QtWebEngine // Pfad dazu: module/plasma-webengine.nix

Rectangle {
    id: ansicht
    property url startseite: "https://www.cmegroup.com/tools-information/cme-liquidity-tool.html"
    property url vorgabeSkript: Qt.resolvedUrl("vorgabe.js") // window.__nixosMengeWert = 100
    property url mengenSkript: Qt.resolvedUrl("menge.js")
    property real zoom: 0.8
    signal zoomGeaendert(real z)

    readonly property color grund: "#E61B2230"
    readonly property color schrift: "#F2F4F8"
    readonly property color blass: "#A7B0C0"
    readonly property color linie: "#33FFFFFF"

    color: grund
    radius: 14
    border.color: linie
    clip: true

    function istCme(u) {
        var m = String(u).match(/^https?:\/\/([^\/:]+)/i);
        if (!m) return false;
        var h = m[1].toLowerCase();
        return h === "cmegroup.com" || h.endsWith(".cmegroup.com");
    }

    WebEngineProfile {
        id: profil
        storageName: "cme-liquiditaet"
        offTheRecord: false
        persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
        httpCacheType: WebEngineProfile.DiskHttpCache
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 4

        // ── schmale Leiste oben ──
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            spacing: 4
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                text: "CME Liquidity"
                color: ansicht.schrift
                font.bold: true
                font.pixelSize: 13
            }
            Text {
                renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                Layout.fillWidth: true
                text: web.loading ? "lädt …" : ""
                color: ansicht.blass
                font.pixelSize: 11
                elide: Text.ElideRight
            }
            Repeater {
                model: [
                    { zeichen: "⌂", tipp: "Startseite", tun: function () { web.url = ansicht.startseite; } },
                    { zeichen: "⟳", tipp: "Neu laden", tun: function () { web.reload(); } },
                    { zeichen: "−", tipp: "Kleiner", tun: function () { ansicht.zoomSetzen(ansicht.zoom - 0.1); } },
                    { zeichen: "+", tipp: "Größer", tun: function () { ansicht.zoomSetzen(ansicht.zoom + 0.1); } }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: 26; height: 22; radius: 6
                    color: maus.containsMouse ? "#33FFFFFF" : "transparent"
                    Text {
                        renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering
                        anchors.centerIn: parent
                        text: modelData.zeichen
                        color: ansicht.schrift
                        font.pixelSize: 14
                    }
                    MouseArea {
                        id: maus
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: modelData.tun()
                    }
                }
            }
        }

        WebEngineView {
            id: web
            Layout.fillWidth: true
            Layout.fillHeight: true
            profile: profil
            zoomFactor: ansicht.zoom
            url: ansicht.startseite
            settings.javascriptCanOpenWindows: true
            settings.focusOnNavigationEnabled: false
            Component.onCompleted: {
                var vorgabe = WebEngine.script();
                vorgabe.name = "menge-vorgabe";
                vorgabe.sourceUrl = ansicht.vorgabeSkript;
                vorgabe.injectionPoint = WebEngineScript.DocumentCreation;
                vorgabe.worldId = WebEngineScript.MainWorld;
                vorgabe.runsOnSubFrames = true;
                var menge = WebEngine.script();
                menge.name = "menge";
                menge.sourceUrl = ansicht.mengenSkript;
                menge.injectionPoint = WebEngineScript.DocumentReady;
                menge.worldId = WebEngineScript.MainWorld;
                menge.runsOnSubFrames = true;
                userScripts.insert(vorgabe);
                userScripts.insert(menge);
            }
            // Links in neuem Fenster: CME-Seiten hier im Widget, alles andere im Browser
            onNewWindowRequested: anfrage => {
                if (ansicht.istCme(anfrage.requestedUrl)) web.url = anfrage.requestedUrl;
                else Qt.openUrlExternally(anfrage.requestedUrl);
            }
            onFeaturePermissionRequested: (adresse, art) => web.grantFeaturePermission(adresse, art, false)
            onContextMenuRequested: anfrage => anfrage.accepted = false // kein Browser-Menü im Widget
        }
    }

    function zoomSetzen(z) {
        z = Math.round(Math.max(0.5, Math.min(1.5, z)) * 10) / 10;
        ansicht.zoom = z;
        ansicht.zoomGeaendert(z);
    }
}
