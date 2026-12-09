/*
    FendarOS lock screen.

    Replaces Plasma's LockScreenUi.qml (the original is kept by dpkg-divert as
    LockScreenUi.qml.debian). The authentication logic follows Plasma's own lock
    screen (GPL-2.0-or-later, Aleix Pol Gonzalez and the Plasma team); the look is
    FendarOS: a big clock over the wallpaper, Wi-Fi and battery in the corner,
    what's playing on a glass card, and the picture, name and a glass password
    field near the bottom once you touch a key or the mouse. With face unlock a
    ring turns around the picture while the camera looks for you, and a tick
    shows when it knows you; unlocking clears the blur and glides the clock away.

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
import QtCore
import "../../../../../fendaros/qml/birthday"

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

    // Face unlock (Howdy runs first in the password check): looking for the
    // face from the start of a check until the password is asked for, the
    // check ends, or a few seconds pass.
    property bool faceScanning: false
    property bool faceRecognised: false
    property bool faceMissed: false
    // a password was sent: success then needs no tick
    property bool passwordSent: false

    // A greeting under the clock ("Good morning, Abdullah"); on your birthday
    // (fendaros-birthday puts a marker in your cache folder) a happy birthday
    // and confetti.
    readonly property string firstName: {
        const n = String(kscreenlocker_userName || "").trim().split(" ")[0];
        return n.charAt(0).toUpperCase() + n.slice(1);
    }
    property int hour: new Date().getHours()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: lockScreenUi.hour = new Date().getHours() }
    Image {
        id: birthdayProbe
        visible: false
        asynchronous: false
        cache: false
        source: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/fendaros/birthday-today.png"
    }
    readonly property bool birthday: birthdayProbe.status === Image.Ready
    readonly property string greeting: {
        if (birthday) {
            return firstName ? "Happy birthday, " + firstName + "!" : "Happy birthday!";
        }
        const part = hour >= 5 && hour < 12 ? "Good morning" : hour >= 12 && hour < 17 ? "Good afternoon" : hour >= 17 && hour < 22 ? "Good evening" : "Hello";
        return firstName ? part + ", " + firstName : part;
    }
    // the unlock animation is running
    property bool unlocking: false

    function startFaceScan() {
        if (!faceUnlock || passwordless || unlocking) {
            return;
        }
        faceMissed = false;
        faceScanning = true;
        faceScanTimeout.restart();
    }
    function endFaceScan(missed) {
        if (faceScanning && missed) {
            faceMissed = true;
        }
        faceScanning = false;
        faceScanTimeout.stop();
    }
    // Unlock with a short goodbye: a tick for face/fingerprint, then the blur
    // clears and the clock and password field glide away.
    function finishUnlock(withTick) {
        console.debug("FendarOS lock screen: unlocking, tick", withTick);
        if (unlocking || tickTimer.running) {
            return;
        }
        endFaceScan(false);
        lockScreenRoot.uiVisible = true;
        if (withTick) {
            faceRecognised = true;
            tickTimer.start();
        } else {
            unlocking = true;
            quitTimer.start();
        }
    }

    Timer {
        id: faceScanTimeout
        interval: 7000
        onTriggered: lockScreenUi.endFaceScan(true)
    }
    Timer {
        id: tickTimer
        interval: 480
        onTriggered: {
            lockScreenUi.unlocking = true;
            quitTimer.start();
        }
    }
    Timer {
        id: quitTimer
        interval: 420
        onTriggered: Qt.quit()
    }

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
            console.debug("FendarOS lock screen: check failed");
            lockScreenUi.endFaceScan(!lockScreenUi.passwordSent);
            lockScreenUi.passwordSent = false;
            lockScreenUi.handleMessage(i18nd("plasma_shell_org.kde.plasma.desktop", "Unlocking failed"));
            graceLockTimer.restart();
            notificationRemoveTimer.restart();
            rejectPasswordAnimation.start();
        }
        function onSucceeded() {
            console.debug("FendarOS lock screen: check succeeded, prompt", authenticator.hadPrompt, "password", lockScreenUi.passwordSent);
            // Face unlock (Howdy) and fingerprints succeed without a password
            // prompt: unlock straight away, like Windows Hello.
            if (authenticator.hadPrompt || lockScreenUi.faceUnlock || lockScreenUi.fingerprintReader) {
                lockScreenUi.finishUnlock(!lockScreenUi.passwordSent && (lockScreenUi.faceUnlock || lockScreenUi.fingerprintReader));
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
            // the face check is over (it runs before the password is asked for)
            lockScreenUi.endFaceScan(true);
            mainBlock.mainPasswordBox.revealed = false;
            mainBlock.mainPasswordBox.forceActiveFocus();
        }
        function onStateChanged() {
            // 1: a new check started (0: idle)
            if (authenticator.state === 1) {
                lockScreenUi.startFaceScan();
            } else {
                lockScreenUi.endFaceScan(false);
            }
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
            amount: lockScreenRoot.uiVisible && !lockScreenUi.unlocking ? 1 : 0
            onAmountChanged: if (amount === 0 || amount === 1) console.debug("FendarOS lock screen: backdrop", amount, "ui", lockScreenRoot.uiVisible)
        }

        BigClock {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(lockScreenRoot.height * 0.075)
            screenHeight: lockScreenRoot.height
            visible: config.alwaysShowClock || lockScreenRoot.uiVisible
            opacity: lockScreenUi.unlocking ? 0 : 1
            transform: Translate {
                y: lockScreenUi.unlocking ? -clock.height * 0.3 : 0
                Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
        }

        // birthday confetti over the top of the screen
        Confetti {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: parent.height * 0.6
            count: 70
            running: lockScreenUi.birthday && !lockScreenUi.unlocking
            visible: running
            opacity: 0.85
        }

        Text {
            id: greetingLabel
            anchors.top: clock.bottom
            anchors.topMargin: Math.round(lockScreenRoot.height * 0.004)
            anchors.horizontalCenter: parent.horizontalCenter
            text: lockScreenUi.greeting
            color: lockScreenUi.birthday ? "#fbcfe8" : Qt.rgba(1, 1, 1, 0.86)
            font.family: "Inter"
            font.weight: lockScreenUi.birthday ? Font.Bold : Font.Medium
            font.pixelSize: Math.round(lockScreenRoot.height * (lockScreenUi.birthday ? 0.03 : 0.022))
            visible: clock.visible
            opacity: lockScreenUi.unlocking ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 300 } }
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.25)
        }

        // what's playing
        Loader {
            id: media
            anchors.top: greetingLabel.bottom
            anchors.topMargin: Kirigami.Units.gridUnit * 1.2
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(Kirigami.Units.gridUnit * 22, lockScreenRoot.width - Kirigami.Units.gridUnit * 4)
            height: item ? item.implicitHeight : 0
            active: config.showMediaControls
            source: "LockMedia.qml"
            opacity: lockScreenUi.unlocking ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 300 } }
            Connections {
                target: media.item
                ignoreUnknownSignals: true
                function onInteracted() {
                    fadeoutTimer.restart();
                }
            }
        }

        QQC2.StackView {
            id: mainStack
            anchors.left: parent.left
            anchors.right: parent.right
            height: lockScreenRoot.height
            focus: true
            visible: opacity > 0
            opacity: lockScreenRoot.uiVisible && !lockScreenUi.unlocking ? 1 : 0
            scale: lockScreenUi.unlocking ? 0.96 : 1
            Behavior on opacity {
                NumberAnimation { duration: 360; easing.type: Easing.InOutQuad }
            }
            Behavior on scale {
                NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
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
                    faceScanning: lockScreenUi.faceScanning
                    faceRecognised: lockScreenUi.faceRecognised
                    needsPassword: !lockScreenUi.passwordless
                    capsLock: capsLockState.locked
                    placeholder: i18nd("plasma_shell_org.kde.plasma.desktop", "Password")
                    unlockText: i18nd("plasma_shell_org.kde.plasma.desktop", "Unlock")
                    notification: root.notification
                    hint: {
                        if (lockScreenUi.faceRecognised) {
                            return "";
                        }
                        if (lockScreenUi.faceUnlock) {
                            if (lockScreenUi.faceScanning) {
                                return "Looking for you…";
                            }
                            if (lockScreenUi.faceMissed) {
                                return "Face not recognised. Type your password";
                            }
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
                            lockScreenUi.finishUnlock(false);
                            return;
                        }
                        if (!lockScreenRoot.uiVisible || lockScreenUi.unlocking) {
                            return;
                        }
                        // move focus away first (works round QTBUG-55460)
                        mainBlock.forceActiveFocus();
                        lockScreenUi.passwordSent = true;
                        console.debug("FendarOS lock screen: password sent");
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

        // Wi-Fi and battery, top right, like the top bar
        Row {
            id: status
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Math.round(Kirigami.Units.gridUnit * 0.8)
            anchors.rightMargin: Kirigami.Units.gridUnit
            spacing: Math.round(Kirigami.Units.gridUnit * 0.7)
            opacity: lockScreenUi.unlocking ? 0 : 0.92
            Behavior on opacity { NumberAnimation { duration: 300 } }

            Loader {
                anchors.verticalCenter: parent.verticalCenter
                source: "WifiStatus.qml"
            }
            Loader {
                anchors.verticalCenter: parent.verticalCenter
                source: "LockBattery.qml"
            }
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
