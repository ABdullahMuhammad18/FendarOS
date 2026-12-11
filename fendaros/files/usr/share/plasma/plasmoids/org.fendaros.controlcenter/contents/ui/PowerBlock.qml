// Power in Control Center: Lock, Sleep, Restart and Shut Down, and the full
// power menu (also Win+Esc or Ctrl+Alt+Delete). Restart and Shut Down go
// through FendarOS's power screen, which tells you if an app still has
// unsaved work.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.sessions as Sessions

Module {
    id: block

    readonly property bool shown: true
    signal done()           // close Control Center
    signal menu()           // open the full power menu

    Sessions.SessionManagement { id: session }

    RowLayout {
        Layout.fillWidth: true
        PC3.Label {
            text: "Power"
            font.weight: Font.DemiBold
            textFormat: Text.PlainText
            Layout.fillWidth: true
        }
        PC3.ToolButton {
            icon.name: "application-menu"
            text: "All options (Win+Esc)"
            display: PC3.AbstractButton.IconOnly
            PC3.ToolTip.text: text
            PC3.ToolTip.visible: hovered
            onClicked: block.menu()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: [
                { key: "lock", name: "Lock", icon: "system-lock-screen-symbolic", fallback: "system-lock-screen" },
                { key: "sleep", name: "Sleep", icon: "system-suspend-symbolic", fallback: "system-suspend" },
                { key: "restart", name: "Restart", icon: "system-reboot-symbolic", fallback: "system-reboot" },
                { key: "shutdown", name: "Shut Down", icon: "system-shutdown-symbolic", fallback: "system-shutdown" }
            ]
            ColumnLayout {
                required property var modelData
                readonly property bool can: modelData.key === "lock" ? session.canLock
                                          : modelData.key === "sleep" ? session.canSuspend
                                          : modelData.key === "restart" ? session.canReboot : session.canShutdown
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Kirigami.Units.smallSpacing
                enabled: can

                ToggleCircle {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: modelData.icon
                    fallbackIcon: modelData.fallback
                    Accessible.name: modelData.name
                    onClicked: {
                        block.done();
                        if (modelData.key === "lock") session.lock();
                        else if (modelData.key === "sleep") session.suspend();
                        else if (modelData.key === "restart") session.requestReboot();
                        else session.requestShutdown();
                    }
                }
                PC3.Label {
                    Layout.fillWidth: true
                    text: modelData.name
                    font: Kirigami.Theme.smallFont
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
