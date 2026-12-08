/*
    Full-screen grid of every app over the blurred desktop (the dock's first
    button, Meta+A, or pinch in with four fingers). Type to search; Esc, or a
    click on empty space, closes it.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

Kicker.DashboardWindow {
    id: window

    readonly property real unit: Kirigami.Units.gridUnit
    readonly property bool searching: search.text.length > 0
    readonly property var searchResults: launcher.runner.count > 0 ? launcher.runner.modelForRow(0) : null

    backgroundColor: Qt.rgba(0.06, 0.03, 0.12, 0.5)
    keyEventProxy: search

    Component.onCompleted: launcher.launchpadWindow = window

    onKeyEscapePressed: {
        if (window.searching) {
            search.text = "";
        } else {
            window.toggle();
        }
    }

    onVisibleChanged: {
        if (visible) {
            search.text = "";
            grid.currentIndex = -1;
            grid.positionViewAtBeginning();
            intro.restart();
            search.forceActiveFocus();
        }
    }

    ContextMenu {
        id: contextMenu
        onCloseRequested: window.toggle()
    }

    mainItem: MouseArea {
        id: root
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: window.toggle()

        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
        Kirigami.Theme.inherit: false

        ParallelAnimation {
            id: intro
            NumberAnimation { target: body; property: "scale"; from: 1.07; to: 1; duration: 280; easing.type: Easing.OutCubic }
            NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutQuad }
        }

        Item {
            id: body
            anchors.fill: parent

            PlasmaExtras.SearchField {
                id: search
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.06)
                width: Math.round(window.unit * 16)
                focus: true
                placeholderText: "Search"
                onTextChanged: launcher.runner.query = text
                Keys.onDownPressed: {
                    grid.currentIndex = 0;
                    grid.forceActiveFocus();
                }
                Keys.onReturnPressed: {
                    if (grid.count > 0) {
                        grid.currentIndex = Math.max(0, grid.currentIndex);
                        grid.currentItem.trigger();
                    }
                }
            }

            GridView {
                id: grid
                readonly property int columns: Math.max(4, Math.min(8, Math.floor(body.width * 0.82 / cellWidth)))
                anchors.top: search.bottom
                anchors.topMargin: Math.round(window.unit * 2.5)
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Math.round(window.unit * 2)
                anchors.horizontalCenter: parent.horizontalCenter
                width: columns * cellWidth
                cellWidth: Math.round(window.unit * 8.4)
                cellHeight: Math.round(window.unit * 8)
                clip: true
                model: window.searching ? window.searchResults : launcher.apps
                keyNavigationEnabled: true
                keyNavigationWraps: true
                currentIndex: -1
                boundsBehavior: Flickable.DragAndOvershootBounds
                flickDeceleration: 2500
                maximumFlickVelocity: 6000
                QQC2.ScrollBar.vertical: PC3.ScrollBar {}
                delegate: AppTile {
                    width: grid.cellWidth
                    height: grid.cellHeight
                    iconSize: Kirigami.Units.iconSizes.huge
                    lightText: true
                    sourceModel: grid.model
                    contextMenu: contextMenu
                    onLaunched: window.toggle()
                }
                Keys.onUpPressed: event => {
                    if (currentIndex < columns) {
                        search.forceActiveFocus();
                    } else {
                        event.accepted = false;
                    }
                }

                PC3.Label {
                    anchors.centerIn: parent
                    visible: window.searching && grid.count === 0
                    text: "Nothing found for “" + search.text + "”"
                    color: "white"
                    opacity: 0.75
                }
            }
        }
    }
}
