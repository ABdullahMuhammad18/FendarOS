// The round on/off button of a Control Center item (violet when on).
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: circle

    property bool checked: false
    property string iconName
    property string fallbackIcon: ""
    property string drawnSymbol: ""    // "contrast": a half-filled circle (Dark Mode)
    property real size: Kirigami.Units.gridUnit * 1.75
    readonly property color ink: Kirigami.Theme.textColor
    readonly property color symbolColor: checked ? "white" : ink
    signal clicked()

    width: size
    height: size
    radius: size / 2
    opacity: enabled ? 1 : 0.45
    color: checked ? Kirigami.Theme.highlightColor
                   : Qt.rgba(ink.r, ink.g, ink.b, area.containsMouse ? 0.2 : 0.13)
    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

    Kirigami.Icon {
        visible: circle.drawnSymbol === ""
        anchors.centerIn: parent
        width: Kirigami.Units.iconSizes.small
        height: width
        source: circle.iconName
        fallback: circle.fallbackIcon
        isMask: true
        color: circle.symbolColor
    }

    ContrastGlyph {
        visible: circle.drawnSymbol === "contrast"
        anchors.centerIn: parent
        size: Kirigami.Units.iconSizes.small
        color: circle.symbolColor
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: circle.clicked()
    }

    scale: area.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
}
