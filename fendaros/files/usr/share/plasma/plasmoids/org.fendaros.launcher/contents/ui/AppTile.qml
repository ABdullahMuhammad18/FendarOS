/*
    An app (or file) as a tile: big icon, name underneath. Used for pinned apps
    and in the full-screen grid.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami

Item {
    id: tile

    required property int index
    required property var model
    property var sourceModel: null
    property ContextMenu contextMenu: null
    property int iconSize: Kirigami.Units.iconSizes.large
    property bool lightText: false
    readonly property bool isCurrent: GridView.isCurrentItem && GridView.view && GridView.view.activeFocus
    signal launched()

    function trigger() {
        if (tile.sourceModel) {
            tile.sourceModel.trigger(tile.index, "", null);
        }
        tile.launched();
    }

    Keys.onReturnPressed: trigger()
    Keys.onEnterPressed: trigger()
    Keys.onMenuPressed: contextMenu && contextMenu.open(tile, sourceModel, index, model.favoriteId, model.actionList, width / 2, height / 2)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        radius: 14
        color: tile.lightText ? "white" : (tile.isCurrent ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor)
        opacity: area.pressed ? 0.22 : (tile.isCurrent ? 0.3 : (area.containsMouse ? (tile.lightText ? 0.14 : 0.08) : 0))
        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 12
        spacing: Math.round(tile.iconSize * 0.14)
        scale: area.pressed ? 0.94 : 1
        Behavior on scale {
            NumberAnimation { duration: 110 }
        }

        Kirigami.Icon {
            id: icon
            anchors.horizontalCenter: parent.horizontalCenter
            width: tile.iconSize
            height: width
            source: tile.model.decoration
            animated: false
        }

        Text {
            id: label
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: tile.model.display ?? ""
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            maximumLineCount: 2
            color: tile.lightText ? "white" : Kirigami.Theme.textColor
            font.family: Kirigami.Theme.defaultFont.family
            font.pointSize: tile.lightText ? Kirigami.Theme.defaultFont.pointSize : Kirigami.Theme.smallFont.pointSize
            layer.enabled: tile.lightText
            layer.effect: DropShadow {
                verticalOffset: 1
                radius: 6
                samples: 13
                color: Qt.rgba(0, 0, 0, 0.55)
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
                if (tile.contextMenu) {
                    tile.contextMenu.open(tile, tile.sourceModel, tile.index, tile.model.favoriteId, tile.model.actionList, mouse.x, mouse.y);
                }
            } else {
                tile.trigger();
            }
        }
        // drag an app onto the dock or the desktop
        onPositionChanged: mouse => {
            if (pressed && tile.model.url && !dragHelper.dragging
                    && dragHelper.isDrag(pressPos.x, pressPos.y, mouse.x, mouse.y)) {
                dragHelper.startDrag(launcher, tile.model.url, tile.model.decoration);
            }
        }
    }
}
