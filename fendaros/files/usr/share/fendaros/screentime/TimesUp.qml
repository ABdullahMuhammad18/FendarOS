/*
    Screen Time's "time's up" screen (fendaros-timesup): over the whole screen,
    a card that says which app reached its limit (or that it is Downtime) and
    three choices. Keys: Tab / arrows move, Enter chooses, Esc = Close the app.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window

Window {
    id: win
    required property var backend
    readonly property real u: Math.max(0.8, Math.min(2.2, Math.min(width, height) / 1080))

    title: "Screen Time"
    flags: Qt.FramelessWindowHint
    color: "#d905070b"
    visibility: Window.FullScreen
    visible: true
    onClosing: (close) => { close.accepted = false }    // choose, do not close

    Component.onCompleted: { showFullScreen(); requestActivate(); closeButton.forceActiveFocus() }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 560 * win.u)
        height: column.implicitHeight + 56 * win.u
        radius: 28 * win.u
        color: "#f00b1018"
        border.color: "#263348"
        border.width: 1

        Column {
            id: column
            anchors.centerIn: parent
            width: parent.width - 64 * win.u
            spacing: 14 * win.u

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: win.backend.kind === "limit" ? "file:///usr/share/icons/hicolor/scalable/apps/fendaros-screentime.svg" : ""
                visible: win.backend.kind === "limit"
                width: 72 * win.u
                height: width
                sourceSize.width: width * 2
                sourceSize.height: height * 2
            }
            // Downtime: a moon
            Canvas {
                visible: win.backend.kind === "downtime"
                anchors.horizontalCenter: parent.horizontalCenter
                width: 72 * win.u
                height: width
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.fillStyle = "#8bc5ff";
                    c.beginPath(); c.arc(width / 2, height / 2, width * 0.38, 0, Math.PI * 2); c.fill();
                    c.globalCompositeOperation = "destination-out";
                    c.beginPath(); c.arc(width * 0.68, height * 0.36, width * 0.32, 0, Math.PI * 2); c.fill();
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: win.backend.title
                color: "#f5f7fb"
                font.family: "Inter"
                font.pixelSize: Math.round(28 * win.u)
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: win.backend.detail
                color: "#8f9bad"
                font.family: "Inter"
                font.pixelSize: Math.round(17 * win.u)
                lineHeight: 1.15
            }
            Item { width: 1; height: 6 * win.u }
            Choice {
                id: closeButton
                width: parent.width
                text: win.backend.closeText
                primary: true
                onActivated: win.backend.choose("close")
                KeyNavigation.down: moreButton
                KeyNavigation.tab: moreButton
            }
            Choice {
                id: moreButton
                width: parent.width
                text: "15 more minutes"
                onActivated: win.backend.choose("more")
                KeyNavigation.up: closeButton
                KeyNavigation.down: ignoreButton
                KeyNavigation.tab: ignoreButton
            }
            Choice {
                id: ignoreButton
                width: parent.width
                text: win.backend.ignoreText
                onActivated: win.backend.choose("ignore")
                KeyNavigation.up: moreButton
                KeyNavigation.tab: closeButton
            }
        }
    }

    Shortcut { sequences: ["Escape"]; onActivated: win.backend.choose("close") }

    component Choice: Rectangle {
        id: b
        property string text: ""
        property bool primary: false
        signal activated()
        activeFocusOnTab: true
        height: 46 * win.u
        radius: 12 * win.u
        color: primary ? (area.containsMouse || activeFocus ? "#2b5f96" : "#1a385a")
                       : (area.containsMouse || activeFocus ? "#1a2433" : "#101824")
        border.width: activeFocus ? 2 : 1
        border.color: activeFocus ? "#70e4ff" : "#263348"
        Accessible.role: Accessible.Button
        Accessible.name: text
        Text {
            anchors.centerIn: parent
            text: b.text
            color: "#dbe8fb"
            font.family: "Inter"
            font.pixelSize: Math.round(16 * win.u)
            font.weight: Font.Medium
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: b.activated() }
        Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { b.activated(); e.accepted = true; }
        }
    }
}
