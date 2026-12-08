// One line of the connectivity block: round on/off button, name and state.
// Click the button to switch on or off; click the text for more settings.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

Item {
    id: row

    property alias checked: circle.checked
    property alias iconName: circle.iconName
    property alias fallbackIcon: circle.fallbackIcon
    property alias drawnSymbol: circle.drawnSymbol
    property string title
    property string subtitle
    property bool available: true
    signal toggled()
    signal details()

    Layout.fillWidth: true
    implicitHeight: Math.max(circle.height, texts.implicitHeight)
    implicitWidth: circle.width + Kirigami.Units.largeSpacing + texts.implicitWidth

    ToggleCircle {
        id: circle
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        enabled: row.available
        onClicked: row.toggled()
    }

    MouseArea {
        id: textArea
        anchors.left: circle.right
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.details()

        Rectangle {
            anchors.fill: parent
            radius: Kirigami.Units.smallSpacing * 2
            color: Kirigami.Theme.textColor
            opacity: textArea.containsMouse ? 0.06 : 0
        }

        ColumnLayout {
            id: texts
            anchors.left: parent.left
            anchors.leftMargin: Kirigami.Units.smallSpacing
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            PC3.Label {
                Layout.fillWidth: true
                text: row.title
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            PC3.Label {
                Layout.fillWidth: true
                text: row.subtitle
                font: Kirigami.Theme.smallFont
                opacity: 0.65
                elide: Text.ElideRight
                textFormat: Text.PlainText
                visible: text.length > 0
            }
        }
    }
}
