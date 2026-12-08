// A rounded "glass" block of Control Center (lighter than the popup behind it).
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: module

    default property alias contents: layout.data
    property alias spacing: layout.spacing
    property real padding: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
    readonly property color ink: Kirigami.Theme.textColor

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: layout.implicitHeight + padding * 2
    radius: Kirigami.Units.gridUnit
    color: Qt.rgba(ink.r, ink.g, ink.b, 0.075)
    border.width: 1
    border.color: Qt.rgba(ink.r, ink.g, ink.b, 0.07)

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: module.padding
        spacing: Kirigami.Units.smallSpacing * 2
    }
}
