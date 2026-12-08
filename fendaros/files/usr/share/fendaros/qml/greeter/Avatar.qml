// A round profile picture. Without a picture it shows the first letter of the
// name on a violet circle (set your own picture in Settings > Users).
import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: avatar

    property url source
    property string name: ""
    property real size: 96
    property bool selected: true

    width: size
    height: size
    implicitWidth: size
    implicitHeight: size

    readonly property bool hasPicture: picture.status === Image.Ready
    readonly property string initial: {
        const n = (name || "").trim();
        return n.length ? n.charAt(0).toUpperCase() : "";
    }

    // glass ring
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Qt.rgba(1, 1, 1, 0.16)
        border.color: Qt.rgba(1, 1, 1, avatar.selected ? 0.55 : 0.25)
        border.width: Math.max(1.5, avatar.size * 0.018)
    }

    Rectangle {
        id: initialCircle
        anchors.fill: parent
        anchors.margins: avatar.size * 0.04
        radius: width / 2
        visible: !avatar.hasPicture
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#a78bfa" }
            GradientStop { position: 1.0; color: "#6d28d9" }
        }
        Text {
            anchors.centerIn: parent
            text: avatar.initial
            visible: text.length > 0
            color: "white"
            font.family: "Inter"
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(avatar.size * 0.42)
        }
        Image {
            anchors.centerIn: parent
            visible: avatar.initial.length === 0
            width: parent.width * 0.5
            height: width
            sourceSize: Qt.size(width, height)
            source: "file:///usr/share/fendaros/mark.svg"
        }
    }

    Image {
        id: picture
        anchors.fill: parent
        anchors.margins: avatar.size * 0.04
        source: avatar.source
        sourceSize: Qt.size(avatar.size * 2, avatar.size * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        visible: false
        cache: false
    }
    OpacityMask {
        anchors.fill: picture
        source: picture
        visible: avatar.hasPicture
        maskSource: Rectangle {
            width: picture.width
            height: picture.height
            radius: width / 2
        }
    }
}
