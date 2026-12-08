// Screen brightness (one slider per screen that supports it), from PowerDevil.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.brightnesscontrolplugin

Module {
    id: block

    readonly property bool shown: brightness.isBrightnessAvailable && screens.count > 0
    visible: shown

    ScreenBrightnessControl {
        id: brightness
        // Control Center shows the change itself; no extra pop-up.
        isSilent: true
    }

    PC3.Label {
        text: "Display"
        font.weight: Font.DemiBold
        textFormat: Text.PlainText
    }

    Repeater {
        id: screens
        model: brightness.displays

        ColumnLayout {
            id: screen
            required property int index
            required property string displayName
            required property string label
            required property int brightness
            required property int maxBrightness

            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            PC3.Label {
                visible: screens.count > 1
                text: screen.label
                font: Kirigami.Theme.smallFont
                opacity: 0.65
                textFormat: Text.PlainText
            }

            TahoeSlider {
                Layout.fillWidth: true
                iconName: "display-brightness-symbolic"
                fallbackIcon: "video-display-brightness"
                from: 0
                to: 100
                value: screen.maxBrightness > 0 ? Math.round(100 * screen.brightness / screen.maxBrightness) : 0
                // Never all the way to black.
                onMoved: brightness.setBrightness(screen.displayName,
                    Math.max(1, Math.round(value / 100 * screen.maxBrightness)))
            }
        }
    }
}
