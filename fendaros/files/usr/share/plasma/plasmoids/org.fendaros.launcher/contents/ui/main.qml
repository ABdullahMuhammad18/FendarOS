/*
    FendarOS Start: the start menu of the top bar, and (with "launchpad" on) the
    full-screen grid of all apps behind the dock's first button.

    Uses Plasma's launcher models (org.kde.plasma.private.kicker), like Plasma's
    own Kickoff and Application Dashboard.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: launcher

    readonly property bool launchpad: Plasmoid.configuration.launchpad
    property var launchpadWindow: null   // a window, not an Item

    Plasmoid.icon: Plasmoid.configuration.icon
    toolTipMainText: launchpad ? "All apps" : "Start"
    toolTipSubText: launchpad ? "Every app on this PC (Meta+A)" : "Pinned apps, recent files and search (Meta)"

    // In a panel this is always the button; the menu pops up from it. (The
    // full-screen grid shows its button as the "full" representation, so it
    // must never switch to the compact one.)
    switchWidth: launchpad ? 0 : Kirigami.Units.gridUnit * 30
    switchHeight: launchpad ? 0 : Kirigami.Units.gridUnit * 30
    preferredRepresentation: launchpad ? fullRepresentation : compactRepresentation
    compactRepresentation: launchpad ? null : buttonComponent
    fullRepresentation: launchpad ? buttonComponent : menuComponent

    function toggle() {
        if (launchpad) {
            if (launchpadWindow) {
                launchpadWindow.toggle();
            }
        } else {
            launcher.expanded = !launcher.expanded;
        }
    }

    function close() {
        if (launchpad) {
            if (launchpadWindow && launchpadWindow.visible) {
                launchpadWindow.toggle();
            }
        } else {
            launcher.expanded = false;
        }
    }

    // Plasma calls this for the global shortcut and the Meta key.
    activationTogglesExpanded: !launchpad
    Connections {
        target: Plasmoid
        enabled: launcher.launchpad
        function onActivated(): void {
            launcher.toggle();
        }
    }

    //BEGIN models
    // Every app, A to Z (the "All Applications" list of Plasma's launcher model).
    Kicker.RootModel {
        id: rootModel
        appletInterface: launcher
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: false
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        appNameFormat: 0
    }
    readonly property var allApps: rootModel.count > 0 ? rootModel.modelForRow(0) : null

    Kicker.KAStatsFavoritesModel {
        id: favoritesModel
        Component.onCompleted: {
            initForClient("org.fendaros.launcher.favorites.instance-" + Plasmoid.id);
            if (count < 1) {
                portOldFavorites(Plasmoid.configuration.favorites);
            }
        }
    }

    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: launcher
        favoritesModel: favoritesModel
        mergeResults: true
    }

    Kicker.RecentUsageModel {
        id: recentModel
        favoritesModel: favoritesModel
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
    }

    Kicker.ProcessRunner {
        id: processRunner
    }

    Kicker.DragHelper {
        id: dragHelper
        dragIconSize: Kirigami.Units.iconSizes.medium
    }
    //END

    readonly property var apps: allApps
    readonly property alias favorites: favoritesModel
    readonly property alias runner: runnerModel
    readonly property alias recent: recentModel

    Component {
        id: buttonComponent
        LauncherButton {}
    }

    Component {
        id: menuComponent
        StartMenu {}
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "Edit Applications…"
            icon.name: "kmenuedit"
            visible: Plasmoid.immutability !== PlasmaCore.Types.SystemImmutable
            onTriggered: processRunner.runMenuEditor()
        }
    ]
}
