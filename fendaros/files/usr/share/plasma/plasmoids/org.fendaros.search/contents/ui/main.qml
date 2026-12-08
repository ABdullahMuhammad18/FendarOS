/*
    FendarOS Search button: a magnifying glass in the top bar that opens
    KRunner (apps, files, settings, sums, units), like Spotlight on a Mac.
    The keyboard way is Win+S.

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.icon: "search"
    Plasmoid.title: "Search"
    toolTipMainText: "Search"
    toolTipSubText: "Apps, files, settings and quick sums (Win+S)"
    preferredRepresentation: fullRepresentation

    P5Support.DataSource {
        id: run
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
    }

    function search() {
        run.connectSource("krunner");
    }

    Plasmoid.onActivated: search()

    fullRepresentation: MouseArea {
        id: button

        Layout.minimumWidth: Math.round(Kirigami.Units.gridUnit * 1.6)
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        Layout.fillHeight: true
        hoverEnabled: true
        onClicked: root.search()

        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: Math.min(parent.height - 4, Kirigami.Units.gridUnit * 1.25)
            radius: height / 2
            color: Kirigami.Theme.textColor
            opacity: button.containsMouse ? 0.1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }

        // Magnifying glass, drawn so it matches the other top bar symbols.
        Canvas {
            id: glass
            anchors.centerIn: parent
            width: Math.round(Kirigami.Units.gridUnit * 0.85)
            height: width
            readonly property color ink: Kirigami.Theme.textColor
            onInkChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const s = width;
                ctx.strokeStyle = ink;
                ctx.lineWidth = Math.max(1.4, s / 9);
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.arc(s * 0.42, s * 0.42, s * 0.32, 0, 2 * Math.PI);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(s * 0.66, s * 0.66);
                ctx.lineTo(s * 0.92, s * 0.92);
                ctx.stroke();
            }
        }
    }
}
