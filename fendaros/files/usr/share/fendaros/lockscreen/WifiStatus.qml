// FendarOS lock screen: the network icon of the top bar (Wi-Fi strength,
// cable, or offline), shown next to the battery. Loaded separately, so the
// lock screen still works where Plasma's network module is missing.
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.networkmanagement as PlasmaNM

Kirigami.Icon {
    id: icon

    PlasmaNM.NetworkStatus {
        id: networkStatus
    }
    PlasmaNM.ConnectionIcon {
        id: connectionIconProvider
        connectivity: networkStatus.connectivity
    }

    implicitWidth: Kirigami.Units.iconSizes.smallMedium
    implicitHeight: implicitWidth
    source: connectionIconProvider.connectionIcon
    // white, like the clock (the icon theme's network icons are grey)
    isMask: true
    color: "white"
    visible: source.toString().length > 0
    Accessible.name: networkStatus.activeConnections
}
