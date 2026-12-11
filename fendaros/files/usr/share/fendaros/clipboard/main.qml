/*
    FendarOS clipboard history (Win+V): a glass panel above the dock with what
    you copied lately. Enter or click copies it again; Ctrl+V pastes it.
    Ctrl+P pins or unpins, Esc closes. The backend is fendaros-clipboard.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import org.kde.kirigami as Kirigami

Window {
    id: win

    required property var backend
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property real u: Kirigami.Units.gridUnit
    readonly property var shown: backend.items.filter(i => !search.text || i.text.toLowerCase().indexOf(search.text.toLowerCase()) >= 0)
    property int current: 0
    property string copied: ""

    width: Math.round(u * 30)
    height: Math.round(u * 30)
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Clipboard"
    visible: true

    function showMe() {
        copied = "";
        search.text = "";
        current = 0;
        backend.refresh();
        visible = true;
        raise();
        requestActivate();
        search.forceActiveFocus();
    }
    function use(text) {
        backend.use(text);
        copied = text;
        closeTimer.start();
    }
    function move(by) {
        if (shown.length) {
            current = Math.max(0, Math.min(shown.length - 1, current + by));
            list.positionViewAtIndex(current, ListView.Contain);
        }
    }

    Component.onCompleted: showMe()
    onActiveChanged: if (!active && !Qt.application.arguments.includes("--preview")) hideTimer.start()
    Timer { id: hideTimer; interval: 200; onTriggered: if (!win.active) win.visible = false }
    Timer { id: closeTimer; interval: 700; onTriggered: win.visible = false }
    Timer { interval: 1500; repeat: true; running: win.visible && !win.copied; onTriggered: win.backend.refresh() }

    Connections {
        target: win.backend
        function onToggled() { win.visible && win.active ? win.visible = false : win.showMe() }
    }

    Shortcut { sequences: ["Escape"]; onActivated: win.visible = false }
    Shortcut { sequences: ["Ctrl+P"]; onActivated: if (win.shown.length) win.backend.pin(win.shown[win.current].text, !win.shown[win.current].pinned) }

    Rectangle {
        id: panel
        anchors.fill: parent
        anchors.margins: u * 0.5
        radius: 24
        color: Qt.rgba(0.07, 0.065, 0.11, 0.95)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.13)

        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: u * 0.9
            spacing: u * 0.6

            RowLayout {
                Layout.fillWidth: true
                Kirigami.Icon { source: "edit-paste"; Layout.preferredWidth: u * 1.3; Layout.preferredHeight: u * 1.3; color: "white" }
                QQC2.Label { text: "Clipboard"; color: "white"; font.weight: Font.DemiBold; font.pixelSize: Math.round(u * 1.1); Layout.fillWidth: true }
                QQC2.ToolButton {
                    icon.name: "smiley"
                    icon.color: "white"
                    QQC2.ToolTip.text: "Emoji (Win+.)"
                    QQC2.ToolTip.visible: hovered
                    onClicked: { win.visible = false; win.backend.emoji(); }
                }
                QQC2.ToolButton {
                    icon.name: "edit-clear-history"
                    icon.color: "white"
                    enabled: win.backend.items.some(i => !i.pinned)
                    QQC2.ToolTip.text: "Clear all (pinned items stay)"
                    QQC2.ToolTip.visible: hovered
                    onClicked: win.backend.clearAll()
                }
                QQC2.ToolButton {
                    icon.name: "configure"
                    icon.color: "white"
                    QQC2.ToolTip.text: "Clipboard settings"
                    QQC2.ToolTip.visible: hovered
                    onClicked: { win.visible = false; win.backend.settings(); }
                }
            }

            QQC2.TextField {
                id: search
                Layout.fillWidth: true
                placeholderText: "Search what you copied"
                color: "white"
                placeholderTextColor: Qt.rgba(1, 1, 1, 0.45)
                leftPadding: u * 2
                background: Rectangle { radius: 12; color: Qt.rgba(1, 1, 1, 0.08); border.width: search.activeFocus ? 1 : 0; border.color: win.accent }
                Kirigami.Icon { source: "search"; color: Qt.rgba(1, 1, 1, 0.6); width: u; height: u; anchors.verticalCenter: parent.verticalCenter; x: u * 0.6 }
                onTextChanged: win.current = 0
                Keys.onDownPressed: win.move(1)
                Keys.onUpPressed: win.move(-1)
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_PageDown) { win.move(5); e.accepted = true; }
                    else if (e.key === Qt.Key_PageUp) { win.move(-5); e.accepted = true; }
                }
                onAccepted: if (win.shown.length) win.use(win.shown[win.current].text)
            }

            // copied banner
            Rectangle {
                visible: win.copied !== ""
                Layout.fillWidth: true
                implicitHeight: u * 2.4
                radius: 12
                color: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.3)
                QQC2.Label {
                    anchors.centerIn: parent
                    text: "Copied. Press Ctrl+V to paste it."
                    color: "white"
                    font.weight: Font.DemiBold
                }
            }

            // empty / not running
            ColumnLayout {
                visible: win.shown.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                Item { Layout.fillHeight: true }
                Kirigami.Icon { source: "edit-paste"; color: Qt.rgba(1, 1, 1, 0.35); Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: u * 3; Layout.preferredHeight: u * 3 }
                QQC2.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: Qt.rgba(1, 1, 1, 0.7)
                    text: !win.backend.running ? "Clipboard history isn't running. Sign out and back in to turn it on."
                          : search.text ? "Nothing you copied matches \"" + search.text + "\"."
                          : "Nothing here yet. Copy some text and it shows up here."
                }
                Item { Layout.fillHeight: true }
            }

            ListView {
                id: list
                visible: win.shown.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: u * 0.4
                model: win.shown
                boundsBehavior: Flickable.StopAtBounds
                QQC2.ScrollBar.vertical: QQC2.ScrollBar {}
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool selected: index === win.current
                    width: list.width - u * 0.5
                    implicitHeight: row.implicitHeight + u
                    radius: 14
                    color: selected ? Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.28)
                         : hover.hovered ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0.055)
                    border.width: selected ? 1 : 0
                    border.color: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.8)

                    HoverHandler { id: hover; onHoveredChanged: if (hovered) win.current = card.index }
                    TapHandler { onTapped: win.use(card.modelData.text) }

                    RowLayout {
                        id: row
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: u * 0.7
                        anchors.rightMargin: u * 0.3
                        spacing: u * 0.6

                        Rectangle {
                            visible: card.modelData.kind === "colour"
                            implicitWidth: u * 1.4
                            implicitHeight: u * 1.4
                            radius: 6
                            color: card.modelData.kind === "colour" ? card.modelData.text.trim() : "transparent"
                            border.color: Qt.rgba(1, 1, 1, 0.3)
                        }
                        Kirigami.Icon {
                            visible: card.modelData.kind === "link" || card.modelData.kind === "code"
                            source: card.modelData.kind === "link" ? "link" : "code-context"
                            color: Qt.rgba(1, 1, 1, 0.65)
                            Layout.preferredWidth: u
                            Layout.preferredHeight: u
                        }
                        QQC2.Label {
                            Layout.fillWidth: true
                            text: card.modelData.text.trim()
                            textFormat: Text.PlainText
                            color: "white"
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            font.family: card.modelData.kind === "code" ? "monospace" : Kirigami.Theme.defaultFont.family
                        }
                        QQC2.ToolButton {
                            icon.name: card.modelData.pinned ? "window-unpin" : "window-pin"
                            icon.color: card.modelData.pinned ? win.accent : "white"
                            opacity: card.modelData.pinned || hover.hovered || card.selected ? 1 : 0
                            QQC2.ToolTip.text: card.modelData.pinned ? "Unpin (Ctrl+P)" : "Pin (Ctrl+P)"
                            QQC2.ToolTip.visible: hovered
                            onClicked: win.backend.pin(card.modelData.text, !card.modelData.pinned)
                        }
                    }
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: Qt.rgba(1, 1, 1, 0.5)
                font: Kirigami.Theme.smallFont
                text: "Enter or click copies  ·  Ctrl+V pastes  ·  Ctrl+P pins"
            }
        }
    }
}
