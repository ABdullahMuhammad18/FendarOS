// FendarOS splash: shown between the login screen and the desktop.
// Same scene as the boot animation. Plain QtQuick only, so it works with any Plasma 6 release.
import QtQuick

Rectangle {
    id: root

    // Set by ksplashqml as the session starts (1 … 6).
    property int stage: 0
    readonly property real progress: Math.min(1, Math.max(0.08, stage / 6))
    readonly property real unit: Math.min(width, height) / 1080

    color: "#07060f"

    Image {
        anchors.fill: parent
        source: "images/background.jpg"
        fillMode: Image.PreserveAspectCrop
        verticalAlignment: Image.AlignBottom
        smooth: true
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Image {
            id: glow
            source: "images/glow.png"
            width: logo.width * 3.2
            height: width
            anchors.centerIn: logo
            smooth: true
            opacity: 0.55

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { to: 0.85; duration: 1600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.55; duration: 1600; easing.type: Easing.InOutSine }
            }
        }

        Image {
            id: logo
            source: "images/logo.png"
            width: Math.round(170 * root.unit)
            height: width
            sourceSize.width: 384
            sourceSize.height: 384
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.36 - height / 2)
            smooth: true
            mipmap: true
        }

        Image {
            id: wordmark
            source: "images/wordmark.png"
            height: Math.round(42 * root.unit)
            fillMode: Image.PreserveAspectFit
            anchors.top: logo.bottom
            anchors.topMargin: Math.round(22 * root.unit)
            anchors.horizontalCenter: parent.horizontalCenter
            smooth: true
            mipmap: true
        }

        Rectangle {
            id: track
            width: Math.round(260 * root.unit)
            height: Math.max(3, Math.round(5 * root.unit))
            radius: height / 2
            color: "#26ffffff"
            anchors.top: wordmark.bottom
            anchors.topMargin: Math.round(52 * root.unit)
            anchors.horizontalCenter: parent.horizontalCenter
            clip: true

            Rectangle {
                id: fill
                height: parent.height
                radius: parent.radius
                width: parent.width * root.progress
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#7c4dff" }
                    GradientStop { position: 1.0; color: "#baa0ff" }
                }
                Behavior on width {
                    NumberAnimation { duration: 700; easing.type: Easing.OutCubic }
                }
            }
        }
        Image {
            id: statusText
            source: "images/status.png"
            height: Math.round(17 * root.unit)
            fillMode: Image.PreserveAspectFit
            anchors.top: track.bottom
            anchors.topMargin: Math.round(22 * root.unit)
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: 0.9
            smooth: true
            mipmap: true
        }
    }

    OpacityAnimator {
        id: intro
        target: content
        from: 0
        to: 1
        duration: 650
        easing.type: Easing.OutCubic
        running: true
    }
}
