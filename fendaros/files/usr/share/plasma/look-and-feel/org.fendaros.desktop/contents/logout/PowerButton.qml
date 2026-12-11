// A big round glass button with a caption (Sleep, Restart, Shut Down...).
// The main choice is filled with FendarOS violet.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import "timer.js" as AutoTriggerTimer

T.AbstractButton {
    id: button

    property string iconName
    property bool primary: false
    property real size: Math.round(Kirigami.Units.gridUnit * 3.6)

    implicitWidth: Math.max(size + 24, caption.implicitWidth)
    implicitHeight: size + caption.implicitHeight + 10
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text

    Rectangle {
        id: circle
        anchors.horizontalCenter: parent.horizontalCenter
        width: button.size
        height: width
        radius: width / 2
        color: button.primary
               ? (button.down ? Qt.darker(Kirigami.Theme.highlightColor, 1.25) : (button.hovered ? Qt.lighter(Kirigami.Theme.highlightColor, 1.15) : Kirigami.Theme.highlightColor))
               : Qt.rgba(1, 1, 1, button.down ? 0.3 : (button.hovered || button.activeFocus ? 0.22 : 0.12))
        border.width: button.activeFocus ? 2 : 1
        border.color: button.activeFocus ? "white" : Qt.rgba(1, 1, 1, button.primary ? 0.35 : 0.2)
        scale: button.down ? 0.94 : (button.hovered ? 1.04 : 1)
        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(button.size * 0.42)
            height: width
            source: button.iconName
            isMask: true
            color: "white"
        }
    }

    Text {
        id: caption
        anchors.top: circle.bottom
        anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        text: button.text
        color: Qt.rgba(1, 1, 1, button.hovered || button.activeFocus || button.primary ? 1 : 0.8)
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: Font.Medium
    }

    Keys.onPressed: AutoTriggerTimer.cancelAutoTrigger()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
