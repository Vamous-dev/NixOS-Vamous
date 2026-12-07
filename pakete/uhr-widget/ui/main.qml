// Uhr für die Leiste (ersetzt KDEs eigene Uhr): unten Uhrzeit und Datum,
// beim Klick Städte mit Abstand zu UTC/GMT (Plus-Knopf für weitere), das Wetter
// (Vormittag bis Abend oder 3 Tage) und der Kalender.
// Zeiten kommen von KDEs Zeit-Dienst (kennt alle Zeitzonen und Sommerzeit).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.workspace.calendar as PlasmaCalendar
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property var zonen: {
        var z = Plasmoid.configuration.zonen || [], r = [];
        for (var i = 0; i < z.length; i++) if (String(z[i]) !== "") r.push(String(z[i]));
        return r;
    }
    readonly property var lokal: zeit.data["Local"]
    readonly property date jetzt: lokal && lokal["DateTime"] ? lokal["DateTime"] : new Date()

    P5Support.DataSource {
        id: zeit
        engine: "time"
        connectedSources: ["Local"].concat(root.zonen)
        interval: 60000
        intervalAlignment: P5Support.Types.AlignToMinute
    }
    function offsets() {
        var o = {};
        for (var i = 0; i < zonen.length; i++) {
            var d = zeit.data[zonen[i]];
            if (d && d["Offset"] !== undefined) o[zonen[i]] = d["Offset"];
        }
        return o;
    }
    function zwei(n) { return (n < 10 ? "0" : "") + n; }

    toolTipMainText: Qt.formatDate(jetzt, "dddd, d. MMMM yyyy")
    toolTipSubText: "Klick: Städte, Wetter und Kalender"

    compactRepresentation: MouseArea {
        id: kompakt
        Layout.minimumWidth: spalte.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        Column {
            id: spalte
            anchors.centerIn: parent
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter
                text: root.zwei(root.jetzt.getHours()) + ":" + root.zwei(root.jetzt.getMinutes())
                color: Kirigami.Theme.textColor; font.pixelSize: Math.round(kompakt.height * 0.48); font.weight: Font.DemiBold; lineHeight: 0.8 }
            Text { renderType: Screen.devicePixelRatio % 1 !== 0 ? Text.QtRendering : Text.NativeRendering; anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.jetzt, "dd.MM.yy")
                color: Kirigami.Theme.textColor; font.pixelSize: Math.round(kompakt.height * 0.40); font.weight: Font.Medium; lineHeight: 0.8 }
        }
    }

    fullRepresentation: Popup {
        Layout.minimumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        jetzt: root.jetzt
        lokalOffset: root.lokal && root.lokal["Offset"] !== undefined ? root.lokal["Offset"] : 3600
        lokalName: root.lokal && root.lokal["Timezone City"] ? root.lokal["Timezone City"] : "Hier"
        zonen: root.zonen
        offsets: { root.jetzt; return root.offsets(); }
        text: Kirigami.Theme.textColor
        blass: Kirigami.Theme.disabledTextColor
        grund: Kirigami.Theme.backgroundColor
        onZoneHinzu: z => {
            var l = root.zonen.slice();
            if (l.indexOf(z) < 0) l.push(z);
            Plasmoid.configuration.zonen = l;
        }
        onZoneWeg: z => Plasmoid.configuration.zonen = root.zonen.filter(function (x) { return x !== z; })
        lage: Plasmoid.configuration.lage
        gespeicherteDaten: Plasmoid.configuration.letzteDaten
        wetterAnsicht: Plasmoid.configuration.wetterAnsicht
        onWetterAnsichtAendern: a => Plasmoid.configuration.wetterAnsicht = a
        onLageAendern: l => Plasmoid.configuration.lage = l
        onDatenSpeichern: d => Plasmoid.configuration.letzteDaten = d
        kalender: Component {
            PlasmaCalendar.MonthView {
                borderOpacity: 0.25
                today: root.jetzt
                firstDayOfWeek: 1
                showWeekNumbers: true
            }
        }
    }
}
