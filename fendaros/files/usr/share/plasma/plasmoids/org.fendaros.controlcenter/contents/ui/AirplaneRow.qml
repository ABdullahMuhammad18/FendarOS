// Airplane Mode: turns off Wi-Fi, Bluetooth and mobile data in one go.
import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM

ToggleRow {
    PlasmaNM.Handler { id: handler }
    PlasmaNM.AvailableDevices { id: devices }

    title: "Airplane Mode"
    iconName: "airplane-mode-symbolic"
    fallbackIcon: "network-flightmode-on"
    checked: PlasmaNM.Configuration.airplaneModeEnabled
    available: devices.wirelessDeviceAvailable || devices.modemDeviceAvailable || checked
    subtitle: !available ? "Not available" : (checked ? "On" : "Off")

    onToggled: {
        const on = !PlasmaNM.Configuration.airplaneModeEnabled;
        handler.enableAirplaneMode(on);
        PlasmaNM.Configuration.airplaneModeEnabled = on;
    }
    onDetails: toggled()
}
