// A small rounded button with text and an arrow ("All apps ›", "‹ Back").
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

MouseArea {
    id: pill

    property string text
    property string iconName
    property bool iconFirst: false
    readonly property color ink: Kirigami.Theme.textColor

    implicitWidth: row.implicitWidth + Kirigami.Units.largeSpacing * 2
    implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.6)
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    activeFocusOnTab: true
    Keys.onReturnPressed: clicked(null)
    Keys.onSpacePressed: clicked(null)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, pill.pressed ? 0.16 : (pill.containsMouse || pill.activeFocus ? 0.12 : 0.07))
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing
        layoutDirection: pill.iconFirst ? Qt.RightToLeft : Qt.LeftToRight

        PC3.Label {
            text: pill.text
            font: Kirigami.Theme.smallFont
        }
        Kirigami.Icon {
            implicitWidth: Kirigami.Units.iconSizes.small
            implicitHeight: implicitWidth
            source: pill.iconName
            isMask: true
            color: pill.ink
        }
    }
}
