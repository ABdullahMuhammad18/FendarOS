// A small square tile: round button with a short name under it.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

Module {
    id: tile

    property alias checked: circle.checked
    property alias iconName: circle.iconName
    property alias fallbackIcon: circle.fallbackIcon
    property alias drawnSymbol: circle.drawnSymbol
    property string label
    signal clicked()

    padding: Kirigami.Units.smallSpacing * 2
    spacing: Kirigami.Units.smallSpacing

    ToggleCircle {
        id: circle
        Layout.alignment: Qt.AlignHCenter
        onClicked: tile.clicked()
    }
    PC3.Label {
        Layout.fillWidth: true
        text: tile.label
        font: Kirigami.Theme.smallFont
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
}
