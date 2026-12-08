// Two small switches, one on and one off (the Control Center symbol).
import QtQuick

Item {
    id: glyph

    property real size: 16
    property color color: "white"
    readonly property real stroke: Math.max(1, Math.round(size / 11))
    readonly property real pill: Math.round(size * 0.44)

    width: size
    height: pill * 2 + Math.round(size * 0.14)

    Rectangle {
        y: 0
        width: glyph.width
        height: glyph.pill
        radius: height / 2
        color: "transparent"
        border.width: glyph.stroke
        border.color: glyph.color
        antialiasing: true
        Rectangle {
            anchors.right: parent.right
            width: parent.height
            height: parent.height
            radius: height / 2
            color: glyph.color
            antialiasing: true
        }
    }

    Rectangle {
        y: glyph.height - glyph.pill
        width: glyph.width
        height: glyph.pill
        radius: height / 2
        color: "transparent"
        border.width: glyph.stroke
        border.color: glyph.color
        antialiasing: true
        Rectangle {
            anchors.left: parent.left
            width: parent.height
            height: parent.height
            radius: height / 2
            color: glyph.color
            antialiasing: true
        }
    }
}
