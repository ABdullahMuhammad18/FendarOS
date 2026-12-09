// A birthday cake drawn in QML: two violet tiers with icing, sprinkles and one
// candle. Click the flame (or call blow()) to blow it out.
import QtQuick

Item {
    id: cake

    property real size: 260          // width of the cake
    property bool lit: true
    property bool interactive: true
    signal blown()

    function blow() {
        if (!lit) {
            return;
        }
        lit = false;
        smoke.start();
        blown();
    }

    width: size
    height: size * 1.12

    // plate
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: cake.height - height
        width: cake.size * 1.08
        height: cake.size * 0.09
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.9)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: -parent.height * 0.35
            width: parent.width * 0.86
            height: parent.height * 0.6
            radius: height / 2
            color: Qt.rgba(0, 0, 0, 0.18)
            z: -1
        }
    }

    // bottom tier
    Rectangle {
        id: bottom
        anchors.horizontalCenter: parent.horizontalCenter
        y: cake.height - cake.size * 0.06 - height
        width: cake.size * 0.92
        height: cake.size * 0.36
        radius: cake.size * 0.05
        gradient: Gradient {
            GradientStop { position: 0; color: "#a78bfa" }
            GradientStop { position: 1; color: "#7c3aed" }
        }
        Icing { anchors.top: parent.top; width: parent.width; height: parent.height * 0.42 }
        Sprinkles { anchors.fill: parent; anchors.topMargin: parent.height * 0.45; seed: 3 }
    }

    // top tier
    Rectangle {
        id: top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: bottom.top
        anchors.bottomMargin: -cake.size * 0.01
        width: cake.size * 0.64
        height: cake.size * 0.28
        radius: cake.size * 0.045
        gradient: Gradient {
            GradientStop { position: 0; color: "#f9a8d4" }
            GradientStop { position: 1; color: "#ec4899" }
        }
        Icing { anchors.top: parent.top; width: parent.width; height: parent.height * 0.45 }
        Sprinkles { anchors.fill: parent; anchors.topMargin: parent.height * 0.5; seed: 11 }
    }

    // candle
    Rectangle {
        id: candle
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: top.top
        anchors.bottomMargin: -2
        width: cake.size * 0.06
        height: cake.size * 0.2
        radius: width * 0.25
        color: "#fde68a"
        clip: true
        Repeater {
            model: 5
            Rectangle {
                required property int index
                width: candle.width * 1.6
                height: candle.width * 0.45
                x: -candle.width * 0.3
                y: index * candle.height / 5 + 2
                rotation: -28
                color: "#f472b6"
                opacity: 0.85
            }
        }
    }
    // wick
    Rectangle {
        anchors.horizontalCenter: candle.horizontalCenter
        anchors.bottom: candle.top
        width: 2
        height: cake.size * 0.03
        color: "#3f3f46"
    }

    // flame
    Item {
        id: flame
        anchors.horizontalCenter: candle.horizontalCenter
        anchors.bottom: candle.top
        anchors.bottomMargin: cake.size * 0.015
        width: cake.size * 0.09
        height: cake.size * 0.16
        opacity: cake.lit ? 1 : 0
        scale: cake.lit ? 1 : 0.2
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.InBack } }

        Canvas {   // glow
            anchors.centerIn: parent
            width: parent.width * 5
            height: width
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const r = width / 2;
                const g = ctx.createRadialGradient(r, r, 0, r, r, r);
                g.addColorStop(0, "rgba(255,214,102,0.45)");
                g.addColorStop(0.35, "rgba(255,190,80,0.16)");
                g.addColorStop(1, "rgba(255,190,80,0)");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, width, height);
            }
            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { to: 0.65; duration: 260 }
                NumberAnimation { to: 1; duration: 320 }
            }
        }
        Canvas {
            id: fire
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width, h = height;
                const g = ctx.createLinearGradient(0, 0, 0, h);
                g.addColorStop(0, "#fff7ed");
                g.addColorStop(0.45, "#fbbf24");
                g.addColorStop(1, "#f97316");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.moveTo(w / 2, 0);
                ctx.bezierCurveTo(w * 1.05, h * 0.45, w * 0.95, h, w / 2, h);
                ctx.bezierCurveTo(w * 0.05, h, -w * 0.05, h * 0.45, w / 2, 0);
                ctx.fill();
                ctx.fillStyle = "rgba(96,165,250,0.75)";
                ctx.beginPath();
                ctx.ellipse(w * 0.32, h * 0.62, w * 0.36, h * 0.32);
                ctx.fill();
            }
        }
        SequentialAnimation on rotation {
            loops: Animation.Infinite
            running: cake.lit
            NumberAnimation { to: 4; duration: 180; easing.type: Easing.InOutSine }
            NumberAnimation { to: -3; duration: 220; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: 160; easing.type: Easing.InOutSine }
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -cake.size * 0.08
            enabled: cake.interactive && cake.lit
            cursorShape: Qt.PointingHandCursor
            onClicked: cake.blow()
        }
    }

    // smoke after blowing
    Repeater {
        id: puffs
        model: 5
        Rectangle {
            id: puff
            required property int index
            anchors.horizontalCenter: candle.horizontalCenter
            width: cake.size * (0.04 + index * 0.012)
            height: width
            radius: width / 2
            color: Qt.rgba(0.85, 0.85, 0.9, 0.5)
            opacity: 0
            y: candle.y - cake.size * 0.05
            ParallelAnimation {
                id: rise
                NumberAnimation { target: puff; property: "y"; from: candle.y - cake.size * 0.04; to: candle.y - cake.size * (0.35 + puff.index * 0.06); duration: 1600 + puff.index * 250; easing.type: Easing.OutQuad }
                SequentialAnimation {
                    PauseAnimation { duration: puff.index * 120 }
                    NumberAnimation { target: puff; property: "opacity"; from: 0.55; to: 0; duration: 1500 }
                }
                NumberAnimation { target: puff; property: "anchors.horizontalCenterOffset"; from: 0; to: (puff.index % 2 ? 1 : -1) * cake.size * 0.05; duration: 1600 }
            }
            function go() { rise.restart(); }
        }
    }
    QtObject {
        id: smoke
        function start() {
            for (let i = 0; i < puffs.count; ++i) {
                puffs.itemAt(i).go();
            }
        }
    }

    component Icing: Canvas {
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height;
            ctx.fillStyle = "#fdf4ff";
            ctx.beginPath();
            ctx.moveTo(0, 0);
            ctx.lineTo(w, 0);
            ctx.lineTo(w, h * 0.45);
            const drips = 7;
            for (let i = drips; i > 0; --i) {
                const x0 = w * i / drips, x1 = w * (i - 0.5) / drips, x2 = w * (i - 1) / drips;
                const depth = h * (0.6 + ((i * 37) % 10) / 25);
                ctx.quadraticCurveTo(x0 - (x0 - x1) * 0.2, h * 0.45, x1, depth);
                ctx.quadraticCurveTo(x2 + (x1 - x2) * 0.2, h * 0.45, x2, h * 0.45);
            }
            ctx.closePath();
            ctx.fill();
        }
    }

    component Sprinkles: Item {
        id: sp
        property int seed: 1
        Repeater {
            model: 14
            Rectangle {
                required property int index
                readonly property real r: ((index * 7919 + sp.seed * 104729) % 1000) / 1000
                readonly property real q: ((index * 6271 + sp.seed * 7537) % 1000) / 1000
                x: r * (sp.width - width)
                y: q * (sp.height - height)
                width: 3
                height: 9
                radius: 1.5
                rotation: r * 180
                color: ["#fde047", "#ffffff", "#34d399", "#60a5fa", "#fda4af"][index % 5]
                opacity: 0.9
            }
        }
    }
}
