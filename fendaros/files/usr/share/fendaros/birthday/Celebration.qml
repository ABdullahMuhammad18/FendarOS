// FendarOS birthday celebration, shown once on your birthday when you sign in
// (fendaros-birthday). The screen dims, your name, then a cake: make a wish and
// click the candle. Confetti, the birthday tune, and a few words for you.
import QtQuick
import QtQuick.Window
import "../qml/birthday"

Window {
    id: win

    // from fendaros-birthday
    readonly property string name: party ? party.name : ""
    readonly property int age: party ? party.age : 0
    readonly property string extra: party ? party.extra : ""

    property int stage: 0     // 0 hello, 1 cake, 2 celebrating

    visible: true
    visibility: Window.FullScreen
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    title: "Happy birthday"

    function celebrate() {
        if (stage === 2) {
            return;
        }
        stage = 2;
        party.playSong();
    }

    Shortcut { sequences: ["Escape"]; onActivated: party.close() }
    Shortcut { sequences: ["Space", "Return"]; onActivated: stage === 2 ? party.close() : cake.blow() }

    Rectangle {
        id: dim
        anchors.fill: parent
        color: "#0b0616"
        opacity: 0
        Component.onCompleted: opacity = 0.78
        Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    }

    // a soft violet glow behind the cake
    Canvas {
        anchors.centerIn: cake
        width: Math.min(win.width, win.height) * 1.1
        height: width
        opacity: win.stage >= 1 ? 0.9 : 0
        Behavior on opacity { NumberAnimation { duration: 1200 } }
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = width / 2;
            const g = ctx.createRadialGradient(r, r, 0, r, r, r);
            g.addColorStop(0, "rgba(139,92,246,0.42)");
            g.addColorStop(0.45, "rgba(139,92,246,0.16)");
            g.addColorStop(1, "rgba(139,92,246,0)");
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, height);
        }
    }

    Confetti {
        anchors.fill: parent
        count: 160
        running: win.stage === 2
        pieceScale: Math.max(1, Math.min(win.width, win.height) / 1080)
    }

    Text {
        id: hello
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2
        text: win.name ? win.name + ", today is your day." : "Today is your day."
        color: "white"
        font.family: "Inter"
        font.pixelSize: Math.round(parent.height * 0.045)
        font.weight: Font.DemiBold
        opacity: win.stage === 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 700 } }
    }

    Cake {
        id: cake
        anchors.horizontalCenter: parent.horizontalCenter
        size: Math.round(Math.min(win.width, win.height) * 0.3)
        y: win.stage >= 1 ? (win.stage === 2 ? parent.height * 0.42 : parent.height * 0.3) : parent.height
        opacity: win.stage >= 1 ? 1 : 0
        Behavior on y { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 600 } }
        onBlown: blowPause.start()
    }
    Timer { id: blowPause; interval: 650; onTriggered: win.celebrate() }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: cake.bottom
        anchors.topMargin: parent.height * 0.04
        text: "Make a wish, then click the candle"
        color: Qt.rgba(1, 1, 1, 0.85)
        font.family: "Inter"
        font.pixelSize: Math.round(parent.height * 0.024)
        opacity: win.stage === 1 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }

    // the wishes
    Column {
        id: wishes
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.1
        spacing: parent.height * 0.014
        opacity: win.stage === 2 ? 1 : 0
        scale: win.stage === 2 ? 1 : 0.8
        Behavior on opacity { NumberAnimation { duration: 700 } }
        Behavior on scale { NumberAnimation { duration: 900; easing.type: Easing.OutBack } }

        // the title, in a violet-pink-gold gradient
        Canvas {
            id: titleCanvas
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property string text: win.name ? "Happy Birthday, " + win.name + "!" : "Happy Birthday!"
            readonly property int px: Math.round(win.height * 0.075)
            width: measure.implicitWidth + 8
            height: measure.implicitHeight
            Text {
                id: measure
                visible: false
                text: titleCanvas.text
                font.family: "Inter"
                font.pixelSize: titleCanvas.px
                font.weight: Font.Bold
            }
            onWidthChanged: requestPaint()
            onTextChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const g = ctx.createLinearGradient(0, 0, width, 0);
                g.addColorStop(0, "#c4b5fd");
                g.addColorStop(0.5, "#f9a8d4");
                g.addColorStop(1, "#fde68a");
                ctx.fillStyle = g;
                ctx.font = "bold " + px + "px Inter";
                ctx.textBaseline = "middle";
                ctx.fillText(text, 4, height / 2);
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: win.age > 0
            text: win.age + " today"
            color: "white"
            font.family: "Inter"
            font.pixelSize: Math.round(win.height * 0.034)
            font.weight: Font.DemiBold
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: cake.bottom
        anchors.topMargin: parent.height * 0.045
        spacing: parent.height * 0.012
        opacity: win.stage === 2 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 900 } }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Wishing you a wonderful year, full of good things."
            color: Qt.rgba(1, 1, 1, 0.92)
            font.family: "Inter"
            font.pixelSize: Math.round(win.height * 0.026)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: win.extra.length > 0
            text: win.extra
            color: Qt.rgba(1, 1, 1, 0.7)
            font.family: "Inter"
            font.pixelSize: Math.round(win.height * 0.02)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "— FendarOS"
            color: Qt.rgba(1, 1, 1, 0.55)
            font.family: "Inter"
            font.pixelSize: Math.round(win.height * 0.02)
        }
        Item { width: 1; height: win.height * 0.02 }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: thanks.implicitWidth + win.height * 0.06
            height: thanks.implicitHeight + win.height * 0.022
            radius: height / 2
            color: thanksArea.containsMouse ? "#9f7aea" : "#8b5cf6"
            Text {
                id: thanks
                anchors.centerIn: parent
                text: "Thank you"
                color: "white"
                font.family: "Inter"
                font.pixelSize: Math.round(win.height * 0.022)
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: thanksArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: party.close()
            }
        }
    }

    Timer { interval: 2600; running: true; onTriggered: if (win.stage === 0) win.stage = 1 }
    // nobody clicked the candle: blow it out for them after a while
    Timer { interval: 32000; running: win.stage === 1; onTriggered: cake.blow() }
}
