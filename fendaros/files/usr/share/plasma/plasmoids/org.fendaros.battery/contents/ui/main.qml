/*
    FendarOS battery: the battery symbol of the top bar and its menu (power
    source, time left, Energy Mode), like the battery menu in macOS Tahoe.
    Hidden on PCs without a battery.

    Uses the same building blocks as Plasma's Power and Battery applet.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.battery
import org.kde.plasma.private.batterymonitor

PlasmoidItem {
    id: root

    BatteryControlModel { id: battery }
    PowerProfilesControl {
        id: profiles
        isSilent: root.expanded
    }

    // "demo" shows a made-up battery, for screenshots on PCs without one.
    readonly property bool demo: Plasmoid.configuration.demo
    readonly property bool present: demo || battery.hasInternalBatteries
    readonly property int percent: demo ? 55 : battery.percent
    readonly property bool pluggedIn: demo ? false : battery.pluggedIn
    readonly property bool charging: !demo && battery.state === BatteryControlModel.Charging
    readonly property bool full: !demo && pluggedIn && battery.state === BatteryControlModel.FullyCharged
    readonly property real remainingMsec: demo ? (3 * 60 + 12) * 60000 : battery.smoothedRemainingMsec
    readonly property var profileList: demo ? ["power-saver", "balanced", "performance"]
                                            : (profiles.isPowerProfileDaemonInstalled ? profiles.profiles : [])
    readonly property string activeProfile: demo ? "balanced" : profiles.activeProfile
    readonly property bool lowPower: activeProfile === "power-saver"

    readonly property string timeText: {
        const t = remainingMsec > 0 ? KCoreAddons.Format.formatDuration(remainingMsec, KCoreAddons.FormatTypes.HideSeconds) : "";
        if (full) {
            return "Fully charged";
        }
        if (charging) {
            return t ? t + " until full" : "Charging";
        }
        if (pluggedIn) {
            return "Not charging";
        }
        return t ? t + " remaining" : "Working out the time left…";
    }

    function setProfile(name) {
        if (!demo) {
            profiles.setProfile(name);
        }
    }

    Plasmoid.icon: "battery-good"
    Plasmoid.title: "Battery"
    Plasmoid.status: present ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    toolTipMainText: "Battery " + percent + "%"
    toolTipSubText: timeText

    preferredRepresentation: compactRepresentation
    compactRepresentation: BatteryButton {}
    fullRepresentation: BatteryMenu {}
    switchWidth: 0
    switchHeight: 0
}
