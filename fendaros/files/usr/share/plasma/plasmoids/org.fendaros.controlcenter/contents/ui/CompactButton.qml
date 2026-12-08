// The top bar button: macOS Tahoe's "two switches" Control Center symbol.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

MouseArea {
    id: button

    property bool wasExpanded: false

    Layout.minimumWidth: Math.round(Kirigami.Units.gridUnit * 1.7)
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Layout.fillHeight: true

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    onPressed: wasExpanded = root.expanded
    onClicked: root.expanded = !wasExpanded

    // Rounded highlight while hovered or open, like the menu bar on a Mac.
    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: Math.min(parent.height - 4, Kirigami.Units.gridUnit * 1.25)
        radius: height / 2
        color: Kirigami.Theme.textColor
        opacity: root.expanded ? 0.2 : (button.containsMouse ? 0.1 : 0)
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    SwitchesGlyph {
        anchors.centerIn: parent
        size: Math.round(Kirigami.Units.gridUnit * 0.9)
        color: Kirigami.Theme.textColor
    }
}
