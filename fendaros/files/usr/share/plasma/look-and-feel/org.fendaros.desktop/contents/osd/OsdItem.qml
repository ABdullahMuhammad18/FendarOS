/*
    FendarOS volume / brightness pop-up: the symbol, a thick rounded level bar
    (white on glass, as on a Mac) and the percentage. Text-only messages (for
    example "Wi-Fi on") show as a single line. KWin's FendarOS script places it
    just above the dock.

    Same properties as Plasma's own OsdItem.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

RowLayout {
    id: root

    property int timeout: 1800
    property var osdValue
    property int osdMaxValue: 100
    property string osdAdditionalText: ""
    property string icon
    property bool showingProgress: false

    readonly property real fraction: showingProgress && osdMaxValue > 0 ? Math.max(0, Math.min(1, Number(osdValue) / osdMaxValue)) : 0
    readonly property color ink: Kirigami.Theme.textColor

    spacing: Kirigami.Units.largeSpacing

    Layout.preferredWidth: Math.max(Kirigami.Units.gridUnit * 15, Math.min(implicitWidth, Kirigami.Units.gridUnit * 24))
    Layout.preferredHeight: Math.max(Kirigami.Units.iconSizes.medium, implicitHeight)
    Layout.minimumWidth: Layout.preferredWidth
    Layout.maximumWidth: Layout.preferredWidth
    Layout.minimumHeight: Layout.preferredHeight
    Layout.maximumHeight: Layout.preferredHeight
    width: Layout.preferredWidth
    height: Layout.preferredHeight

    Kirigami.Icon {
        id: iconItem
        Layout.leftMargin: Kirigami.Units.smallSpacing
        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
        Layout.alignment: Qt.AlignVCenter
        source: root.icon
        visible: valid
        isMask: true
        color: root.ink
    }

    // Level bar
    Rectangle {
        visible: root.showingProgress
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        implicitHeight: Math.round(Kirigami.Units.gridUnit * 0.45)
        radius: height / 2
        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.18)

        Rectangle {
            width: Math.max(parent.height, parent.width * root.fraction)
            height: parent.height
            radius: height / 2
            color: root.ink
            opacity: root.fraction > 0 ? 1 : 0
            Behavior on width { NumberAnimation { duration: 90 } }
        }
    }

    TextMetrics {
        id: widest
        text: "100%"
        font: percent.font
    }

    PlasmaComponents3.Label {
        id: percent
        visible: root.showingProgress
        Layout.rightMargin: Kirigami.Units.smallSpacing
        Layout.preferredWidth: Math.ceil(widest.advanceWidth)
        horizontalAlignment: Text.AlignRight
        text: Math.round(Number(root.osdValue)) + "%"
        font.weight: Font.Medium
        font.features: { "tnum": 1 }
        textFormat: Text.PlainText
        // Louder than 100% (when allowed) shows in warning colours, as in Plasma.
        color: Number(root.osdValue) <= 100 ? root.ink
             : Number(root.osdValue) <= 125 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.negativeTextColor
    }

    // Text-only messages
    PlasmaComponents3.Label {
        visible: !root.showingProgress
        Layout.fillWidth: true
        Layout.rightMargin: Kirigami.Units.smallSpacing
        horizontalAlignment: iconItem.valid ? Text.AlignLeft : Text.AlignHCenter
        text: root.showingProgress ? "" : (root.osdValue ?? "")
        font.weight: Font.Medium
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
}
