/*
    FendarOS Control Center: one button in the top bar that opens Wi-Fi,
    Bluetooth, Airplane Mode, Focus (do not disturb), Dark Mode, a screenshot
    button, screen brightness, sound and what's playing, laid out like Control
    Center in macOS Tahoe.

    Uses the same building blocks as Plasma's own Networks, Bluetooth,
    Brightness, Audio, Notifications and Media applets.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.icon: "preferences-system"
    Plasmoid.title: "Control Center"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipMainText: "Control Center"
    toolTipSubText: "Wi-Fi, Bluetooth, Focus, brightness and sound"

    preferredRepresentation: compactRepresentation
    compactRepresentation: CompactButton {}
    fullRepresentation: ControlCenter {}

    // The popup always shows the full Control Center (never a squeezed version).
    switchWidth: 0
    switchHeight: 0
}
