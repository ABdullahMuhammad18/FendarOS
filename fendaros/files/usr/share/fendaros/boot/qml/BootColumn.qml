/*
    FendarOS start-up and shutdown look in QtQuick: the same navy screen, glow,
    mark and name (or power symbol and words) and thin moving line as the
    Plymouth screens (/usr/share/fendaros/boot/theme.script), in the same
    places, so one can follow the other without a jump. Used by the login
    screen (fading in from the boot screen), the auto-login welcome and the
    in-session sign-out / shutdown / restart screen.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: col

    // "boot": mark, name, line of text   "welcome": mark, big words
    // "power": power symbol, title, detail
    property string kind: "boot"
    property url textImage: ""          // boot/welcome: words drawn as a picture
    property string title: ""           // power
    property string detail: ""          // power
    property bool still: false          // reduced motion: nothing moves
    property real textOpacity: 1
    property real lineOpacity: 1
    property bool brand: kind === "power"   // small mark and name at the bottom

    readonly property string images: Qt.resolvedUrl("../images/")
    // 1 on a 1080p screen, landscape or portrait (same rule as theme.script)
    readonly property real u: Math.max(0.42, Math.min(2.6, Math.min(Math.min(width, height) / 1080, width / 700)))
    readonly property real tu: Math.max(u, 0.62)

    color: "#05070b"

    Image {
        source: col.images + "glow.png"
        width: Math.max(col.width, col.height) * 1.1
        height: width
        x: (col.width - width) / 2
        y: col.height * 0.47 - height / 2
        smooth: true
    }

    // the column, centred a little above the middle (line and 34-pixel gap included)
    Item {
        id: column
        width: col.width
        height: stack.height + 34 * col.u + line.height
        y: col.height * 0.47 - height / 2

        Column {
            id: stack
            width: parent.width

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: col.images + (col.kind === "power" ? "power.png" : "mark.png")
                height: (col.kind === "power" ? 76 : 104) * col.u
                width: height * (sourceSize.width > 0 ? sourceSize.width / sourceSize.height : 1)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
            Item { width: 1; height: (col.kind === "power" ? 28 : 14) * col.u }
            Image {
                visible: col.kind === "boot"
                anchors.horizontalCenter: parent.horizontalCenter
                source: col.images + "wordmark.png"
                height: visible ? 38 * col.u : 0
                width: height * (sourceSize.width > 0 ? sourceSize.width / sourceSize.height : 1)
                smooth: true
                mipmap: true
            }
            Item { visible: col.kind === "boot"; width: 1; height: visible ? 16 * col.u : 0 }
            // boot: the line of text (kept as a space when hidden, so nothing moves)
            Item {
                visible: col.kind !== "power"
                anchors.horizontalCenter: parent.horizontalCenter
                width: words.width
                height: visible ? (col.kind === "welcome" ? 38 : 25) * col.tu : 0
                Image {
                    id: words
                    anchors.centerIn: parent
                    source: col.textImage
                    opacity: col.textOpacity
                    // drawn for this screen by fendaros-boot-screens
                    width: sourceSize.width
                    height: sourceSize.height
                }
            }
            Text {
                visible: col.kind === "power"
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, col.width * 0.9, 900 * col.tu)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: col.title
                color: "#f5f7fb"
                font.family: "Inter"
                font.pixelSize: Math.round(30 * col.tu)
                font.weight: Font.DemiBold
                opacity: col.textOpacity
            }
            Item { visible: col.kind === "power"; width: 1; height: visible ? 10 * col.u : 0 }
            Text {
                visible: col.kind === "power"
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, col.width * 0.9, 600 * col.tu)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                lineHeight: 1.15
                text: col.detail
                color: "#8f9bad"
                font.family: "Inter"
                font.pixelSize: Math.round(18 * col.tu)
                opacity: col.textOpacity
            }
        }

        // the thin line: never a percentage, because nobody knows how long it takes
        Rectangle {
            id: line
            anchors.horizontalCenter: parent.horizontalCenter
            y: stack.height + 34 * col.u
            width: Math.round(240 * col.u)
            height: Math.max(2, Math.round(3 * col.u))
            radius: height / 2
            color: "#1c2735"
            clip: true
            opacity: col.lineOpacity

            Rectangle {
                id: segment
                visible: !col.still
                width: parent.width * 0.35
                height: parent.height
                radius: height / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#0069a9ff" }
                    GradientStop { position: 0.2; color: "#69a9ff" }
                    GradientStop { position: 0.8; color: "#70e4ff" }
                    GradientStop { position: 1; color: "#0070e4ff" }
                }
                SequentialAnimation on x {
                    running: !col.still && col.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: -segment.width; to: line.width; duration: 900; easing.type: Easing.InOutCubic }
                    PauseAnimation { duration: 600 }
                }
            }
            Rectangle {
                visible: col.still
                anchors.fill: parent
                radius: height / 2
                opacity: 0.85
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#69a9ff" }
                    GradientStop { position: 1; color: "#70e4ff" }
                }
            }
        }
    }

    // FendarOS mark and name, small, at the bottom (power screens)
    Row {
        visible: col.brand
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 64 * col.u
        spacing: 10 * col.u
        opacity: 0.55
        Image {
            source: col.images + "mark.png"
            height: 26 * col.u
            width: height * (sourceSize.width > 0 ? sourceSize.width / sourceSize.height : 1)
            smooth: true
            mipmap: true
        }
        Image {
            anchors.verticalCenter: parent.verticalCenter
            source: col.images + "wordmark.png"
            height: 15 * col.u
            width: height * (sourceSize.width > 0 ? sourceSize.width / sourceSize.height : 1)
            smooth: true
            mipmap: true
        }
    }
}
