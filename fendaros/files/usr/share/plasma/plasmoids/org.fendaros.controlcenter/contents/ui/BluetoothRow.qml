// Bluetooth, from BlueZ (the same switch as Plasma's Bluetooth applet).
import QtQuick
import org.kde.bluezqt as BluezQt
import org.kde.kcmutils as KCMUtils

ToggleRow {
    readonly property bool present: BluezQt.Manager.bluetoothBlocked || BluezQt.Manager.adapters.length > 0
    readonly property var connected: BluezQt.Manager.connectedDevices

    title: "Bluetooth"
    iconName: checked ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
    fallbackIcon: "preferences-system-bluetooth"
    available: present
    checked: BluezQt.Manager.bluetoothOperational
    subtitle: {
        if (!present) {
            return "Not available";
        }
        if (!checked) {
            return "Off";
        }
        if (connected.length === 1) {
            return connected[0].name;
        }
        if (connected.length > 1) {
            return connected.length + " devices";
        }
        return "On";
    }

    onToggled: {
        const on = !BluezQt.Manager.bluetoothOperational;
        BluezQt.Manager.bluetoothBlocked = !on;
        BluezQt.Manager.adapters.forEach(adapter => { adapter.powered = on; });
    }
    onDetails: {
        root.expanded = false;
        KCMUtils.KCMLauncher.openSystemSettings("kcm_bluetooth");
    }
}
