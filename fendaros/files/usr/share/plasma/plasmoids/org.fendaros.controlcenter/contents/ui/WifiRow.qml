// Wi-Fi (or Ethernet on PCs without Wi-Fi), from Plasma's network management.
import QtQuick
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.networkmanagement as PlasmaNM

ToggleRow {
    id: wifi

    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.AvailableDevices { id: devices }
    PlasmaNM.NetworkStatus { id: networkStatus }
    PlasmaNM.Handler { id: handler }

    readonly property bool hasWifi: devices.wirelessDeviceAvailable
    readonly property bool wiredOnly: !hasWifi && devices.wiredDeviceAvailable
    readonly property var wifiState: active(["Wi-Fi"])
    readonly property var wiredState: active(["Wired", "Ethernet"])

    // Plasma describes connections as "Wi-Fi: Connected to Home (limited connectivity)".
    function active(types) {
        const lines = (networkStatus.activeConnections || "").split("\n");
        for (const line of lines) {
            const i = line.indexOf(": ");
            if (i < 0 || !types.some(t => line.startsWith(t))) {
                continue;
            }
            const rest = line.slice(i + 2);
            let m = rest.match(/^Connected to (.+?)(?: \((.*)\))?$/);
            if (m) {
                return { state: "connected", name: m[1], note: m[2] || "" };
            }
            m = rest.match(/^Connecting to (.+)$/);
            if (m) {
                return { state: "connecting", name: m[1], note: "" };
            }
        }
        return null;
    }

    title: wiredOnly ? "Ethernet" : "Wi-Fi"
    iconName: wiredOnly ? "network-wired-symbolic"
                        : (checked ? "network-wireless-symbolic" : "network-wireless-disabled-symbolic")
    fallbackIcon: wiredOnly ? "network-wired" : "network-wireless"
    available: hasWifi ? enabledConnections.wirelessHwEnabled && !PlasmaNM.Configuration.airplaneModeEnabled
                       : wiredOnly
    checked: hasWifi ? enabledConnections.wirelessEnabled : (wiredState !== null && wiredState.state === "connected")
    subtitle: {
        if (!hasWifi && !wiredOnly) {
            return "Not available";
        }
        const s = hasWifi ? wifiState : wiredState;
        if (hasWifi && !enabledConnections.wirelessEnabled) {
            return "Off";
        }
        if (s === null) {
            return "Not connected";
        }
        if (s.state === "connecting") {
            return "Connecting to " + s.name + "…";
        }
        return wiredOnly ? "Connected" : s.name;
    }

    onToggled: {
        if (hasWifi) {
            handler.enableWireless(!enabledConnections.wirelessEnabled);
        } else {
            details();
        }
    }
    onDetails: {
        root.expanded = false;
        KCMUtils.KCMLauncher.openSystemSettings("kcm_networkmanagement");
    }
}
