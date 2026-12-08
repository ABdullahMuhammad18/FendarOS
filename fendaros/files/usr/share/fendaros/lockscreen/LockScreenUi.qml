/*
    FendarOS lock screen.

    Replaces Plasma's LockScreenUi.qml (the original is kept by dpkg-divert as
    LockScreenUi.qml.debian). The authentication logic follows Plasma's own lock
    screen (GPL-2.0-or-later, Aleix Pol Gonzalez and the Plasma team); the look is
    FendarOS: a big clock over the wallpaper, and the picture, name and a glass
    password field near the bottom once you touch a key or the mouse.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQml
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.workspace.components as PW
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker

import org.kde.plasma.private.sessions
import org.kde.breeze.components

Item {
    id: lockScreenUi

    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software

    // Which ways of unlocking this PC has, written by FendarOS (fendaros-face,
    // fendaros-auth-hints): small marker pictures, because the lock screen may
    // not read files.
    readonly property bool faceUnlock: faceProbe.status === Image.Ready
    readonly property bool fingerprintReader: fingerprintProbe.status === Image.Ready
    readonly property bool smartcardReader: smartcardProbe.status === Image.Ready
    Image { id: faceProbe; visible: false; asynchronous: false; source: "file:///etc/fendaros/auth/face.png" }
    Image { id: fingerprintProbe; visible: false; asynchronous: false; source: "file:///run/fendaros/auth/fingerprint.png" }
    Image { id: smartcardProbe; visible: false; asynchronous: false; source: "file:///run/fendaros/auth/smartcard.png" }

    property bool passwordless: false

    function handleMessage(msg) {
        if (!msg) {
            return;
        }
        if (!root.notification) {
            root.notification += msg;
        } else if (root.notification.includes(msg)) {
            root.notificationRepeated();
        } else {
            root.notification += "\n" + msg;
        }
    }

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) { // the fingerprint / smart card authenticators report on their own
                return;
            }
            lockScreenUi.handleMessage(i18nd("plasma_shell_org.kde.plasma.desktop", "Unlocking failed"));
            graceLockTimer.restart();
            notificationRemoveTimer.restart();
            rejectPasswordAnimation.start();
        }
        function onSucceeded() {
            // Face unlock (Howdy) and fingerprints succeed without a password
            // prompt: unlock straight away, like Windows Hello.
            if (authenticator.hadPrompt || lockScreenUi.faceUnlock || lockScreenUi.fingerprintReader) {
                Qt.quit();
            } else {
                lockScreenUi.passwordless = true;
                lockScreenRoot.uiVisible = true;
            }
        }
        function onInfoMessageChanged() {
            lockScreenUi.handleMessage(authenticator.infoMessage);
        }
        function onErrorMessageChanged() {
            lockScreenUi.handleMessage(authenticator.errorMessage);
        }
        function onPromptChanged(msg) {
            lockScreenUi.handleMessage(authenticator.prompt);
        }
        function onPromptForSecretChanged(msg) {
            mainBlock.mainPasswordBox.revealed = false;
            mainBlock.mainPasswordBox.forceActiveFocus();
        }
        function onNoninteractiveError(kind, auth) {
            if ((kind & ScreenLocker.Authenticator.Fingerprint && lockScreenUi.fingerprintReader)
                    || (kind & ScreenLocker.Authenticator.Smartcard && lockScreenUi.smartcardReader)) {
                lockScreenUi.handleMessage(auth.errorMessage);
                notificationRemoveTimer.restart();
            }
        }
    }

    SessionManagement {
        id: sessionManagement
    }

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    Connections {
        target: sessionManagement
        function onAboutToSuspend() {
            root.clearPassword();
        }
    }

    RejectPasswordAnimation {
        id: rejectPasswordAnimation
        target: mainBlock.prompt
    }

    MouseArea {
        id: lockScreenRoot

        property bool uiVisible: false
        property bool blockUI: mainStack.depth > 1 || mainBlock.mainPasswordBox.text.length > 0 || inputPanel.keyboardActive

        x: parent.x
        y: parent.y
        width: parent.width
        height: parent.height
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        drag.filterChildren: true
        onPressed: uiVisible = true
        onPositionChanged: uiVisible = true
        onUiVisibleChanged: {
            if (blockUI) {
                fadeoutTimer.running = false;
            } else if (uiVisible) {
                fadeoutTimer.restart();
            }
            authenticator.startAuthenticating();
        }
        onBlockUIChanged: {
            if (blockUI) {
                fadeoutTimer.running = false;
                uiVisible = true;
            } else {
                fadeoutTimer.restart();
            }
        }
        Keys.onEscapePressed: {
            // Escape turns the screen off; do not bring up the password field for it.
            if (uiVisible) {
                uiVisible = false;
                if (inputPanel.keyboardActive) {
                    inputPanel.showHide();
                }
                root.clearPassword();
            }
        }
        Keys.onPressed: event => {
            uiVisible = true;
            event.accepted = false;
        }
        Timer {
            id: fadeoutTimer
            interval: 10000
            onTriggered: {
                if (!lockScreenRoot.blockUI) {
                    mainBlock.mainPasswordBox.revealed = false;
                    lockScreenRoot.uiVisible = false;
                }
            }
        }
        Timer {
            id: notificationRemoveTimer
            interval: 3000
            onTriggered: root.notification = ""
        }
        Timer {
            id: graceLockTimer
            interval: 3000
            onTriggered: {
                root.clearPassword();
                authenticator.startAuthenticating();
            }
        }

        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity {
            NumberAnimation { duration: 500; easing.type: Easing.InOutQuad }
        }

        Backdrop {
            anchors.fill: parent
            source: wallpaper
            amount: lockScreenRoot.uiVisible ? 1 : 0
            onAmountChanged: if (amount === 0 || amount === 1) console.debug("FendarOS lock screen: backdrop", amount, "ui", lockScreenRoot.uiVisible)
        }

        BigClock {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(lockScreenRoot.height * 0.075)
            screenHeight: lockScreenRoot.height
            visible: config.alwaysShowClock || lockScreenRoot.uiVisible
        }

        Loader {
            anchors.top: clock.bottom
            anchors.topMargin: Kirigami.Units.gridUnit * 2
            anchors.horizontalCenter: parent.horizontalCenter
            width: Kirigami.Units.gridUnit * 20
            active: config.showMediaControls
            source: "MediaControls.qml"
        }

        QQC2.StackView {
            id: mainStack
            anchors.left: parent.left
            anchors.right: parent.right
            height: lockScreenRoot.height
            focus: true
            visible: opacity > 0
            opacity: lockScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: 360; easing.type: Easing.InOutQuad }
            }

            initialItem: FocusScope {
                id: mainBlock

                readonly property alias mainPasswordBox: prompt.passwordField
                readonly property alias prompt: prompt
                // what must stay above the on-screen keyboard
                readonly property real visibleBoundary: prompt.y + prompt.height

                enabled: !graceLockTimer.running
                focus: true

                // the same password text on every screen (Plasma's PasswordSync)
                Component.onCompleted: prompt.passwordField.text = Qt.binding(() => PasswordSync.password)
                Binding {
                    target: PasswordSync
                    property: "password"
                    value: prompt.passwordField.text
                }

                Connections {
                    target: root
                    function onClearPassword() {
                        prompt.passwordField.forceActiveFocus();
                        prompt.passwordField.text = "";
                        prompt.passwordField.text = Qt.binding(() => PasswordSync.password);
                    }
                    function onNotificationRepeated() {
                        rejectPasswordAnimation.start();
                    }
                }

                UserPrompt {
                    id: prompt
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.round(lockScreenRoot.height * 0.12)
                    focus: true
                    avatarSize: Math.round(Math.min(112, lockScreenRoot.height * 0.1))
                    avatarSource: kscreenlocker_userImage !== ""
                        ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/")
                        : ""
                    displayName: kscreenlocker_userName
                    needsPassword: !lockScreenUi.passwordless
                    capsLock: capsLockState.locked
                    placeholder: i18nd("plasma_shell_org.kde.plasma.desktop", "Password")
                    unlockText: i18nd("plasma_shell_org.kde.plasma.desktop", "Unlock")
                    notification: root.notification
                    hint: {
                        if (lockScreenUi.faceUnlock) {
                            return "Look at the camera, or type your password";
                        }
                        const fingerprint = lockScreenUi.fingerprintReader
                            && (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Fingerprint);
                        const smartcard = lockScreenUi.smartcardReader
                            && (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Smartcard);
                        if (fingerprint) {
                            return "Touch the fingerprint reader, or type your password";
                        }
                        if (smartcard) {
                            return "Insert your smart card, or type your password";
                        }
                        return "";
                    }
                    onSubmit: password => {
                        if (lockScreenUi.passwordless) {
                            Qt.quit();
                            return;
                        }
                        if (!lockScreenRoot.uiVisible) {
                            return;
                        }
                        // move focus away first (works round QTBUG-55460)
                        mainBlock.forceActiveFocus();
                        authenticator.respond(password);
                    }
                }

                QQC2.StackView.onStatusChanged: {
                    if (QQC2.StackView.status === QQC2.StackView.Activating) {
                        prompt.passwordField.text = "";
                        prompt.passwordField.text = Qt.binding(() => PasswordSync.password);
                        prompt.passwordField.focus = true;
                        root.notification = "";
                    }
                }
            }
        }

        VirtualKeyboardLoader {
            id: inputPanel
            z: 1
            screenRoot: lockScreenRoot
            mainStack: mainStack
            mainBlock: mainBlock
            passwordField: mainBlock.mainPasswordBox
        }

        Loader {
            z: 2
            active: root.viewVisible
            source: "LockOsd.qml"
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: Kirigami.Units.gridUnit
            }
        }

        // battery, top right
        Battery {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Kirigami.Units.gridUnit
            opacity: mainStack.opacity
        }

        // sleep and switch user, bottom right
        Row {
            id: actions
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Kirigami.Units.gridUnit * 1.5
            spacing: Kirigami.Units.gridUnit
            opacity: mainStack.opacity
            visible: opacity > 0

            GlassButton {
                text: i18nd("plasma_shell_org.kde.plasma.desktop", "Slee&p")
                iconName: "system-suspend"
                visible: root.suspendToRamSupported
                onClicked: root.suspendToRam()
            }
            GlassButton {
                text: i18nd("plasma_shell_org.kde.plasma.desktop", "&Hibernate")
                iconName: "system-suspend-hibernate"
                visible: root.suspendToDiskSupported
                onClicked: root.suspendToDisk()
            }
            GlassButton {
                text: i18nd("plasma_shell_org.kde.plasma.desktop", "Switch &User")
                iconName: "system-switch-user"
                visible: sessionManagement.canSwitchUser
                onClicked: sessionManagement.switchUser()
            }
        }

        // on-screen keyboard and keyboard layout, bottom left
        RowLayout {
            id: footer
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Kirigami.Units.gridUnit
            spacing: Kirigami.Units.smallSpacing
            opacity: mainStack.opacity
            visible: opacity > 0

            PlasmaComponents3.ToolButton {
                id: virtualKeyboardButton
                focusPolicy: Qt.TabFocus
                text: i18ndc("plasma_shell_org.kde.plasma.desktop", "Button to show/hide virtual keyboard", "Virtual Keyboard")
                icon.name: inputPanel.keyboardActive ? "input-keyboard-virtual-on" : "input-keyboard-virtual-off"
                onClicked: {
                    mainBlock.mainPasswordBox.forceActiveFocus();
                    inputPanel.showHide();
                }
                visible: inputPanel.status === Loader.Ready
            }

            PlasmaComponents3.ToolButton {
                id: keyboardButton
                focusPolicy: Qt.TabFocus
                Accessible.description: i18ndc("plasma_shell_org.kde.plasma.desktop", "Button to change keyboard layout", "Switch layout")
                icon.name: "input-keyboard"
                PW.KeyboardLayoutSwitcher {
                    id: keyboardLayoutSwitcher
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                }
                text: keyboardLayoutSwitcher.layoutNames.longName
                onClicked: keyboardLayoutSwitcher.keyboardLayout.switchToNextLayout()
                visible: keyboardLayoutSwitcher.hasMultipleKeyboardLayouts
            }
        }
    }
}
