/*
    FendarOS login screen (SDDM theme).

    Same look as the FendarOS lock screen: a big clock over the blurred
    wallpaper, the picture and name of the person logging in, and a glass
    password field. Behaviour follows Plasma's Breeze login theme
    (LGPL-2.0-or-later, David Edmundson and the Plasma team).

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.kirigami as Kirigami

import org.kde.breeze.components

Item {
    id: root

    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
    Kirigami.Theme.inherit: false

    width: 1600
    height: 900

    property string notificationMessage
    property int currentUser: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property bool otherUser: userList.count === 0

    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    // the people who can log in
    ListModel { id: userList }
    Instantiator {
        model: userModel
        delegate: QtObject {
            required property string name
            required property string realName
            required property string icon
            required property bool needsPassword
        }
        onObjectAdded: (index, user) => userList.insert(index, {
            name: user.name,
            realName: user.realName,
            icon: user.icon,
            needsPassword: user.needsPassword
        })
        onObjectRemoved: (index, user) => userList.remove(index)
    }
    readonly property var user: userList.count > 0 ? userList.get(Math.min(currentUser, userList.count - 1)) : null

    function avatarFor(icon) {
        // SDDM's stand-in picture is replaced by the first letter of the name
        if (!icon || icon.indexOf("/sddm/faces/") >= 0) {
            return "";
        }
        return icon.startsWith("/") ? "file://" + icon : icon;
    }

    function login() {
        const prompt = mainBlock.prompt;
        const name = root.otherUser ? prompt.userNameField.text : (root.user ? root.user.name : "");
        if (!name) {
            prompt.userNameField.forceActiveFocus();
            return;
        }
        root.notificationMessage = "";
        mainStack.enabled = false;
        sddm.login(name, prompt.passwordField.text, sessionPicker.currentIndex);
    }

    Item {
        id: wallpaper
        anchors.fill: parent
        Repeater {
            model: screenModel
            Image {
                x: geometry.x
                y: geometry.y
                width: geometry.width
                height: geometry.height
                source: config.background
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(width, height)
                asynchronous: false
            }
        }
    }

    MouseArea {
        id: loginScreenRoot
        anchors.fill: parent
        hoverEnabled: true

        Backdrop {
            anchors.fill: parent
            source: wallpaper
            amount: 0.9
        }

        BigClock {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(root.height * 0.075)
            screenHeight: root.height
            visible: config.showClock !== "false"
        }

        RejectPasswordAnimation {
            id: rejectPasswordAnimation
            target: mainBlock.prompt
        }

        QQC2.StackView {
            id: mainStack
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.height
            focus: true

            Behavior on opacity {
                NumberAnimation { duration: 300 }
            }

            // SDDM may show the window before it can take focus
            Timer {
                running: true
                repeat: false
                interval: 200
                onTriggered: mainStack.forceActiveFocus()
            }

            initialItem: FocusScope {
                id: mainBlock
                readonly property alias prompt: prompt
                readonly property real visibleBoundary: prompt.y + prompt.height
                focus: true

                UserPrompt {
                    id: prompt
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.round(root.height * (userList.count > 1 ? 0.17 : 0.12))
                    focus: true
                    avatarSize: Math.round(Math.min(120, root.height * 0.105))
                    askUserName: root.otherUser
                    displayName: root.user ? (root.user.realName || root.user.name) : ""
                    avatarSource: root.otherUser ? "" : root.avatarFor(root.user ? root.user.icon : "")
                    needsPassword: root.otherUser || !root.user || root.user.needsPassword
                    capsLock: capsLockState.locked
                    placeholder: i18nd("plasma-desktop-sddm-theme", "Password")
                    userNamePlaceholder: i18nd("plasma-desktop-sddm-theme", "Username")
                    unlockText: i18nd("plasma-desktop-sddm-theme", "Log In")
                    notification: root.notificationMessage
                    onSubmit: root.login()
                }

                Component.onCompleted: {
                    if (root.otherUser) {
                        prompt.userNameField.forceActiveFocus();
                    } else {
                        prompt.passwordField.forceActiveFocus();
                    }
                }
            }
        }

        // the other people on this computer, and "Other..."
        Row {
            id: switcher
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(root.height * 0.045)
            spacing: Kirigami.Units.gridUnit * 1.2
            visible: userList.count > 1 || (userList.count === 1 && !root.otherUser)
            opacity: mainStack.opacity

            Repeater {
                model: userList
                delegate: Item {
                    id: chip
                    required property int index
                    required property string name
                    required property string realName
                    required property string icon
                    width: 64
                    height: 78
                    visible: userList.count > 1
                    opacity: index === root.currentUser && !root.otherUser ? 1 : (chipArea.containsMouse ? 0.9 : 0.6)
                    Avatar {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 46
                        source: root.avatarFor(chip.icon)
                        name: chip.realName || chip.name
                        selected: chip.index === root.currentUser && !root.otherUser
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width + 16
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: chip.realName || chip.name
                        color: "white"
                        font.family: "Inter"
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: chipArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.otherUser = false;
                            root.currentUser = chip.index;
                            mainBlock.prompt.passwordField.text = "";
                            mainBlock.prompt.passwordField.forceActiveFocus();
                        }
                    }
                }
            }

            GlassButton {
                size: 46
                iconName: root.otherUser ? "system-users" : "system-user-prompt"
                text: root.otherUser ? i18nd("plasma-desktop-sddm-theme", "List Users")
                                     : i18ndc("plasma-desktop-sddm-theme", "For switching to a username and password prompt", "Other…")
                visible: userList.count > 0
                onClicked: {
                    root.otherUser = !root.otherUser;
                    if (root.otherUser) {
                        mainBlock.prompt.userNameField.forceActiveFocus();
                    } else {
                        mainBlock.prompt.passwordField.forceActiveFocus();
                    }
                }
            }
        }

        VirtualKeyboardLoader {
            id: inputPanel
            z: 1
            screenRoot: loginScreenRoot
            mainStack: mainStack
            mainBlock: mainBlock
            passwordField: mainBlock.prompt.passwordField
        }

        // battery and computer name, top right
        RowLayout {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Kirigami.Units.gridUnit
            spacing: Kirigami.Units.gridUnit
            Battery {}
            Text {
                text: sddm.hostName
                color: Qt.rgba(1, 1, 1, 0.8)
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }

        // sleep, restart, shut down
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Kirigami.Units.gridUnit * 1.5
            spacing: Kirigami.Units.gridUnit
            opacity: mainStack.opacity

            GlassButton {
                iconName: "system-suspend"
                text: i18ndc("plasma-desktop-sddm-theme", "Suspend to RAM", "Sleep")
                visible: sddm.canSuspend
                onClicked: sddm.suspend()
            }
            GlassButton {
                iconName: "system-reboot"
                text: i18nd("plasma-desktop-sddm-theme", "Restart")
                visible: sddm.canReboot
                onClicked: sddm.reboot()
            }
            GlassButton {
                iconName: "system-shutdown"
                text: i18nd("plasma-desktop-sddm-theme", "Shut Down")
                visible: sddm.canPowerOff
                onClicked: sddm.powerOff()
            }
        }

        // desktop session, keyboard layout, on-screen keyboard
        RowLayout {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Kirigami.Units.gridUnit
            spacing: Kirigami.Units.smallSpacing
            opacity: mainStack.opacity

            PlasmaComponents3.ToolButton {
                text: i18ndc("plasma-desktop-sddm-theme", "Button to show/hide virtual keyboard", "Virtual Keyboard")
                icon.name: inputPanel.keyboardActive ? "input-keyboard-virtual-on" : "input-keyboard-virtual-off"
                onClicked: {
                    mainBlock.prompt.passwordField.forceActiveFocus();
                    inputPanel.showHide();
                }
                visible: inputPanel.status === Loader.Ready
            }

            PlasmaComponents3.ToolButton {
                id: layoutButton
                property int currentIndex: keyboard.currentLayout
                icon.name: "input-keyboard"
                text: keyboard.layouts[currentIndex]?.shortName ?? ""
                visible: keyboard.layouts.length > 1
                onClicked: {
                    keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length;
                }
            }

            PlasmaComponents3.ToolButton {
                id: sessionPicker
                property int currentIndex: sessionModel.lastIndex
                icon.name: "computer"
                text: sessions.objectAt(currentIndex)?.text ?? ""
                visible: sessionMenu.count > 1
                checkable: true
                checked: sessionMenu.opened
                onToggled: {
                    if (checked) {
                        sessionMenu.popup(sessionPicker, 0, -sessionMenu.height);
                    } else {
                        sessionMenu.dismiss();
                    }
                }
                PlasmaComponents3.Menu {
                    id: sessionMenu
                    Kirigami.Theme.colorSet: Kirigami.Theme.Window
                    Kirigami.Theme.inherit: false
                    Instantiator {
                        id: sessions
                        model: sessionModel
                        onObjectAdded: (index, object) => sessionMenu.insertItem(index, object)
                        onObjectRemoved: (index, object) => sessionMenu.removeItem(object)
                        delegate: PlasmaComponents3.MenuItem {
                            required property int index
                            required property string name
                            text: name
                            onTriggered: sessionPicker.currentIndex = index
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.notificationMessage = i18nd("plasma-desktop-sddm-theme", "Login Failed");
            mainStack.enabled = true;
            mainBlock.prompt.passwordField.text = "";
            mainBlock.prompt.passwordField.forceActiveFocus();
            rejectPasswordAnimation.start();
        }
        function onLoginSucceeded() {
            // SDDM closes the greeter soon after this; just fade out
            mainStack.opacity = 0;
        }
    }

    onNotificationMessageChanged: {
        if (notificationMessage) {
            notificationResetTimer.restart();
        }
    }

    Timer {
        id: notificationResetTimer
        interval: 3000
        onTriggered: root.notificationMessage = ""
    }

    // Starts as the FendarOS start-up screen (same picture, same places as
    // Plymouth's last frame), then fades into the login screen: no jump, no
    // flash. Set up by "fendaros-boot-screens sync" (theme.conf.user).
    Loader {
        id: handoff
        anchors.fill: parent
        z: 1000
        active: String(config.handoff) === "true"
        source: "file:///usr/share/fendaros/boot/qml/BootColumn.qml"
        readonly property bool still: String(config.reducedMotion) === "true"
        onLoaded: {
            item.kind = "boot";
            item.textImage = "file:///usr/share/plymouth/themes/fendaros/text-starting.png";
            item.still = still;
        }
        NumberAnimation {
            id: handoffFade
            target: handoff.item
            property: "opacity"
            to: 0
            duration: 450
            easing.type: Easing.OutCubic
            onFinished: handoff.active = false
        }
        Timer {
            interval: 250
            running: handoff.status === Loader.Ready
            onTriggered: handoff.still ? (handoff.active = false) : handoffFade.start()
        }
    }
}
