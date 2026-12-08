// The battery menu:
//
//   Battery                       55%
//   Power Source: Battery
//   3:12 remaining
//   Battery Health: 92% · Normal
//   ──────────────
//   Energy Mode
//     Low Power / ✓ Automatic / High Power
//   ──────────────
//   ✓ Battery Protection (charge to 80%)
//   ✓ Show Percentage
//     Battery Settings…
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils

ColumnLayout {
    id: menu

    readonly property var modes: [
        { profile: "power-saver", label: "Low Power" },
        { profile: "balanced", label: "Automatic" },
        { profile: "performance", label: "High Power" }
    ]

    Layout.minimumWidth: Kirigami.Units.gridUnit * 15
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Layout.minimumHeight: implicitHeight
    Layout.maximumHeight: implicitHeight
    spacing: Kirigami.Units.smallSpacing

    ColumnLayout {
        Layout.fillWidth: true
        Layout.margins: Kirigami.Units.smallSpacing
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            PC3.Label {
                Layout.fillWidth: true
                text: "Battery"
                font.weight: Font.Bold
                textFormat: Text.PlainText
            }
            PC3.Label {
                text: root.percent + "%"
                opacity: 0.65
                textFormat: Text.PlainText
            }
        }
        PC3.Label {
            text: "Power Source: " + (root.pluggedIn ? "Power Adapter" : "Battery")
            font: Kirigami.Theme.smallFont
            opacity: 0.65
            textFormat: Text.PlainText
        }
        PC3.Label {
            text: root.timeText
            font: Kirigami.Theme.smallFont
            opacity: 0.65
            textFormat: Text.PlainText
        }
        PC3.Label {
            visible: root.health > 0
            text: "Battery Health: " + root.health + "% · " + (root.health >= 80 ? "Normal" : "Service recommended")
            font: Kirigami.Theme.smallFont
            opacity: 0.65
            textFormat: Text.PlainText
        }
    }

    Kirigami.Separator { Layout.fillWidth: true; visible: energy.visible }

    ColumnLayout {
        id: energy
        Layout.fillWidth: true
        spacing: 0
        visible: root.profileList.length > 0

        PC3.Label {
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: 2
            text: "Energy Mode"
            font.weight: Font.Bold
            textFormat: Text.PlainText
        }
        Repeater {
            model: menu.modes.filter(m => root.profileList.indexOf(m.profile) >= 0)
            MenuRow {
                required property var modelData
                text: modelData.label
                checkable: true
                checked: root.activeProfile === modelData.profile
                onClicked: root.setProfile(modelData.profile)
            }
        }
    }

    Kirigami.Separator { Layout.fillWidth: true }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        MenuRow {
            text: "Battery Protection (charge to 80%)"
            checkable: true
            checked: root.care === "on"
            opacity: root.care === "unsupported" ? 0.6 : 1
            onClicked: {
                if (root.care === "unsupported") {
                    careHint.visible = !careHint.visible;
                } else {
                    root.setCare(root.care !== "on");
                }
            }
        }
        PC3.Label {
            id: careHint
            visible: false
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.iconSizes.small + Kirigami.Units.smallSpacing * 2
            Layout.rightMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: root.careHint
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            textFormat: Text.PlainText
        }
        MenuRow {
            text: "Show Percentage"
            checkable: true
            checked: Plasmoid.configuration.showPercent
            onClicked: Plasmoid.configuration.showPercent = !Plasmoid.configuration.showPercent
        }
        MenuRow {
            text: "Battery Settings…"
            checkable: true
            onClicked: {
                root.expanded = false;
                KCMUtils.KCMLauncher.openSystemSettings("kcm_powerdevilprofilesconfig");
            }
        }
    }
}
