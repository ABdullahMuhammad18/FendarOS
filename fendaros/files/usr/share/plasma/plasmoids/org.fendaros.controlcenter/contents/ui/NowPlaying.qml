// What's playing (any app that supports media controls), with play/pause and skip.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Module {
    id: block

    Mpris.Mpris2Model { id: mpris }

    readonly property var player: mpris.currentPlayer
    readonly property string track: player ? player.track : ""
    readonly property bool playing: player !== null && player.playbackStatus === Mpris.PlaybackStatus.Playing

    readonly property bool shown: player !== null && track.length > 0
    visible: shown

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing

        Rectangle {
            implicitWidth: Kirigami.Units.gridUnit * 2.6
            implicitHeight: implicitWidth
            radius: Kirigami.Units.smallSpacing * 2
            color: Qt.rgba(1, 1, 1, 0.1)
            clip: true

            Image {
                id: art
                anchors.fill: parent
                source: block.player ? block.player.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                visible: status === Image.Ready
            }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: Kirigami.Units.iconSizes.medium
                height: width
                visible: art.status !== Image.Ready
                source: block.player ? block.player.iconName : ""
                fallback: "media-default-album"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            PC3.Label {
                Layout.fillWidth: true
                text: block.track
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            PC3.Label {
                Layout.fillWidth: true
                text: block.player ? (block.player.artist || block.player.identity) : ""
                font: Kirigami.Theme.smallFont
                opacity: 0.65
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }

        PC3.ToolButton {
            icon.name: "media-skip-backward-symbolic"
            enabled: block.player !== null && block.player.canGoPrevious
            onClicked: block.player.Previous()
            display: QQC2.AbstractButton.IconOnly
            text: "Previous"
        }
        PC3.ToolButton {
            icon.name: block.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
            enabled: block.player !== null && (block.playing ? block.player.canPause : block.player.canPlay)
            onClicked: block.player.PlayPause()
            display: QQC2.AbstractButton.IconOnly
            text: block.playing ? "Pause" : "Play"
        }
        PC3.ToolButton {
            icon.name: "media-skip-forward-symbolic"
            enabled: block.player !== null && block.player.canGoNext
            onClicked: block.player.Next()
            display: QQC2.AbstractButton.IconOnly
            text: "Next"
        }
    }
}
