/*
    One card on the widgets panel: a small title with an icon, then the
    widget's content. While choosing widgets it has a hide button.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Rectangle {
    id: card
    required property string key
    required property var panel
    property string icon: ""
    property bool clickable: true
    default property alias content: body.data
    visible: card.panel.shows(key)
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + card.panel.u * 1.6
    radius: 20
    color: hover.hovered && clickable && !card.panel.editing ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0.065)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)
    Behavior on color { ColorAnimation { duration: 120 } }
    HoverHandler { id: hover }
    TapHandler { enabled: card.clickable && !card.panel.editing; onTapped: card.panel.backend.openApp(card.key) }
    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: card.panel.u * 0.8
        spacing: card.panel.u * 0.5
        RowLayout {
            Layout.fillWidth: true
            Kirigami.Icon { source: card.icon; color: Qt.rgba(1, 1, 1, 0.7); Layout.preferredWidth: card.panel.u * 0.95; Layout.preferredHeight: card.panel.u * 0.95 }
            QQC2.Label { text: card.panel.names[card.key]; color: Qt.rgba(1, 1, 1, 0.7); font: Kirigami.Theme.smallFont; Layout.fillWidth: true }
            QQC2.ToolButton {
                visible: card.panel.editing
                icon.name: "view-hidden"
                icon.color: "white"
                QQC2.ToolTip.text: "Hide this widget"
                QQC2.ToolTip.visible: hovered
                onClicked: card.panel.backend.showWidget(card.key, false)
                implicitHeight: card.panel.u * 1.6
            }
        }
        ColumnLayout { id: body; Layout.fillWidth: true; spacing: card.panel.u * 0.4 }
    }
}
