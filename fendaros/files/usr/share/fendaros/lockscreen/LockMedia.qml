// FendarOS lock screen: what's playing, on a glass card under the clock, with
// album art and previous / play-pause / next (any app with media controls).
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Item {
    id: card

    // emitted when a button is pressed, so the lock screen stays awake
    signal interacted()

    component MediaButton: Item {
        id: button
        property string iconName
        property real glyph: 0.3
        property string label
        // the card's height: buttons and glyphs scale with it
        property real unit: 60
        signal activated()
        Layout.preferredWidth: Math.round(unit * 0.46)
        Layout.preferredHeight: Layout.preferredWidth
        opacity: enabled ? 1 : 0.35
        Accessible.role: Accessible.Button
        Accessible.name: label

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "white"
            opacity: area.pressed ? 0.22 : (area.containsMouse ? 0.12 : 0)
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(button.unit * button.glyph)
            height: width
            source: button.iconName
            isMask: true
            color: "white"
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.activated()
        }
    }

    Mpris.Mpris2Model { id: mpris }

    readonly property var player: mpris.currentPlayer
    readonly property string track: player ? player.track : ""
    readonly property bool playing: player !== null && player.playbackStatus === Mpris.PlaybackStatus.Playing

    visible: player !== null && track.length > 0
    implicitWidth: Kirigami.Units.gridUnit * 22
    implicitHeight: Math.round(Kirigami.Units.gridUnit * 4.4)

    // glass
    Rectangle {
        anchors.fill: parent
        radius: height * 0.3
        color: Qt.rgba(1, 1, 1, 0.13)
        border.color: Qt.rgba(1, 1, 1, 0.24)
        border.width: 1
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(card.height * 0.16)
        anchors.rightMargin: Math.round(card.height * 0.2)
        spacing: Math.round(card.height * 0.18)

        Item {
            id: artBox
            Layout.preferredWidth: Math.round(card.height * 0.7)
            Layout.preferredHeight: Layout.preferredWidth

            Rectangle {
                id: artBack
                anchors.fill: parent
                radius: width * 0.2
                color: Qt.rgba(1, 1, 1, 0.14)
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: parent.width * 0.5
                    height: width
                    visible: art.status !== Image.Ready
                    source: card.player && card.player.iconName ? card.player.iconName : "media-default-album"
                    fallback: "media-default-album"
                }
            }
            Image {
                id: art
                anchors.fill: parent
                source: card.player ? card.player.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                visible: false
            }
            OpacityMask {
                anchors.fill: art
                source: art
                visible: art.status === Image.Ready
                maskSource: Rectangle {
                    width: art.width
                    height: art.height
                    radius: artBack.radius
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: card.track
                color: "white"
                font.family: "Inter"
                font.weight: Font.DemiBold
                font.pixelSize: Math.round(card.height * 0.21)
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Text {
                Layout.fillWidth: true
                text: card.player ? (card.player.artist || card.player.identity) : ""
                color: Qt.rgba(1, 1, 1, 0.68)
                font.family: "Inter"
                font.pixelSize: Math.round(card.height * 0.18)
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }

        MediaButton {
            iconName: "media-skip-backward-symbolic"
            label: "Previous"
            unit: card.height
            enabled: card.player !== null && card.player.canGoPrevious
            onActivated: { card.interacted(); card.player.Previous(); }
        }
        MediaButton {
            iconName: card.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
            glyph: 0.36
            label: card.playing ? "Pause" : "Play"
            unit: card.height
            enabled: card.player !== null && (card.playing ? card.player.canPause : card.player.canPlay)
            onActivated: { card.interacted(); card.player.PlayPause(); }
        }
        MediaButton {
            iconName: "media-skip-forward-symbolic"
            label: "Next"
            unit: card.height
            enabled: card.player !== null && card.player.canGoNext
            onActivated: { card.interacted(); card.player.Next(); }
        }
    }
}
