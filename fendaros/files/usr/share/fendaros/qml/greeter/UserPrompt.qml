// Picture, name, password field and a hint line: the middle of the lock and
// login screens.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: prompt

    property url avatarSource
    property string displayName
    property string notification
    property string hint
    property bool needsPassword: true
    property bool capsLock: false
    property real avatarSize: 104
    property string placeholder: "Enter Password"
    property string unlockText: "Log In"
    // "Other..." on the login screen: type a user name as well
    property bool askUserName: false
    // face unlock: looking for the face / face known
    property bool faceScanning: false
    property bool faceRecognised: false
    property string userNamePlaceholder: "User name"
    readonly property alias userNameField: userName
    readonly property alias passwordField: pill
    readonly property alias passwordRow: pillRow

    signal submit(string password)

    spacing: 0

    Item {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: prompt.avatarSize
        Layout.preferredHeight: prompt.avatarSize

        Avatar {
            anchors.fill: parent
            size: prompt.avatarSize
            source: prompt.avatarSource
            name: prompt.displayName
        }
        FaceRing {
            anchors.centerIn: parent
            size: prompt.avatarSize + Math.round(prompt.avatarSize * 0.16)
            scanning: prompt.faceScanning
            recognised: prompt.faceRecognised
        }
    }

    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 14
        visible: !prompt.askUserName
        text: prompt.displayName
        color: "white"
        font.family: "Inter"
        font.weight: Font.DemiBold
        font.pixelSize: 19
    }

    PasswordPill {
        id: userName
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 18
        implicitWidth: 300
        visible: prompt.askUserName
        echoMode: TextInput.Normal
        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
        placeholderText: prompt.userNamePlaceholder
        showGo: false
        KeyNavigation.tab: pill
        onAccepted: pill.forceActiveFocus()
    }

    Item {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: prompt.askUserName ? 10 : 18
        implicitWidth: 300
        implicitHeight: 44

        Item {
            id: pillRow
            anchors.fill: parent

            PasswordPill {
                id: pill
                anchors.fill: parent
                visible: prompt.needsPassword
                focus: prompt.needsPassword
                placeholderText: prompt.placeholder
                capsLock: prompt.capsLock
                onSubmit: prompt.submit(pill.text)
            }

            // accounts without a password just get a button
            Rectangle {
                anchors.fill: parent
                visible: !prompt.needsPassword
                radius: height / 2
                color: noPassArea.pressed ? "#7c3aed" : "#8b5cf6"
                Text {
                    anchors.centerIn: parent
                    text: prompt.unlockText
                    color: "white"
                    font.family: "Inter"
                    font.weight: Font.DemiBold
                    font.pixelSize: 15
                }
                MouseArea {
                    id: noPassArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: prompt.submit("")
                }
                focus: !prompt.needsPassword
                Keys.onReturnPressed: prompt.submit("")
                Keys.onEnterPressed: prompt.submit("")
            }
        }
    }

    Text {
        id: message
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 12
        Layout.maximumWidth: 420
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: prompt.notification.length ? prompt.notification : prompt.hint
        color: prompt.notification.length ? "#fde68a" : Qt.rgba(1, 1, 1, 0.74)
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: prompt.notification.length ? Font.DemiBold : Font.Normal
        opacity: text.length ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
}
