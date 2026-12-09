// Face unlock around the profile picture: a turning ring while the camera looks
// for you, then a full green ring and a tick once it knows you (like Face ID).
import QtQuick

Item {
    id: ring

    property bool scanning: false
    property bool recognised: false
    property real size: 120

    width: size
    height: size
    implicitWidth: size
    implicitHeight: size

    readonly property real stroke: Math.max(2.5, size * 0.03)

    // faint track, so the turning arc reads as a ring
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: ring.stroke
        border.color: Qt.rgba(1, 1, 1, 0.14)
        opacity: ring.scanning && !ring.recognised ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
    }

    Canvas {
        id: arc
        anchors.fill: parent
        opacity: ring.scanning && !ring.recognised ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const c = width / 2;
            const r = c - ring.stroke / 2;
            // a comet: bright at the head, fading towards the tail
            const g = ctx.createConicalGradient(c, c, 0);
            g.addColorStop(0.0, "rgba(255,255,255,1)");
            g.addColorStop(0.08, "rgba(196,181,253,0.95)");
            g.addColorStop(0.45, "rgba(139,92,246,0.45)");
            g.addColorStop(0.7, "rgba(139,92,246,0)");
            g.addColorStop(1.0, "rgba(139,92,246,0)");
            ctx.lineWidth = ring.stroke;
            ctx.lineCap = "round";
            ctx.strokeStyle = g;
            ctx.beginPath();
            ctx.arc(c, c, r, 0, -Math.PI * 1.35, true);
            ctx.stroke();
        }
        RotationAnimator on rotation {
            from: 360
            to: 0
            duration: 1100
            loops: Animation.Infinite
            running: arc.visible
        }
    }

    // recognised: a calm green ring
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: ring.stroke
        border.color: "#34c759"
        opacity: ring.recognised ? 1 : 0
        scale: ring.recognised ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
    }

    // and a tick, bottom right
    Rectangle {
        id: badge
        width: Math.round(ring.size * 0.3)
        height: width
        radius: width / 2
        x: ring.size * 0.854 - width / 2
        y: ring.size * 0.854 - height / 2
        color: "#34c759"
        border.color: "white"
        border.width: Math.max(2, width * 0.07)
        scale: ring.recognised ? 1 : 0
        visible: scale > 0
        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }

        Canvas {
            anchors.fill: parent
            anchors.margins: parent.width * 0.26
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width;
                ctx.lineWidth = Math.max(2, w * 0.17);
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.strokeStyle = "white";
                ctx.beginPath();
                ctx.moveTo(w * 0.08, w * 0.55);
                ctx.lineTo(w * 0.4, w * 0.84);
                ctx.lineTo(w * 0.94, w * 0.2);
                ctx.stroke();
            }
        }
    }
}
