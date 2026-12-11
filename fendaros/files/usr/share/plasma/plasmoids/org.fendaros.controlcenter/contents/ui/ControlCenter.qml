// The Control Center popup, laid out like macOS Tahoe:
//
//   [ Wi-Fi / Bluetooth / Airplane ]  [ Focus           ]
//                                     [ Dark ] [ Shot   ]
//   [ Mirroring ] [ Nearby Share ] [ Desktop Icons ] [ Keyboard ]
//   [ Display ---------------------------------------- ]
//   [ Sound ------------------------------------------ ]
//   [ Now playing (when something plays)               ]
//   [ Power: Lock  Sleep  Restart  Shut Down        … ]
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

    // Screen Mirroring, desktop icons and on-screen keyboard: their state, asked
    // from FendarOS's small tools each time Control Center opens.
    property bool mirroring: false
    property bool iconsHidden: false
    property bool keyboardOn: false
    // Dark Mode follows the sun (fendaros-auto-theme)
    property bool autoDark: true

    // Runs FendarOS's tools (theme switch, screenshot, mirroring...).
    P5Support.DataSource {
        id: run
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            const out = String(data["stdout"] || "").trim();
            if (source.endsWith("fendaros-mirroring status")) {
                cc.mirroring = out === "on";
            } else if (source.endsWith("fendaros-desktop-icons status")) {
                cc.iconsHidden = out === "hidden";
            } else if (source.endsWith("fendaros-auto-theme status")) {
                cc.autoDark = out === "auto";
            } else if (source.endsWith("fendaros-keyboard status")) {
                cc.keyboardOn = out === "on";
            }
            disconnectSource(source);
        }
        function command(cmd) { connectSource(cmd); }
    }

    function refresh() {
        run.command("/usr/local/bin/fendaros-mirroring status");
        run.command("/usr/local/bin/fendaros-desktop-icons status");
        run.command("/usr/local/bin/fendaros-keyboard status");
        run.command("/usr/local/bin/fendaros-auto-theme status");
    }
    Timer {
        id: refreshSoon
        interval: 1200
        onTriggered: cc.refresh()
    }
    Component.onCompleted: refresh()
    Connections {
        target: root
        function onExpandedChanged() {
            if (root.expanded) {
                cc.refresh();
            }
        }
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
                        // tap: dark or light by hand; "Auto": light by day, dark from sunset
                        pill: "Auto"
                        pillOn: cc.autoDark
                        onClicked: {
                            cc.autoDark = false;
                            run.command("/usr/local/bin/fendaros-auto-theme toggle");
                        }
                        onPillClicked: {
                            cc.autoDark = true;
                            run.command("/usr/local/bin/fendaros-auto-theme auto");
                        }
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

        // Sharing and touch: four small tiles.
        RowLayout {
            Layout.fillWidth: true
            spacing: cc.gap
            readonly property real tile: (cc.width - cc.gap * 3) / 4

            SmallTile {
                Layout.preferredWidth: parent.tile
                label: "Mirroring"
                iconName: "screen-shared-symbolic"
                fallbackIcon: "video-display"
                checked: cc.mirroring
                onClicked: {
                    cc.mirroring = !cc.mirroring;
                    run.command("/usr/local/bin/fendaros-mirroring " + (cc.mirroring ? "on --notify" : "off"));
                    refreshSoon.restart();
                }
            }
            SmallTile {
                Layout.preferredWidth: parent.tile
                label: "Nearby Share"
                iconName: "send-to-symbolic"
                fallbackIcon: "folder-network"
                onClicked: {
                    root.expanded = false;
                    run.command("/usr/local/bin/fendaros-nearby-share");
                }
            }
            SmallTile {
                Layout.preferredWidth: parent.tile
                label: cc.iconsHidden ? "Icons Hidden" : "Desktop Icons"
                iconName: "user-desktop-symbolic"
                fallbackIcon: "user-desktop"
                checked: !cc.iconsHidden
                onClicked: {
                    cc.iconsHidden = !cc.iconsHidden;
                    run.command("/usr/local/bin/fendaros-desktop-icons " + (cc.iconsHidden ? "hide" : "show"));
                }
            }
            SmallTile {
                Layout.preferredWidth: parent.tile
                label: "Keyboard"
                iconName: "input-keyboard-symbolic"
                fallbackIcon: "input-keyboard"
                checked: cc.keyboardOn
                onClicked: {
                    root.expanded = false;
                    cc.keyboardOn = !cc.keyboardOn;
                    run.command("/usr/local/bin/fendaros-keyboard " + (cc.keyboardOn ? "on" : "off"));
                }
            }
        }

        Loader { Layout.fillWidth: true; source: "DisplayBlock.qml"; visible: item !== null && item.shown }
        Loader { Layout.fillWidth: true; source: "SoundBlock.qml"; visible: item !== null && item.shown }
        Loader { Layout.fillWidth: true; source: "NowPlaying.qml"; visible: item !== null && item.shown }
        Loader {
            id: powerLoader
            Layout.fillWidth: true
            source: "PowerBlock.qml"
            visible: item !== null && item.shown
            Connections {
                target: powerLoader.item
                function onDone() { root.expanded = false }
                function onMenu() {
                    root.expanded = false;
                    run.command("/usr/local/bin/fendaros-power-menu");
                }
            }
        }
    }
}
