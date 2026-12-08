/*
    Right-click menu of an app: Pin to Start / Unpin, then the app's own actions
    (new window, uninstall, edit, ...), which come from Plasma's launcher model.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.extras as PlasmaExtras

Item {
    id: root

    property var sourceModel: null
    property int index: -1
    property var actions: []
    signal closeRequested()

    visible: false

    function open(item, sourceModel, index, favoriteId, actionList, x, y) {
        root.sourceModel = sourceModel;
        root.index = index;
        const list = [];
        if (favoriteId && launcher.favorites.enabled) {
            if (launcher.favorites.isFavorite(favoriteId)) {
                list.push({ text: "Unpin from Start", icon: "window-unpin", actionId: "_fendaros_unpin", actionArgument: favoriteId });
            } else {
                list.push({ text: "Pin to Start", icon: "window-pin", actionId: "_fendaros_pin", actionArgument: favoriteId });
            }
        }
        if (actionList && actionList.length) {
            if (list.length) {
                list.push({ type: "separator" });
            }
            for (let i = 0; i < actionList.length; ++i) {
                list.push(actionList[i]);
            }
        }
        if (!list.length) {
            return;
        }
        root.actions = list;
        menu.visualParent = item;
        menu.open(x, y);
    }

    function run(action) {
        if (action.actionId === "_fendaros_pin") {
            launcher.favorites.addFavorite(action.actionArgument);
        } else if (action.actionId === "_fendaros_unpin") {
            launcher.favorites.removeFavorite(action.actionArgument);
        } else if (root.sourceModel && root.sourceModel.trigger(root.index, action.actionId, action.actionArgument)) {
            root.closeRequested();
        }
    }

    PlasmaExtras.Menu {
        id: menu
        visualParent: null
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    }

    Instantiator {
        model: root.actions
        delegate: PlasmaExtras.MenuItem {
            required property var modelData
            text: modelData.text ?? ""
            icon: modelData.icon ?? null
            separator: modelData.type === "separator"
            section: modelData.type === "title"
            enabled: modelData.type !== "title" && (modelData.enabled ?? true)
            checkable: modelData.checkable ?? false
            checked: modelData.checked ?? false
            onClicked: root.run(modelData)
        }
        onObjectAdded: (index, object) => menu.addMenuItem(object)
        onObjectRemoved: (index, object) => menu.removeMenuItem(object)
    }
}
