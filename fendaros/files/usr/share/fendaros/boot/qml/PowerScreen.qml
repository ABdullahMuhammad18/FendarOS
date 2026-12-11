/*
    FendarOS sign-out, shutdown and restart screen (fendaros-power-screen).
    Full screen while apps close; if an app needs attention, it says which and
    offers "Go back to <App>" (then shrinks to a small bar at the top) or
    "Force shutdown". Everything works from the keyboard: Tab or the arrow keys
    move between buttons, Enter or Space presses, Esc is the safe choice.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window

Item {
    id: root
    required property var backend
    readonly property bool asking: backend.state === "blocked" || backend.state === "slow"

    // show the right window (done here: a Window inside an Item is not shown by bindings)
    function place() {
        if (backend.full) {
            bar.hide();
            full.showFullScreen();
            full.requestActivate();
        } else {
            full.hide();
            bar.show();
        }
    }
    Component.onCompleted: place()
    Connections {
        target: root.backend
        function onChanged() { root.place() }
    }

    // ------------------------------------------------------------ full screen
    Window {
        id: full
        title: "FendarOS power"
        color: "#05070b"
        flags: Qt.FramelessWindowHint
        // cannot be closed by accident (Alt+F4); a preview closes with Q
        onClosing: (close) => { close.accepted = root.backend.preview }
        onVisibleChanged: if (visible) { requestActivate(); keys.forceActiveFocus(); }

        BootColumn {
            id: column
            anchors.fill: parent
            kind: "power"
            title: root.backend.title
            detail: root.backend.detail
            still: root.backend.still
            lineOpacity: root.asking ? 0 : 1
            // the column moves up a little to make room for the buttons
            transform: Translate {
                y: root.asking ? -40 * column.u : 0
                Behavior on y { enabled: !root.backend.still; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }

        Row {
            id: buttons
            visible: root.asking
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.47 + 70 * column.u
            spacing: 14 * column.u
            PowerButton {
                id: backButton
                text: root.backend.backText
                u: column.u
                primary: true
                onActivated: root.backend.back()
                KeyNavigation.right: forceButton
                KeyNavigation.tab: forceButton
            }
            PowerButton {
                id: forceButton
                text: root.backend.forceText
                u: column.u
                danger: true
                onActivated: root.backend.force()
                KeyNavigation.left: backButton
                KeyNavigation.tab: backButton
            }
        }

        // keyboard: the safe button has focus when the question appears
        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                if (root.backend.preview) {
                    if (e.key === Qt.Key_Q) { root.backend.quitPreview(); e.accepted = true; return; }
                    if (e.key >= Qt.Key_1 && e.key <= Qt.Key_6) { root.backend.previewState(e.key - Qt.Key_1); e.accepted = true; return; }
                }
                if (e.key === Qt.Key_Escape && root.asking) { root.backend.back(); e.accepted = true; }
            }
        }
        Connections {
            target: root.backend
            function onChanged() {
                if (root.asking) backButton.forceActiveFocus();
                else keys.forceActiveFocus();
            }
        }
    }

    // ------------------------------------------------------------ small bar
    // while you deal with the app (for example saving your work)
    Window {
        id: bar
        title: "FendarOS power (waiting)"
        flags: Qt.FramelessWindowHint
        color: "transparent"
        width: Math.ceil(pill.width) + 16
        height: Math.ceil(pill.height) + 16
        x: (Screen.width - width) / 2
        y: 12
        onClosing: (close) => { close.accepted = root.backend.preview }

        Rectangle {
            id: pill
            anchors.centerIn: parent
            readonly property real u: Math.max(0.8, Math.min(2, Screen.height / 1080))
            width: barRow.width + 28 * u
            height: barRow.height + 18 * u
            radius: height / 2
            color: "#e60b1018"
            border.color: "#263348"
            border.width: 1
            Row {
                id: barRow
                anchors.centerIn: parent
                spacing: 14 * pill.u
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    source: Qt.resolvedUrl("../images/power.png")
                    width: 22 * pill.u
                    height: width
                    smooth: true
                    mipmap: true
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.backend.waitingText
                    color: "#dbe8fb"
                    font.family: "Inter"
                    font.pixelSize: Math.round(14 * pill.u)
                }
                PowerButton {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.backend.forceText
                    u: pill.u * 0.82
                    danger: true
                    onActivated: root.backend.force()
                }
            }
        }
    }

    // ------------------------------------------------------------ button
    component PowerButton: Rectangle {
        id: button
        property string text: ""
        property real u: 1
        property bool primary: false
        property bool danger: false
        signal activated()

        activeFocusOnTab: true
        width: label.implicitWidth + 40 * u
        height: 44 * u
        radius: 10 * u
        color: primary ? (mouse.containsMouse || activeFocus ? "#2b5f96" : "#1a385a")
                       : (mouse.containsMouse || activeFocus ? "#1a2433" : "#101824")
        border.width: activeFocus ? 2 : 1
        border.color: activeFocus ? "#70e4ff" : (danger ? "#6b3a46" : "#4e90d9")
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: activated()

        Text {
            id: label
            anchors.centerIn: parent
            text: button.text
            color: button.danger ? "#ffb4bd" : "#dbe8fb"
            font.family: "Inter"
            font.pixelSize: Math.round(15 * button.u)
            font.weight: Font.Medium
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.activated()
        }
        Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                button.activated();
                e.accepted = true;
            }
        }
    }
}
