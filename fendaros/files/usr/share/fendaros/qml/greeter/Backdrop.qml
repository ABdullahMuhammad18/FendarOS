// FendarOS lock and login screens: the wallpaper behind everything.
// "focus" (0..1) blurs and dims it smoothly when the password prompt is shown.
import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: backdrop

    property Item source
    property real amount: 0

    Behavior on amount {
        NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
    }

    FastBlur {
        anchors.fill: parent
        source: backdrop.source
        radius: 72 * backdrop.amount
        cached: false
        visible: backdrop.source !== null && backdrop.amount > 0.01
    }

    // A soft shade at the top keeps the clock readable on any wallpaper.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: parent.height * 0.45
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.30) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#0b0616"
        opacity: 0.10 + 0.32 * backdrop.amount
    }
}
