/*
    An app, file or search result as a row: icon, name, and a short description.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

Item {
    id: row

    required property int index
    required property var model
    property var sourceModel: null
    property ContextMenu contextMenu: null
    property bool showDescription: true
    property int iconSize: Kirigami.Units.iconSizes.medium
    readonly property bool isCurrent: (ListView.isCurrentItem && ListView.view && ListView.view.activeFocus)
                                      || (GridView.isCurrentItem && GridView.view && GridView.view.activeFocus)
    signal launched()

    implicitHeight: Math.max(iconSize, column.implicitHeight) + Kirigami.Units.smallSpacing * 3

    function trigger() {
        if (row.sourceModel) {
            row.sourceModel.trigger(row.index, "", null);
        }
        row.launched();
    }

    Keys.onReturnPressed: trigger()
    Keys.onEnterPressed: trigger()
    Keys.onMenuPressed: contextMenu && contextMenu.open(row, sourceModel, index, model.favoriteId, model.actionList, width / 2, height / 2)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: 9
        color: Kirigami.Theme.highlightColor
        opacity: area.pressed ? 0.3 : ((area.containsMouse || row.isCurrent) ? 0.2 : 0)
        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.largeSpacing
        anchors.rightMargin: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Icon {
            Layout.preferredWidth: row.iconSize
            Layout.preferredHeight: row.iconSize
            source: row.model.decoration
            animated: false
        }
        ColumnLayout {
            id: column
            Layout.fillWidth: true
            spacing: 0
            PC3.Label {
                Layout.fillWidth: true
                text: row.model.display ?? ""
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            PC3.Label {
                Layout.fillWidth: true
                visible: row.showDescription && text.length > 0 && text !== row.model.display
                text: row.model.description ?? ""
                elide: Text.ElideRight
                textFormat: Text.PlainText
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property point pressPos
        onPressed: mouse => pressPos = Qt.point(mouse.x, mouse.y)
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (row.contextMenu) {
                    row.contextMenu.open(row, row.sourceModel, row.index, row.model.favoriteId, row.model.actionList, mouse.x, mouse.y);
                }
            } else {
                row.trigger();
            }
        }
        onPositionChanged: mouse => {
            if (pressed && row.model.url && !dragHelper.dragging
                    && dragHelper.isDrag(pressPos.x, pressPos.y, mouse.x, mouse.y)) {
                dragHelper.startDrag(launcher, row.model.url, row.model.decoration);
            }
        }
    }
}
