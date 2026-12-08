// Sound: output volume, and which speakers or headphones to use.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.volume

Module {
    id: block

    readonly property var sink: PreferredDevice.sink
    readonly property int percent: sink ? Math.round(sink.volume / PulseAudio.NormalVolume * 100) : 0
    property bool showDevices: false

    readonly property bool shown: sink !== null
    visible: shown

    SinkModel { id: sinks }

    MouseArea {
        Layout.fillWidth: true
        implicitHeight: header.implicitHeight
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: block.showDevices = !block.showDevices

        RowLayout {
            id: header
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing

            PC3.Label {
                text: "Sound"
                font.weight: Font.DemiBold
                textFormat: Text.PlainText
            }
            PC3.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: block.sink ? block.sink.description : ""
                font: Kirigami.Theme.smallFont
                opacity: 0.65
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Kirigami.Icon {
                implicitWidth: Kirigami.Units.iconSizes.small
                implicitHeight: implicitWidth
                source: block.showDevices ? "go-down-symbolic" : "go-next-symbolic"
                fallback: block.showDevices ? "go-down" : "go-next"
                isMask: true
                color: Kirigami.Theme.textColor
                opacity: 0.65
            }
        }
    }

    TahoeSlider {
        Layout.fillWidth: true
        iconName: (block.sink && block.sink.muted) || block.percent === 0 ? "audio-volume-muted-symbolic"
                : block.percent < 34 ? "audio-volume-low-symbolic"
                : block.percent < 67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"
        fallbackIcon: "audio-volume-high"
        from: 0
        to: 100
        value: block.sink && !block.sink.muted ? Math.min(100, block.percent) : 0
        onMoved: {
            if (!block.sink) {
                return;
            }
            block.sink.volume = Math.round(PulseAudio.NormalVolume * value / 100);
            block.sink.muted = value === 0;
        }
        // Tap the speaker to mute or unmute.
        onIconClicked: if (block.sink) block.sink.muted = !block.sink.muted
    }

    // Outputs (speakers, headphones, HDMI...). Tap one to use it.
    Repeater {
        model: block.showDevices ? sinks : null

        MouseArea {
            id: device
            required property var model
            Layout.fillWidth: true
            implicitHeight: Kirigami.Units.gridUnit * 1.6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: device.model.PulseObject.default = true

            Rectangle {
                anchors.fill: parent
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.textColor
                opacity: device.containsMouse ? 0.08 : 0
            }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Kirigami.Units.smallSpacing
                anchors.rightMargin: Kirigami.Units.smallSpacing
                Kirigami.Icon {
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: implicitWidth
                    source: "object-select-symbolic"
                    isMask: true
                    color: Kirigami.Theme.highlightColor
                    opacity: device.model.Default ? 1 : 0
                }
                PC3.Label {
                    Layout.fillWidth: true
                    text: device.model.Description
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
