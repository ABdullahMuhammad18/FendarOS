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
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    BatteryControlModel { id: battery }

    // Battery health: how much the built-in battery holds now, compared with new.
    Instantiator {
        id: healthOf
        property int value: 0
        model: battery
        delegate: QtObject {
            required property var model
            readonly property int capacity: model.Capacity ?? 0
            readonly property bool powerSupply: model.IsPowerSupply ?? false
            onCapacityChanged: healthOf.update()
            onPowerSupplyChanged: healthOf.update()
        }
        function update() {
            let v = 0;
            for (let i = 0; i < count; ++i) {
                const o = objectAt(i);
                if (o && o.powerSupply && o.capacity > 0) {
                    v = o.capacity;
                    break;
                }
            }
            value = v;
        }
        onObjectAdded: update()
        onObjectRemoved: update()
    }

    // Battery protection (stop at 80%): asked from FendarOS's helper when the menu opens.
    property string care: "unsupported"   // on, off or unsupported
    property string careHint: ""
    P5Support.DataSource {
        id: run
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            const out = String(data["stdout"] || "").trim();
            if (source.endsWith("fendaros-battery-care status")) {
                root.care = out || "unsupported";
            } else if (source.endsWith("fendaros-battery-care hint")) {
                root.careHint = out;
            }
            disconnectSource(source);
        }
    }
    function refreshCare() {
        run.connectSource("/usr/local/sbin/fendaros-battery-care status");
        run.connectSource("/usr/local/sbin/fendaros-battery-care hint");
    }
    function setCare(on) {
        root.care = on ? "on" : "off";
        run.connectSource("pkexec /usr/local/sbin/fendaros-battery-care " + (on ? "on" : "off"));
        careCheck.restart();
    }
    Timer {
        id: careCheck
        interval: 4000
        onTriggered: root.refreshCare()
    }
    onExpandedChanged: if (expanded) refreshCare()
    Component.onCompleted: refreshCare()
    readonly property int health: demo ? 92 : healthOf.value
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
