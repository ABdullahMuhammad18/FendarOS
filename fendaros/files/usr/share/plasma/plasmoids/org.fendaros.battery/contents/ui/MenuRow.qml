// A menu line in the Mac style: highlighted in the accent colour under the
// mouse, with an optional check mark in front.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

MouseArea {
    id: row

    property string text
    property bool checkable: false
    property bool checked: false

    Layout.fillWidth: true
    implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.35)
    hoverEnabled: true

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.smallSpacing * 1.5
        color: Kirigami.Theme.highlightColor
        visible: row.containsMouse
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing

        Item {
            visible: row.checkable
            implicitWidth: Kirigami.Units.iconSizes.small
            implicitHeight: implicitWidth
            Kirigami.Icon {
                anchors.fill: parent
                visible: row.checked
                source: "object-select-symbolic"
                isMask: true
                color: row.containsMouse ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            }
        }
        PC3.Label {
            Layout.fillWidth: true
            text: row.text
            color: row.containsMouse ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }
}
