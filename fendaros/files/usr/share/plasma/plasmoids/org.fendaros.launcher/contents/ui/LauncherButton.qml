/*
    The FendarOS logo button in the top bar or the dock.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

MouseArea {
    id: button

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool open: launcher.launchpad ? (launcher.launchpadWindow && launcher.launchpadWindow.visible) : launcher.expanded
    property bool wasExpanded: false

    Layout.minimumWidth: vertical ? -1 : height
    Layout.maximumWidth: vertical ? -1 : Kirigami.Units.iconSizes.huge
    Layout.minimumHeight: vertical ? width : -1
    Layout.maximumHeight: vertical ? Kirigami.Units.iconSizes.huge : -1

    hoverEnabled: true
    activeFocusOnTab: true
    Accessible.name: launcher.toolTipMainText
    Accessible.description: launcher.toolTipSubText
    Accessible.role: Accessible.Button

    onPressed: wasExpanded = launcher.expanded
    onClicked: {
        if (launcher.launchpad) {
            launcher.toggle();
        } else {
            launcher.expanded = !wasExpanded;
        }
    }
    Keys.onPressed: event => {
        if ([Qt.Key_Space, Qt.Key_Enter, Qt.Key_Return, Qt.Key_Select].includes(event.key)) {
            launcher.toggle();
            event.accepted = true;
        }
    }

    // A one-colour symbol (the FendarOS mark in the top bar) takes the text
    // colour, like the Apple menu; full-colour icons (the dock's) stay as they are.
    readonly property bool symbolic: String(Plasmoid.icon).indexOf("-symbolic") >= 0

    Kirigami.Icon {
        id: icon
        anchors.centerIn: parent
        width: Math.round(Math.min(parent.width, parent.height) * (launcher.launchpad ? 0.92 : (button.symbolic ? 0.62 : 0.82)))
        height: width
        source: Plasmoid.icon
        isMask: button.symbolic
        color: Kirigami.Theme.textColor
        active: button.containsMouse
        scale: button.pressed ? 0.9 : (button.containsMouse ? 1.06 : 1)
        Behavior on scale {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
    }

    // small dot under the dock button while the app grid is open
    Rectangle {
        visible: launcher.launchpad && button.open
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 4
        height: 4
        radius: 2
        color: Kirigami.Theme.textColor
        opacity: 0.8
    }

    Loader {
        active: launcher.launchpad
        sourceComponent: Launchpad {
            visualParent: button
        }
    }
}
