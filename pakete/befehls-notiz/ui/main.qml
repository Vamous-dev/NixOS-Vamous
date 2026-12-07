// Plasma-Hülle der Befehls-Notiz. Das Aussehen steht in Notiz.qml.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: Notiz {
        Layout.minimumWidth: 280
        Layout.minimumHeight: 240
        Layout.preferredWidth: 440
        Layout.preferredHeight: 820
        todosJson: Plasmoid.configuration.todos
        zuJson: Plasmoid.configuration.zugeklappt
        onTodosAendern: json => Plasmoid.configuration.todos = json
        onZuAendern: json => Plasmoid.configuration.zugeklappt = json
    }
}
