// The glass password field of the lock and login screens, with its own
// "go" button that appears once something is typed.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.TextField {
    id: field

    property bool revealed: false
    property bool capsLock: false
    property bool showGo: true
    signal submit()

    implicitWidth: 300
    implicitHeight: 44
    leftPadding: 20
    verticalAlignment: TextInput.AlignVCenter

    color: "white"
    selectionColor: "#8b5cf6"
    selectedTextColor: "white"
    placeholderTextColor: Qt.rgba(1, 1, 1, 0.62)
    font.family: "Inter"
    font.pixelSize: 15
    echoMode: revealed ? TextInput.Normal : TextInput.Password
    rightPadding: showGo ? 48 : 20
    passwordCharacter: "●"
    passwordMaskDelay: 0
    inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
    cursorDelegate: Rectangle {
        width: 2
        color: "white"
        visible: field.activeFocus && field.cursorVisible
        SequentialAnimation on opacity {
            loops: Animation.Infinite
            running: field.activeFocus
            NumberAnimation { to: 0; duration: 520 }
            NumberAnimation { to: 1; duration: 520 }
        }
    }

    onAccepted: field.submit()

    background: Rectangle {
        radius: height / 2
        color: Qt.rgba(1, 1, 1, field.activeFocus ? 0.20 : 0.14)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, field.activeFocus ? 0.42 : 0.24)
        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }
    }

    Text {
        x: field.leftPadding
        width: field.width - field.leftPadding - field.rightPadding
        anchors.verticalCenter: parent.verticalCenter
        text: field.placeholderText
        visible: field.length === 0 && field.preeditText.length === 0
        color: field.placeholderTextColor
        font: field.font
        elide: Text.ElideRight
    }

    // caps lock warning
    Kirigami.Icon {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: go.left
        anchors.rightMargin: 6
        width: 16
        height: 16
        visible: field.capsLock
        source: "input-caps-on"
        isMask: true
        color: "white"
    }

    Rectangle {
        id: go
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 6
        width: field.height - 12
        height: width
        radius: width / 2
        color: goArea.pressed ? "#7c3aed" : (goArea.containsMouse ? "#9f7aea" : "#8b5cf6")
        opacity: field.showGo && field.length > 0 ? 1 : 0
        scale: field.showGo && field.length > 0 ? 1 : 0.6
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 18
            height: 18
            source: Qt.application.layoutDirection === Qt.RightToLeft ? "arrow-left" : "arrow-right"
            isMask: true
            color: "white"
        }
        MouseArea {
            id: goArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: field.submit()
        }
    }
}
