// The Control Center popup, laid out like macOS Tahoe:
//
//   [ Wi-Fi / Bluetooth / Airplane ]  [ Focus           ]
//                                     [ Dark ] [ Shot   ]
//   [ Display ---------------------------------------- ]
//   [ Sound ------------------------------------------ ]
//   [ Now playing (when something plays)               ]
//
// Each part is loaded on its own, so a missing piece (say, no Bluetooth
// support installed) never takes the rest of Control Center down.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

Item {
    id: cc

    readonly property real gap: Kirigami.Units.largeSpacing
    readonly property real half: (width - gap) / 2
    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5

    Layout.minimumWidth: Kirigami.Units.gridUnit * 20
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Layout.minimumHeight: column.implicitHeight
    Layout.preferredHeight: column.implicitHeight
    Layout.maximumHeight: column.implicitHeight

    // Runs FendarOS's theme switch and the screenshot tool.
    P5Support.DataSource {
        id: run
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
        function command(cmd) { connectSource(cmd); }
    }

    ColumnLayout {
        id: column
        width: parent.width
        spacing: cc.gap

        RowLayout {
            Layout.fillWidth: true
            spacing: cc.gap

            Module {
                id: connectivity
                Layout.preferredWidth: cc.half
                Layout.fillHeight: true
                spacing: Kirigami.Units.largeSpacing

                Loader { Layout.fillWidth: true; source: "WifiRow.qml" }
                Loader { Layout.fillWidth: true; source: "BluetoothRow.qml" }
                Loader { Layout.fillWidth: true; source: "AirplaneRow.qml" }
            }

            ColumnLayout {
                Layout.preferredWidth: cc.half
                Layout.fillHeight: true
                spacing: cc.gap

                Loader {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    source: "FocusTile.qml"
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: cc.gap

                    SmallTile {
                        Layout.preferredWidth: (cc.half - cc.gap) / 2
                        label: "Dark Mode"
                        drawnSymbol: "contrast"
                        checked: cc.dark
                        onClicked: run.command("/usr/local/bin/fendaros-apply-theme " + (cc.dark ? "--light" : "--dark"))
                    }
                    SmallTile {
                        Layout.preferredWidth: (cc.half - cc.gap) / 2
                        label: "Screenshot"
                        iconName: "applets-screenshooter-symbolic"
                        fallbackIcon: "spectacle"
                        onClicked: {
                            root.expanded = false;
                            // Wait for this pop-up to close, then pick an area.
                            run.command("spectacle --region --delay 400");
                        }
                    }
                }
            }
        }

        Loader { Layout.fillWidth: true; source: "DisplayBlock.qml"; visible: item !== null && item.shown }
        Loader { Layout.fillWidth: true; source: "SoundBlock.qml"; visible: item !== null && item.shown }
        Loader { Layout.fillWidth: true; source: "NowPlaying.qml"; visible: item !== null && item.shown }
    }
}
