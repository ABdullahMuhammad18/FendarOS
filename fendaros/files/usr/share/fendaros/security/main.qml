/*
    FendarOS Security Center: one place to see whether this PC is protected,
    with a one-click fix where FendarOS can fix it. Backend: fendaros-security.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: win

    required property var backend
    readonly property color good: "#22c55e"
    readonly property color warn: "#f59e0b"
    readonly property var groups: ["Protection", "Updates", "Privacy", "Your data", "Device"]
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    title: "Security Center"
    width: Kirigami.Units.gridUnit * 34
    height: Kirigami.Units.gridUnit * 44
    minimumWidth: Kirigami.Units.gridUnit * 26
    minimumHeight: Kirigami.Units.gridUnit * 30
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.None
    pageStack.initialPage: page

    Connections {
        target: win.backend
        function onMessage(text) { win.showPassiveNotification(text) }
    }

    Kirigami.PromptDialog {
        id: undoDialog
        title: "Undo the last update?"
        subtitle: "FendarOS restarts and puts the system (apps, drivers and settings outside your home folder) back to the newest restore point. Your own files are not touched. You will be asked once more before anything changes."
        standardButtons: Kirigami.Dialog.NoButton
        customFooterActions: [
            Kirigami.Action { text: "Restart and undo"; icon.name: "document-revert"; onTriggered: { undoDialog.close(); win.backend.fix("undo-update") } },
            Kirigami.Action { text: "Cancel"; onTriggered: undoDialog.close() }
        ]
    }

    Kirigami.ScrollablePage {
        id: page
        title: "Security Center"

        ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            // ---- the answer first: is this PC protected?
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: head.implicitHeight + Kirigami.Units.gridUnit * 2
                radius: Kirigami.Units.gridUnit
                color: win.tint(win.backend.problems === 0 ? win.good : win.warn, 0.14)
                border.color: win.tint(win.backend.problems === 0 ? win.good : win.warn, 0.45)
                RowLayout {
                    id: head
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.gridUnit
                    spacing: Kirigami.Units.gridUnit
                    Kirigami.Icon {
                        source: win.backend.problems === 0 ? "security-high" : "security-medium"
                        Layout.preferredWidth: Kirigami.Units.iconSizes.huge
                        Layout.preferredHeight: Kirigami.Units.iconSizes.huge
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Kirigami.Heading {
                            level: 1
                            text: win.backend.busy && win.backend.checks.length === 0 ? "Checking…"
                                  : win.backend.problems === 0 ? "This PC is protected"
                                  : win.backend.problems + (win.backend.problems === 1 ? " thing needs" : " things need") + " your attention"
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                        QQC2.Label {
                            text: "Firewall, updates, encryption, backups and restore points in one place. Checked on this PC; nothing is sent anywhere."
                            wrapMode: Text.Wrap
                            opacity: 0.75
                            Layout.fillWidth: true
                        }
                    }
                    QQC2.BusyIndicator { running: win.backend.busy; visible: running }
                    QQC2.ToolButton {
                        icon.name: "view-refresh"
                        enabled: !win.backend.busy
                        onClicked: win.backend.refresh()
                        QQC2.ToolTip.text: "Check again"
                        QQC2.ToolTip.visible: hovered
                    }
                }
            }

            // ---- the checks, by group
            Repeater {
                model: win.groups
                ColumnLayout {
                    required property string modelData
                    readonly property string group: modelData
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing
                    visible: win.backend.checks.some(c => c.group === group)

                    Kirigami.Heading { level: 3; text: group; Layout.topMargin: Kirigami.Units.largeSpacing }
                    Repeater {
                        model: win.backend.checks.filter(c => c.group === group)
                        Rectangle {
                            required property var modelData
                            readonly property var c: modelData
                            Layout.fillWidth: true
                            implicitHeight: row.implicitHeight + Kirigami.Units.largeSpacing * 2
                            radius: Kirigami.Units.largeSpacing
                            color: Kirigami.Theme.alternateBackgroundColor
                            RowLayout {
                                id: row
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.largeSpacing
                                spacing: Kirigami.Units.largeSpacing
                                Kirigami.Icon {
                                    source: c.icon
                                    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    RowLayout {
                                        spacing: Kirigami.Units.smallSpacing
                                        Rectangle {
                                            width: Kirigami.Units.smallSpacing * 2
                                            height: width
                                            radius: width / 2
                                            color: c.ok === true ? win.good : c.ok === false ? win.warn : Kirigami.Theme.disabledTextColor
                                        }
                                        QQC2.Label { text: c.title; font.weight: Font.DemiBold }
                                    }
                                    QQC2.Label { text: c.detail; wrapMode: Text.Wrap; opacity: 0.75; Layout.fillWidth: true }
                                }
                                QQC2.Button {
                                    visible: c.fix !== "" && (c.ok !== true || c.id === "restore" || c.id === "backups" || c.id === "timezone")
                                    text: c.fixLabel
                                    enabled: !win.backend.busy
                                    onClicked: win.backend.fix(c.fix)
                                }
                            }
                        }
                    }
                }
            }

            // ---- restore points: undo a bad update
            Kirigami.Heading { level: 3; text: "Undo an update"; Layout.topMargin: Kirigami.Units.largeSpacing }
            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                opacity: 0.75
                text: win.backend.restorePoints.length
                      ? "If something stopped working after an update, put the system back to before it. You can also choose \"Undo the last update\" in the boot menu (hold Esc while the PC starts)."
                      : "FendarOS makes a restore point before updates and keeps the 3 newest."
            }
            Repeater {
                model: win.backend.restorePoints.slice().reverse()
                QQC2.Label {
                    required property var modelData
                    text: "•  " + new Date(modelData.date).toLocaleString(Qt.locale(), Locale.ShortFormat) + ": " + modelData.comment
                }
            }
            RowLayout {
                QQC2.Button {
                    text: "Undo the last update…"
                    icon.name: "document-revert"
                    enabled: win.backend.restorePoints.length > 0 && !win.backend.busy
                    onClicked: undoDialog.open()
                }
                QQC2.Button {
                    text: "All restore points (Timeshift)"
                    icon.name: "timeshift"
                    onClicked: win.backend.openTimeshift()
                }
            }
            Item { implicitHeight: Kirigami.Units.gridUnit }
        }
    }
}
