// A small square tile: round button with a short name under it, and
// optionally a little pill under the name (Dark Mode's "Auto").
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
    property string pill: ""
    property bool pillOn: false
    signal clicked()
    signal pillClicked()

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
    Rectangle {
        id: pillBox
        visible: tile.pill.length > 0
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: pillText.implicitWidth + Kirigami.Units.smallSpacing * 4
        implicitHeight: pillText.implicitHeight + Kirigami.Units.smallSpacing
        radius: height / 2
        color: tile.pillOn ? Kirigami.Theme.highlightColor : "transparent"
        border.width: tile.pillOn ? 0 : 1
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.35)
        Accessible.role: Accessible.CheckBox
        Accessible.name: tile.label + " " + tile.pill
        Accessible.checked: tile.pillOn

        PC3.Label {
            id: pillText
            anchors.centerIn: parent
            text: tile.pill
            font.pixelSize: Math.round(Kirigami.Theme.smallFont.pixelSize * 0.9) || 10
            font.weight: Font.DemiBold
            color: tile.pillOn ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            textFormat: Text.PlainText
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -Kirigami.Units.smallSpacing
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.pillClicked()
        }
    }
}
