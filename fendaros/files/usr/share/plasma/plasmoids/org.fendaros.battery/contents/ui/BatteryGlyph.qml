// The battery symbol of the top bar: an outline with a fill that shows the
// level, a small tip, and a lightning bolt while charging. The fill turns red
// when low and yellow in Low Power mode, as on a Mac.
import QtQuick

Item {
    id: glyph

    property int percent: 100
    property bool charging: false
    property bool pluggedIn: false
    property bool lowPower: false
    property color color: "white"
    property real size: 26     // width of the whole symbol

    readonly property real bodyWidth: Math.round(size * 0.9)
    readonly property real bodyHeight: Math.round(size * 0.46)
    readonly property color fillColor: (percent <= 20 && !pluggedIn) ? "#ff453a"
                                     : lowPower ? "#ffd60a" : color

    width: size
    height: bodyHeight

    Rectangle {
        id: body
        width: glyph.bodyWidth
        height: glyph.bodyHeight
        radius: Math.round(height * 0.3)
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(glyph.color.r, glyph.color.g, glyph.color.b, 0.5)
        antialiasing: true

        Rectangle {
            x: 2
            y: 2
            height: parent.height - 4
            width: Math.max(2, Math.round((parent.width - 4) * Math.max(0, Math.min(100, glyph.percent)) / 100))
            radius: Math.max(1, body.radius - 1.5)
            color: glyph.fillColor
            antialiasing: true
        }
    }

    Rectangle {
        anchors.left: body.right
        anchors.leftMargin: 1
        anchors.verticalCenter: body.verticalCenter
        width: Math.max(1.5, Math.round(glyph.size * 0.06))
        height: Math.round(glyph.bodyHeight * 0.38)
        radius: width / 2
        color: Qt.rgba(glyph.color.r, glyph.color.g, glyph.color.b, 0.5)
    }

    Canvas {
        id: bolt
        visible: glyph.charging || (glyph.pluggedIn && glyph.percent >= 100)
        anchors.centerIn: body
        width: Math.round(glyph.bodyHeight * 0.75)
        height: Math.round(glyph.bodyHeight * 1.05)
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height;
            ctx.beginPath();
            ctx.moveTo(w * 0.62, 0);
            ctx.lineTo(w * 0.05, h * 0.58);
            ctx.lineTo(w * 0.45, h * 0.58);
            ctx.lineTo(w * 0.36, h);
            ctx.lineTo(w * 0.95, h * 0.40);
            ctx.lineTo(w * 0.55, h * 0.40);
            ctx.closePath();
            ctx.fillStyle = "white";
            ctx.strokeStyle = "#1c1c1e";
            ctx.lineWidth = 1;
            ctx.stroke();
            ctx.fill();
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }
}
