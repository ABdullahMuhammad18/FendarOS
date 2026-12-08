// The large clock of the lock and login screens: the date above a big, bold time.
import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: clock

    // Height of the screen, so the clock scales with it.
    property real screenHeight: 1080
    property date now: new Date()

    readonly property bool twelveHour: /[aA]/.test(Qt.locale().timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, ""))
    readonly property string timeText: Qt.formatTime(now, twelveHour ? "h:mm" : "HH:mm")
    readonly property string dateText: {
        // The long date without the year ("Tuesday, December 8")
        const s = Qt.formatDate(now, Qt.locale(), Locale.LongFormat);
        return s.replace(/[,.]?\s*\d{4}[.,]?/, "").replace(/\s+$/, "");
    }

    implicitWidth: Math.max(dateLabel.implicitWidth, timeLabel.implicitWidth)
    implicitHeight: content.implicitHeight

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: clock.now = new Date()
    }

    Column {
        id: content
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: -clock.screenHeight * 0.012

        Text {
            id: dateLabel
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.dateText
            color: Qt.rgba(1, 1, 1, 0.92)
            font.family: "Inter"
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(clock.screenHeight * 0.027)
            renderType: Text.QtRendering
        }
        Text {
            id: timeLabel
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.timeText
            color: Qt.rgba(1, 1, 1, 0.94)
            font.family: "Inter"
            font.weight: Font.Bold
            font.letterSpacing: -clock.screenHeight * 0.004
            font.pixelSize: Math.round(clock.screenHeight * 0.155)
            renderType: Text.QtRendering
        }
    }

    layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
    layer.effect: DropShadow {
        horizontalOffset: 0
        verticalOffset: 2
        radius: 24
        samples: 33
        color: Qt.rgba(0, 0, 0, 0.35)
        transparentBorder: true
    }
}
