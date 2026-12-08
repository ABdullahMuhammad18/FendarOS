// A wide, rounded slider with the symbol inside, like Control Center on a Mac.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Slider {
    id: control

    property string iconName
    property string fallbackIcon: ""
    readonly property color ink: Kirigami.Theme.textColor
    readonly property real track: Math.round(Kirigami.Units.gridUnit * 1.45)
    readonly property real fillWidth: handleItem.x + handleItem.width
    signal iconClicked()

    implicitWidth: Kirigami.Units.gridUnit * 12
    implicitHeight: track
    from: 0
    to: 100
    stepSize: 1
    wheelEnabled: true
    live: true

    background: Rectangle {
        width: control.availableWidth
        height: control.track
        y: (control.height - height) / 2
        radius: height / 2
        color: Qt.rgba(control.ink.r, control.ink.g, control.ink.b, 0.14)

        Rectangle {
            width: control.fillWidth
            height: parent.height
            radius: height / 2
            color: "white"
            opacity: control.enabled ? 0.95 : 0.5
        }
    }

    // The symbol sits on the white knob/bar at the left end, above everything.
    Kirigami.Icon {
        z: 10
        x: control.leftPadding + Math.round((control.track - width) / 2)
        y: Math.round((control.height - height) / 2)
        width: Kirigami.Units.iconSizes.small
        height: width
        source: control.iconName
        fallback: control.fallbackIcon
        isMask: true
        color: "#3a3a3c"

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            onClicked: control.iconClicked()
        }
    }

    handle: Rectangle {
        id: handleItem
        x: control.visualPosition * (control.availableWidth - width)
        y: (control.height - height) / 2
        width: control.track
        height: control.track
        radius: width / 2
        color: "white"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.12)
    }
}
