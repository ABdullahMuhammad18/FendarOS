/*
    The FendarOS start menu: search on top, pinned apps and recent files, all
    apps from A to Z, and your picture with Settings, Lock and Power at the bottom.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components as KirigamiComponents
import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCM
import org.kde.plasma.private.sessions as Sessions

FocusScope {
    id: menu

    readonly property real unit: Kirigami.Units.gridUnit
    property bool showAll: false
    readonly property string page: search.text.length > 0 ? "search" : (showAll ? "all" : "home")
    readonly property var searchResults: launcher.runner.count > 0 ? launcher.runner.modelForRow(0) : null

    Layout.minimumWidth: unit * 34
    Layout.preferredWidth: unit * 34
    Layout.maximumWidth: unit * 34
    Layout.minimumHeight: unit * 35
    Layout.preferredHeight: unit * 35
    Layout.maximumHeight: unit * 35

    function close() {
        launcher.expanded = false;
    }

    function reset() {
        search.text = "";
        menu.showAll = false;
        pinned.currentIndex = -1;
        search.forceActiveFocus();
    }

    Connections {
        target: launcher
        function onExpandedChanged() {
            if (launcher.expanded) {
                menu.reset();
            }
        }
    }

    KCoreAddons.KUser {
        id: kuser
    }

    Sessions.SessionManagement {
        id: session
    }

    ContextMenu {
        id: contextMenu
        onCloseRequested: menu.close()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.largeSpacing

        PlasmaExtras.SearchField {
            id: search
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing
            focus: true
            placeholderText: "Search apps, files and settings"
            onTextChanged: launcher.runner.query = text
            Keys.onDownPressed: {
                const view = menu.page === "search" ? results : (menu.page === "all" ? allApps : pinned);
                view.currentIndex = 0;
                view.forceActiveFocus();
            }
            Keys.onReturnPressed: {
                if (menu.page === "search" && results.count > 0) {
                    results.currentIndex = 0;
                    results.currentItem.trigger();
                }
            }
            Keys.onEscapePressed: event => {
                if (search.text.length > 0) {
                    search.text = "";
                } else {
                    menu.close();
                }
                event.accepted = true;
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: menu.page === "home" ? 0 : (menu.page === "all" ? 1 : 2)

            //BEGIN home: pinned + recent files
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Kirigami.Units.largeSpacing
                    Kirigami.Heading {
                        level: 4
                        text: "Pinned"
                        font.weight: Font.DemiBold
                    }
                    Item { Layout.fillWidth: true }
                    PC3.ToolButton {
                        text: "All apps"
                        icon.name: Qt.application.layoutDirection === Qt.RightToLeft ? "go-previous" : "go-next"
                        LayoutMirroring.enabled: true
                        onClicked: {
                            menu.showAll = true;
                            allApps.positionViewAtBeginning();
                        }
                    }
                }

                GridView {
                    id: pinned
                    Layout.fillWidth: true
                    Layout.preferredHeight: cellHeight * 3
                    cellWidth: Math.floor(width / 6)
                    cellHeight: Math.round(menu.unit * 5.2)
                    model: launcher.favorites
                    clip: true
                    interactive: contentHeight > height
                    keyNavigationEnabled: true
                    keyNavigationWraps: true
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: AppTile {
                        width: pinned.cellWidth
                        height: pinned.cellHeight
                        iconSize: Kirigami.Units.iconSizes.large
                        sourceModel: launcher.favorites
                        contextMenu: contextMenu
                        onLaunched: menu.close()
                    }
                    Keys.onUpPressed: event => {
                        if (currentIndex < 6) {
                            search.forceActiveFocus();
                        } else {
                            event.accepted = false;
                        }
                    }
                    PC3.Label {
                        anchors.centerIn: parent
                        width: parent.width * 0.8
                        visible: pinned.count === 0
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        opacity: 0.7
                        text: "Right-click an app in “All apps” and choose “Pin to Start” to keep it here."
                    }
                }

                Kirigami.Heading {
                    Layout.leftMargin: Kirigami.Units.largeSpacing
                    Layout.topMargin: Kirigami.Units.largeSpacing
                    level: 4
                    text: "Recent files"
                    font.weight: Font.DemiBold
                }

                GridView {
                    id: recent
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cellWidth: Math.floor(width / 2)
                    cellHeight: Math.round(menu.unit * 2.8)
                    model: launcher.recent
                    clip: true
                    interactive: contentHeight > height
                    keyNavigationEnabled: true
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: AppRow {
                        width: recent.cellWidth
                        height: recent.cellHeight
                        iconSize: Kirigami.Units.iconSizes.medium
                        sourceModel: launcher.recent
                        contextMenu: contextMenu
                        onLaunched: menu.close()
                    }
                    PC3.Label {
                        anchors.centerIn: parent
                        visible: recent.count === 0
                        opacity: 0.6
                        text: "Files you open will show up here."
                    }
                }
            }
            //END

            //BEGIN all apps, A to Z
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    PC3.ToolButton {
                        text: "Back"
                        icon.name: Qt.application.layoutDirection === Qt.RightToLeft ? "go-next" : "go-previous"
                        onClicked: menu.showAll = false
                    }
                    Item { Layout.fillWidth: true }
                    Kirigami.Heading {
                        Layout.rightMargin: Kirigami.Units.largeSpacing
                        level: 4
                        text: "All apps"
                        font.weight: Font.DemiBold
                    }
                }

                PC3.ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ListView {
                        id: allApps
                        model: launcher.apps
                        clip: true
                        keyNavigationEnabled: true
                        boundsBehavior: Flickable.StopAtBounds
                        reuseItems: true
                        section.property: "display"
                        section.criteria: ViewSection.FirstCharacter
                        section.delegate: Item {
                            required property string section
                            width: ListView.view ? ListView.view.width : 0
                            height: Math.round(menu.unit * 1.8)
                            PC3.Label {
                                anchors.left: parent.left
                                anchors.leftMargin: Kirigami.Units.largeSpacing * 2
                                anchors.bottom: parent.bottom
                                text: parent.section.toUpperCase()
                                font.weight: Font.Bold
                                color: Kirigami.Theme.highlightColor
                            }
                        }
                        delegate: AppRow {
                            width: allApps.width
                            iconSize: Kirigami.Units.iconSizes.medium
                            showDescription: false
                            sourceModel: launcher.apps
                            contextMenu: contextMenu
                            onLaunched: menu.close()
                        }
                        Keys.onUpPressed: event => {
                            if (currentIndex <= 0) {
                                search.forceActiveFocus();
                            } else {
                                event.accepted = false;
                            }
                        }
                    }
                }
            }
            //END

            //BEGIN search results
            PC3.ScrollView {
                ListView {
                    id: results
                    model: menu.searchResults
                    clip: true
                    keyNavigationEnabled: true
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: AppRow {
                        width: results.width
                        iconSize: Kirigami.Units.iconSizes.medium
                        sourceModel: menu.searchResults
                        contextMenu: contextMenu
                        onLaunched: menu.close()
                    }
                    Keys.onUpPressed: event => {
                        if (currentIndex <= 0) {
                            search.forceActiveFocus();
                        } else {
                            event.accepted = false;
                        }
                    }
                    PC3.Label {
                        anchors.centerIn: parent
                        visible: results.count === 0 && search.text.length > 1
                        opacity: 0.6
                        text: "Nothing found for “" + search.text + "”"
                    }
                }
            }
            //END
        }

        // ---- your account, settings, lock and power
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Kirigami.Theme.textColor
            opacity: 0.12
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.largeSpacing

            KirigamiComponents.AvatarButton {
                id: avatar
                Layout.preferredWidth: Math.round(menu.unit * 2.2)
                Layout.preferredHeight: Layout.preferredWidth
                name: kuser.fullName
                source: kuser.faceIconUrl
                cache: false
                text: "Change your picture"
                onClicked: {
                    KCM.KCMLauncher.openSystemSettings("kcm_users");
                    menu.close();
                }
            }
            MouseArea {
                Layout.fillWidth: true
                Layout.fillHeight: true
                cursorShape: Qt.PointingHandCursor
                onClicked: avatar.clicked()
                ColumnLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 0
                    PC3.Label {
                        Layout.fillWidth: true
                        text: kuser.fullName || kuser.loginName
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        text: kuser.faceIconUrl.toString().length ? "Account settings" : "Add a profile picture"
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                        elide: Text.ElideRight
                    }
                }
            }

            PC3.ToolButton {
                icon.name: "configure"
                display: PC3.AbstractButton.IconOnly
                text: "Settings"
                PC3.ToolTip.text: text
                PC3.ToolTip.visible: hovered
                PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                onClicked: {
                    KCM.KCMLauncher.openSystemSettings("");
                    menu.close();
                }
            }
            PC3.ToolButton {
                icon.name: "system-lock-screen"
                display: PC3.AbstractButton.IconOnly
                text: "Lock (Meta+L)"
                visible: session.canLock
                PC3.ToolTip.text: text
                PC3.ToolTip.visible: hovered
                PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                onClicked: {
                    menu.close();
                    session.lock();
                }
            }
            PC3.ToolButton {
                id: powerButton
                icon.name: "system-shutdown"
                display: PC3.AbstractButton.IconOnly
                text: "Power"
                PC3.ToolTip.text: text
                PC3.ToolTip.visible: hovered && !powerMenu.visible
                PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                onClicked: powerMenu.popup(powerButton, 0, -powerMenu.height)
            }
        }
    }

    PC3.Menu {
        id: powerMenu
        PC3.MenuItem {
            text: "Sleep"
            icon.name: "system-suspend"
            visible: session.canSuspend
            height: visible ? implicitHeight : 0
            onClicked: { menu.close(); session.suspend(); }
        }
        PC3.MenuItem {
            text: "Restart"
            icon.name: "system-reboot"
            visible: session.canReboot
            height: visible ? implicitHeight : 0
            onClicked: { menu.close(); session.requestReboot(); }
        }
        PC3.MenuItem {
            text: "Shut Down"
            icon.name: "system-shutdown"
            visible: session.canShutdown
            height: visible ? implicitHeight : 0
            onClicked: { menu.close(); session.requestShutdown(); }
        }
        PC3.MenuSeparator {}
        PC3.MenuItem {
            text: "Switch User"
            icon.name: "system-switch-user"
            visible: session.canSwitchUser
            height: visible ? implicitHeight : 0
            onClicked: { menu.close(); session.switchUser(); }
        }
        PC3.MenuItem {
            text: "Log Out"
            icon.name: "system-log-out"
            visible: session.canLogout
            height: visible ? implicitHeight : 0
            onClicked: { menu.close(); session.requestLogout(); }
        }
    }
}
