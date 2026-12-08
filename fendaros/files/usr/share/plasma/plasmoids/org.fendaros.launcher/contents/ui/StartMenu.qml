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
    readonly property color ink: Kirigami.Theme.textColor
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

        // Search: a rounded pill, like Spotlight and the Windows 11 Start menu.
        Rectangle {
            id: searchPill
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing
            implicitHeight: Math.round(menu.unit * 2.2)
            radius: height / 2
            color: Qt.rgba(menu.ink.r, menu.ink.g, menu.ink.b, search.activeFocus ? 0.1 : 0.07)
            border.width: 1
            border.color: search.activeFocus ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.7)
                                             : Qt.rgba(menu.ink.r, menu.ink.g, menu.ink.b, 0.1)

            Kirigami.Icon {
                id: searchIcon
                anchors.left: parent.left
                anchors.leftMargin: Math.round(menu.unit * 0.75)
                anchors.verticalCenter: parent.verticalCenter
                width: Kirigami.Units.iconSizes.small
                height: width
                source: "search"
                isMask: true
                color: menu.ink
                opacity: 0.6
            }

            PC3.TextField {
                id: search
                anchors.left: searchIcon.right
                anchors.leftMargin: Kirigami.Units.smallSpacing
                anchors.right: parent.right
                anchors.rightMargin: Math.round(menu.unit * 0.75)
                anchors.verticalCenter: parent.verticalCenter
                background: Item {}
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
                    PillButton {
                        text: "All apps"
                        iconName: Qt.application.layoutDirection === Qt.RightToLeft ? "go-previous-symbolic" : "go-next-symbolic"
                        onClicked: {
                            menu.showAll = true;
                            allApps.positionViewAtBeginning();
                        }
                    }
                }

                GridView {
                    id: pinned
                    Layout.fillWidth: true
                    // As many rows as there are pinned apps (up to three); the rest scrolls.
                    Layout.preferredHeight: cellHeight * Math.max(1, Math.min(3, Math.ceil(count / 6)))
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
                    text: recent.count > 0 ? "Recent" : "Get started"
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
                    // Until there are recent files: the handiest shortcuts.
                    GridLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Kirigami.Units.smallSpacing
                        visible: recent.count === 0
                        columns: 2
                        rowSpacing: Kirigami.Units.largeSpacing
                        columnSpacing: Kirigami.Units.largeSpacing
                        Repeater {
                            model: [
                                { keys: "Win+S", text: "Search apps, files and settings", icon: "search" },
                                { keys: "Win+E", text: "Open your files", icon: "system-file-manager" },
                                { keys: "Win+A", text: "See every app", icon: "fendaros-apps" },
                                { keys: "Win+L", text: "Lock the screen", icon: "system-lock-screen" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: Math.round(menu.unit * 3)
                                radius: Math.round(menu.unit * 0.7)
                                color: Qt.rgba(menu.ink.r, menu.ink.g, menu.ink.b, 0.06)
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Kirigami.Units.largeSpacing
                                    anchors.rightMargin: Kirigami.Units.largeSpacing
                                    spacing: Kirigami.Units.largeSpacing
                                    Kirigami.Icon {
                                        implicitWidth: Kirigami.Units.iconSizes.smallMedium
                                        implicitHeight: implicitWidth
                                        source: modelData.icon
                                        fallback: "help-hint"
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        PC3.Label {
                                            text: modelData.keys
                                            font.weight: Font.DemiBold
                                        }
                                        PC3.Label {
                                            Layout.fillWidth: true
                                            text: modelData.text
                                            font: Kirigami.Theme.smallFont
                                            opacity: 0.7
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            //END

            //BEGIN all apps, A to Z
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    PillButton {
                        text: "Back"
                        iconName: Qt.application.layoutDirection === Qt.RightToLeft ? "go-next-symbolic" : "go-previous-symbolic"
                        iconFirst: true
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

        // ---- your account, settings, lock and power, on a soft band
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: footer.implicitHeight + Kirigami.Units.largeSpacing * 2
            radius: Math.round(menu.unit * 0.8)
            color: Qt.rgba(menu.ink.r, menu.ink.g, menu.ink.b, 0.06)

            RowLayout {
                id: footer
                anchors.fill: parent
                anchors.leftMargin: Kirigami.Units.largeSpacing
                anchors.rightMargin: Kirigami.Units.largeSpacing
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
