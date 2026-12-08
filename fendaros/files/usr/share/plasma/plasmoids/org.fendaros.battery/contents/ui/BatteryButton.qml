// The top bar part: "55%" and the battery symbol.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

MouseArea {
    id: button

    property bool wasExpanded: false
    readonly property real pad: Kirigami.Units.smallSpacing * 2

    Layout.minimumWidth: row.implicitWidth + pad * 2
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Layout.fillHeight: true

    hoverEnabled: true
    onPressed: wasExpanded = root.expanded
    onClicked: root.expanded = !wasExpanded

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: Math.min(parent.height - 4, Kirigami.Units.gridUnit * 1.25)
        radius: height / 2
        color: Kirigami.Theme.textColor
        opacity: root.expanded ? 0.2 : (button.containsMouse ? 0.1 : 0)
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        PC3.Label {
            visible: Plasmoid.configuration.showPercent
            text: root.percent + "%"
            font.pixelSize: Math.round(Kirigami.Units.gridUnit * 0.68)
            font.weight: Font.Medium
            textFormat: Text.PlainText
        }
        BatteryGlyph {
            size: Math.round(Kirigami.Units.gridUnit * 1.4)
            percent: root.percent
            charging: root.charging
            pluggedIn: root.pluggedIn
            lowPower: root.lowPower
            color: Kirigami.Theme.textColor
        }
    }
}
