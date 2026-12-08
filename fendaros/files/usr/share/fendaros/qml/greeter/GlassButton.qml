// A round glass button with an icon and a small caption (Sleep, Restart, ...).
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.AbstractButton {
    id: button

    property string iconName
    property real size: 46

    implicitWidth: Math.max(size, caption.implicitWidth)
    implicitHeight: size + caption.implicitHeight + 8
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.name: text

    Rectangle {
        id: circle
        anchors.horizontalCenter: parent.horizontalCenter
        width: button.size
        height: width
        radius: width / 2
        color: Qt.rgba(1, 1, 1, button.down ? 0.30 : (button.hovered || button.visualFocus ? 0.22 : 0.13))
        border.width: button.visualFocus ? 2 : 1
        border.color: button.visualFocus ? "#a78bfa" : Qt.rgba(1, 1, 1, 0.22)
        scale: button.down ? 0.94 : 1
        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on scale { NumberAnimation { duration: 120 } }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(button.size * 0.46)
            height: width
            source: button.iconName
            isMask: true
            color: "white"
        }
    }

    Text {
        id: caption
        anchors.top: circle.bottom
        anchors.topMargin: 7
        anchors.horizontalCenter: parent.horizontalCenter
        text: button.text.replace("&", "")
        color: Qt.rgba(1, 1, 1, 0.86)
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
