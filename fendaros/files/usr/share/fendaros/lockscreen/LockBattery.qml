// FendarOS lock screen: the battery as in the top bar — the percentage, then
// the white battery symbol (red when low, a bolt while charging). Hidden on PCs
// without a battery.
import QtQuick
import org.kde.plasma.private.battery

Row {
    id: root

    BatteryControlModel {
        id: battery
    }

    readonly property int percent: battery.percent
    readonly property bool charging: battery.state === BatteryControlModel.Charging
    readonly property bool full: battery.pluggedIn && battery.state === BatteryControlModel.FullyCharged

    visible: battery.hasInternalBatteries
    spacing: 7

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.percent + "%"
        color: "white"
        font.family: "Inter"
        font.weight: Font.DemiBold
        font.pixelSize: 14
        textFormat: Text.PlainText
    }

    BatteryGlyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 28
        percent: root.percent
        charging: root.charging || root.full
        pluggedIn: battery.pluggedIn
    }

    Accessible.role: Accessible.StaticText
    Accessible.name: root.charging ? "Battery " + root.percent + "%, charging" : "Battery " + root.percent + "%"
}
