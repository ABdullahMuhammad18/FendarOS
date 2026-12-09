// Confetti falling over an area: little paper pieces in FendarOS colours that
// drift, sway and spin. Used by the birthday celebration and the lock screen.
import QtQuick

Item {
    id: confetti

    property int count: 120
    property bool running: true
    // pieces start above the top edge; set lower for a gentle "already falling" start
    property real spread: 1.0
    property real pieceScale: 1.0
    readonly property var colours: ["#8b5cf6", "#c4b5fd", "#f472b6", "#fbbf24", "#34d399", "#60a5fa", "#ffffff", "#fb7185"]

    clip: false

    Repeater {
        model: confetti.count

        Rectangle {
            id: piece
            required property int index
            readonly property real seed: Math.random()
            readonly property real fall: 3200 + Math.random() * 4200
            readonly property real startX: Math.random() * confetti.width
            readonly property real sway: 20 + Math.random() * 50

            width: (5 + Math.random() * 7) * confetti.pieceScale
            height: (8 + Math.random() * 10) * confetti.pieceScale
            radius: seed < 0.3 ? width / 2 : 1.5
            color: confetti.colours[index % confetti.colours.length]
            opacity: 0.95
            antialiasing: true
            x: startX
            y: -40
            visible: confetti.running

            SequentialAnimation on y {
                running: confetti.running
                loops: Animation.Infinite
                PauseAnimation { duration: Math.random() * 3500 * confetti.spread }
                NumberAnimation { from: -40; to: confetti.height + 40; duration: piece.fall; easing.type: Easing.InQuad }
            }
            SequentialAnimation on x {
                running: confetti.running
                loops: Animation.Infinite
                NumberAnimation { from: piece.startX - piece.sway / 2; to: piece.startX + piece.sway / 2; duration: 900 + piece.seed * 900; easing.type: Easing.InOutSine }
                NumberAnimation { from: piece.startX + piece.sway / 2; to: piece.startX - piece.sway / 2; duration: 900 + piece.seed * 900; easing.type: Easing.InOutSine }
            }
            RotationAnimation on rotation {
                running: confetti.running
                loops: Animation.Infinite
                from: piece.seed * 360
                to: piece.seed * 360 + (piece.seed < 0.5 ? 360 : -360)
                duration: 1400 + piece.seed * 2200
            }
            transform: Scale {
                origin.x: piece.width / 2
                yScale: 1
                SequentialAnimation on xScale {
                    running: confetti.running
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: -1; duration: 500 + piece.seed * 700; easing.type: Easing.InOutSine }
                    NumberAnimation { from: -1; to: 1; duration: 500 + piece.seed * 700; easing.type: Easing.InOutSine }
                }
            }
        }
    }
}
