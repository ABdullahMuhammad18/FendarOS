// A rounded text button (Cancel, Shut Down) like the buttons of a Mac dialog.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import "timer.js" as AutoTriggerTimer

T.AbstractButton {
    id: button

    property bool primary: false

    implicitWidth: Math.max(112, label.implicitWidth + 40)
    implicitHeight: 36
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text

    background: Rectangle {
        radius: height / 2
        color: button.primary
               ? (button.down ? Qt.darker(Kirigami.Theme.highlightColor, 1.25) : (button.hovered ? Qt.lighter(Kirigami.Theme.highlightColor, 1.15) : Kirigami.Theme.highlightColor))
               : Qt.rgba(1, 1, 1, button.down ? 0.26 : (button.hovered ? 0.2 : 0.13))
        border.width: button.activeFocus ? 2 : 1
        border.color: button.activeFocus ? "white" : Qt.rgba(1, 1, 1, 0.18)
        Behavior on color { ColorAnimation { duration: 140 } }
    }

    contentItem: Text {
        id: label
        text: button.text
        color: "white"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }

    Keys.onPressed: AutoTriggerTimer.cancelAutoTrigger()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
