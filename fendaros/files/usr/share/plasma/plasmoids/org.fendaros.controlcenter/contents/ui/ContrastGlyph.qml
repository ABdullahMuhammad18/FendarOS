// A circle, half filled: the Dark Mode symbol.
import QtQuick

Canvas {
    id: glyph

    property real size: 16
    property color color: "white"

    width: size
    height: size
    onColorChanged: requestPaint()
    onSizeChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const r = size / 2 - 1.2;
        const c = size / 2;
        ctx.strokeStyle = color;
        ctx.fillStyle = color;
        ctx.lineWidth = 1.5;
        ctx.beginPath();
        ctx.arc(c, c, r, 0, 2 * Math.PI);
        ctx.stroke();
        ctx.beginPath();
        ctx.arc(c, c, r, -Math.PI / 2, Math.PI / 2);
        ctx.closePath();
        ctx.fill();
    }
}
