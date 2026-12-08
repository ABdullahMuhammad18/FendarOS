/*
    FendarOS power screen (Ctrl+Alt+Del, the power button, or Restart / Shut
    Down / Log Out from Start).

    Over the blurred, dimmed desktop, a glass card shows your picture and:
    - after Ctrl+Alt+Del or the power button: big round buttons for Sleep,
      Restart, Shut Down (the main choice, in violet), Log Out and Lock;
    - after choosing one thing: "Shut down now?", a countdown, Cancel and the
      action, like the confirmation on a Mac.
    Esc or a click outside the card cancels.

    The signals and context properties are the ones Plasma's logout greeter
    expects (see Plasma's own Breeze version).

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.sessions
import "timer.js" as AutoTriggerTimer
import "../../../../../fendaros/qml/greeter"

Item {
    id: root

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
    height: screenGeometry.height
    width: screenGeometry.width

    signal logoutRequested()
    signal haltRequested()
    signal haltUpdateRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested()
    signal cancelRequested()
    signal lockScreenRequested()
    signal cancelSoftwareUpdateRequested()

    // Read by the greeter to choose the blur contrast (dark here).
    property alias backgroundColor: dim.color

    property real timeout: 30
    property real remainingTime: timeout
    readonly property bool showAllOptions: sdtype === ShutdownType.ShutdownTypeDefault
    readonly property bool isReboot: sdtype === ShutdownType.ShutdownTypeReboot
    readonly property bool isHalt: sdtype === ShutdownType.ShutdownTypeHalt

    function doAction() {
        if (isReboot) {
            softwareUpdatePending ? rebootUpdateRequested() : rebootRequested();
        } else if (isHalt) {
            softwareUpdatePending ? haltUpdateRequested() : haltRequested();
        } else {
            logoutRequested();
        }
    }

    onRemainingTimeChanged: if (remainingTime <= 0) doAction()

    KCoreAddons.KUser { id: kuser }

    SessionsModel {
        id: sessionsModel
        includeUnusedSessions: false
    }

    QQC2.Action {
        shortcut: "Escape"
        onTriggered: root.cancelRequested()
    }

    Timer {
        id: countDown
        running: !root.showAllOptions
        repeat: true
        interval: 1000
        onTriggered: root.remainingTime--
        Component.onCompleted: AutoTriggerTimer.addCancelAutoTriggerCallback(() => { countDown.running = false; })
    }

    // The desktop behind is blurred by the window manager; this darkens it.
    Rectangle {
        id: dim
        anchors.fill: parent
        color: "#0b0616"
        opacity: 0.6
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: content.implicitWidth + 96
        height: content.implicitHeight + 72
        radius: 32
        color: Qt.rgba(1, 1, 1, 0.08)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.16)

        // Clicks on the card itself do not cancel.
        MouseArea { anchors.fill: parent }

        opacity: 0
        scale: 0.94
        Component.onCompleted: { opacity = 1; scale = 1; }
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            spacing: 14

            Avatar {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 92
                Layout.preferredHeight: 92
                size: 92
                source: kuser.faceIconUrl
                name: kuser.fullName || kuser.loginName
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: {
                    if (root.showAllOptions) {
                        return kuser.fullName || kuser.loginName;
                    }
                    if (root.isReboot) {
                        return softwareUpdatePending ? "Install updates and restart now?" : "Restart now?";
                    }
                    if (root.isHalt) {
                        return softwareUpdatePending ? "Install updates and shut down now?" : "Shut down now?";
                    }
                    return "Log out now?";
                }
                color: "white"
                font.family: "Inter"
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 460
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: Qt.rgba(1, 1, 1, 0.72)
                font.family: "Inter"
                font.pixelSize: 14
                text: {
                    if (root.showAllOptions) {
                        return "What would you like to do?";
                    }
                    if (!countDown.running) {
                        return "Open apps will be asked to close first.";
                    }
                    const s = root.remainingTime === 1 ? "1 second" : root.remainingTime + " seconds";
                    if (root.isReboot) {
                        return "FendarOS will restart automatically in " + s + ".";
                    }
                    if (root.isHalt) {
                        return "This PC will shut down automatically in " + s + ".";
                    }
                    return "You will be logged out automatically in " + s + ".";
                }
            }

            // Notes that matter before switching off.
            Repeater {
                model: [
                    { show: sessionsModel.count > 1 && (sdtype !== ShutdownType.ShutdownTypeNone || root.showAllOptions),
                      text: sessionsModel.count === 2 ? "Someone else is also logged in. They may lose unsaved work."
                                                      : (sessionsModel.count - 1) + " other people are logged in. They may lose unsaved work." },
                    { show: rebootToFirmwareSetup, text: "After restarting, the PC opens its firmware (UEFI) settings." },
                    { show: rebootToBootLoaderMenu, text: "After restarting, the PC shows the boot menu." },
                    { show: softwareUpdatePending, text: "Updates are ready and will be installed first. Keep the PC plugged in." }
                ]
                delegate: Text {
                    required property var modelData
                    visible: modelData.show
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: 460
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: modelData.text
                    color: "#fcd34d"
                    font.family: "Inter"
                    font.pixelSize: 13
                }
            }

            // Ctrl+Alt+Del / power button: every choice.
            RowLayout {
                visible: root.showAllOptions
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 12
                spacing: 18

                PowerButton {
                    text: "Sleep"
                    iconName: "system-suspend"
                    visible: spdMethods.SuspendState
                    onClicked: root.suspendRequested(2)
                }
                PowerButton {
                    text: "Hibernate"
                    iconName: "system-suspend-hibernate"
                    visible: spdMethods.HibernateState
                    onClicked: root.suspendRequested(4)
                }
                PowerButton {
                    text: softwareUpdatePending ? "Update and Restart" : "Restart"
                    iconName: "system-reboot"
                    visible: maysd
                    onClicked: softwareUpdatePending ? root.rebootUpdateRequested() : root.rebootRequested()
                }
                PowerButton {
                    id: shutDownChoice
                    text: softwareUpdatePending ? "Update and Shut Down" : "Shut Down"
                    iconName: "system-shutdown"
                    primary: true
                    visible: maysd
                    focus: root.showAllOptions
                    onClicked: softwareUpdatePending ? root.haltUpdateRequested() : root.haltRequested()
                }
                PowerButton {
                    text: "Log Out"
                    iconName: "system-log-out"
                    visible: canLogout
                    onClicked: root.logoutRequested()
                }
                PowerButton {
                    text: "Lock"
                    iconName: "system-lock-screen"
                    onClicked: root.lockScreenRequested()
                }
            }

            // One action chosen: Cancel or do it now.
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 12
                spacing: 12

                TextButton {
                    text: "Cancel"
                    onClicked: root.cancelRequested()
                }
                TextButton {
                    visible: !root.showAllOptions
                    primary: true
                    focus: !root.showAllOptions
                    text: root.isReboot ? (softwareUpdatePending ? "Update and Restart" : "Restart")
                        : root.isHalt ? (softwareUpdatePending ? "Update and Shut Down" : "Shut Down")
                        : "Log Out"
                    onClicked: root.doAction()
                }
            }

            Text {
                visible: softwareUpdatePending
                Layout.alignment: Qt.AlignHCenter
                text: "<a href=\"#\">Don't install the updates now</a>"
                textFormat: Text.StyledText
                linkColor: "#c4b5fd"
                font.family: "Inter"
                font.pixelSize: 13
                onLinkActivated: root.cancelSoftwareUpdateRequested()
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        text: "Esc to cancel"
        color: Qt.rgba(1, 1, 1, 0.5)
        font.family: "Inter"
        font.pixelSize: 12
    }
}
