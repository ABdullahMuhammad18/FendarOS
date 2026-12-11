/*
    FendarOS widgets (Win+W): a glass panel on the left with the time,
    weather, calendar, what's playing, battery, today's screen time, storage
    and a quick note. The pencil button chooses which widgets show.
    The backend is fendaros-widgets.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import org.kde.kirigami as Kirigami

Window {
    id: win

    required property var backend
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property real u: Kirigami.Units.gridUnit
    readonly property bool previewing: Qt.application.arguments.includes("--preview")
    readonly property var d: backend.data
    readonly property var names: ({ weather: "Weather", calendar: "Calendar", music: "Now playing", battery: "Battery",
                                    screentime: "Screen Time", storage: "Storage", note: "Note" })
    property bool editing: false
    property date now: new Date()

    width: Math.round(u * 24)
    height: Screen.desktopAvailableHeight - 20
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Widgets"
    visible: true

    function shows(key) { return !backend.hidden.includes(key) }
    function temp(c) { return backend.fahrenheit ? Math.round(c * 9 / 5 + 32) + "°" : c + "°" }
    function duration(s) {
        const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
        return h > 0 ? h + " h " + m + " min" : m + " min";
    }
    function greeting() {
        const h = now.getHours();
        const part = h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening";
        return backend.name ? part + ", " + backend.name : part;
    }
    function showMe() {
        editing = false;
        now = new Date();
        backend.refresh();
        visible = true;
        raise();
        requestActivate();
        slide.restart();
    }

    Component.onCompleted: showMe()
    onActiveChanged: if (!active && !previewing && !editing) hideTimer.start()
    Timer { id: hideTimer; interval: 200; onTriggered: if (!win.active) win.visible = false }
    Timer { interval: 1000; repeat: true; running: win.visible; onTriggered: win.now = new Date() }
    Timer { interval: 3000; repeat: true; running: win.visible && win.shows("music"); onTriggered: win.backend.refreshMusic() }

    Connections {
        target: win.backend
        function onToggled() { win.visible && win.active ? win.visible = false : win.showMe() }
    }
    Shortcut { sequences: ["Escape"]; onActivated: win.editing ? win.editing = false : win.visible = false }

    component Small: QQC2.Label { color: Qt.rgba(1, 1, 1, 0.65); font: Kirigami.Theme.smallFont; wrapMode: Text.Wrap; Layout.fillWidth: true }

    Rectangle {
        id: panel
        width: parent.width
        height: parent.height
        radius: 28
        color: Qt.rgba(0.065, 0.06, 0.105, 0.95)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.13)
        clip: true

        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

        NumberAnimation on x { id: slide; from: -win.u * 3; to: 0; duration: 220; easing.type: Easing.OutCubic; running: false }
        NumberAnimation on opacity { from: 0; to: 1; duration: 180; running: slide.running }

        Flickable {
            anchors.fill: parent
            anchors.margins: win.u
            contentHeight: page.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

            ColumnLayout {
                id: page
                width: parent.width
                spacing: win.u * 0.7

                // ---- time and greeting
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        QQC2.Label {
                            text: Qt.formatTime(win.now, Qt.locale().timeFormat(Locale.ShortFormat))
                            color: "white"
                            font.pixelSize: Math.round(win.u * 2.6)
                            font.weight: Font.Light
                            TapHandler { onTapped: win.backend.openApp("clock") }
                        }
                        QQC2.Label { text: Qt.formatDate(win.now, "dddd, d MMMM"); color: "white"; font.weight: Font.DemiBold }
                        QQC2.Label { text: win.greeting(); color: Qt.rgba(1, 1, 1, 0.65) }
                    }
                    QQC2.ToolButton {
                        Layout.alignment: Qt.AlignTop
                        icon.name: win.editing ? "dialog-ok" : "document-edit"
                        icon.color: "white"
                        checkable: true
                        checked: win.editing
                        QQC2.ToolTip.text: win.editing ? "Done" : "Choose widgets"
                        QQC2.ToolTip.visible: hovered
                        onClicked: win.editing = !win.editing
                    }
                }

                // ---- weather
                Card {
                    panel: win
                    id: wx
                    key: "weather"
                    icon: "weather-few-clouds"
                    readonly property var w: win.d.weather || {}
                    readonly property var n: w.now || {}
                    clickable: false
                    Small { visible: !(wx.w.ok && wx.n.icon); text: wx.w.problem || "Looking up the weather…" }
                    RowLayout {
                        visible: !!wx.n.icon
                        Layout.fillWidth: true
                        spacing: win.u * 0.6
                        Kirigami.Icon { source: wx.n.icon || ""; Layout.preferredWidth: win.u * 3.2; Layout.preferredHeight: win.u * 3.2 }
                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true
                            QQC2.Label {
                                text: win.temp(wx.n.temp)
                                color: "white"
                                font.pixelSize: Math.round(win.u * 2.3)
                                QQC2.ToolTip.text: "Switch between °C and °F"
                                QQC2.ToolTip.visible: unitsHover.hovered
                                HoverHandler { id: unitsHover }
                                TapHandler { onTapped: win.backend.toggleUnits() }
                            }
                            QQC2.Label { text: wx.n.words + (wx.w.place ? " · " + wx.w.place : ""); color: "white"; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                    }
                    Small {
                        visible: !!wx.n.icon
                        text: "Feels like " + win.temp(wx.n.feels) + " · Humidity " + wx.n.humidity + "% · Wind " + wx.n.wind + " km/h"
                              + (wx.w.stale ? " · offline, last known" : "")
                    }
                    RowLayout {
                        visible: (wx.w.days || []).length > 0
                        Layout.fillWidth: true
                        Layout.topMargin: win.u * 0.3
                        Repeater {
                            model: wx.w.days || []
                            Item {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.alignment: Qt.AlignTop
                                implicitHeight: day.implicitHeight
                            ColumnLayout {
                                id: day
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 2
                                QQC2.Label { text: modelData.name; color: Qt.rgba(1, 1, 1, 0.7); font: Kirigami.Theme.smallFont; Layout.alignment: Qt.AlignHCenter }
                                Kirigami.Icon { source: modelData.icon; Layout.preferredWidth: win.u * 1.5; Layout.preferredHeight: win.u * 1.5; Layout.alignment: Qt.AlignHCenter }
                                QQC2.Label { text: win.temp(modelData.max); color: "white"; Layout.alignment: Qt.AlignHCenter }
                                QQC2.Label { text: win.temp(modelData.min); color: Qt.rgba(1, 1, 1, 0.55); font: Kirigami.Theme.smallFont; Layout.alignment: Qt.AlignHCenter }
                                QQC2.Label { visible: modelData.rain >= 30; text: "💧" + modelData.rain + "%"; color: "#7dd3fc"; font: Kirigami.Theme.smallFont; Layout.alignment: Qt.AlignHCenter }
                            }
                            }
                        }
                    }
                    Small {
                        visible: !!wx.w.sunrise
                        text: "Sunrise " + wx.w.sunrise + " · Sunset " + wx.w.sunset + " · Open-Meteo"
                        opacity: 0.8
                    }
                }

                // ---- calendar
                Card {
                    panel: win
                    id: cal
                    key: "calendar"
                    icon: "office-calendar"
                    clickable: false
                    property int shift: 0
                    readonly property date first: new Date(win.now.getFullYear(), win.now.getMonth() + shift, 1)
                    readonly property int lead: (first.getDay() + 6) % 7      // weeks start on Monday
                    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
                    RowLayout {
                        Layout.fillWidth: true
                        QQC2.Label { text: Qt.formatDate(cal.first, "MMMM yyyy"); color: "white"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                        QQC2.ToolButton { icon.name: "go-previous"; icon.color: "white"; onClicked: cal.shift--; implicitHeight: win.u * 1.6; implicitWidth: win.u * 1.6 }
                        QQC2.ToolButton { visible: cal.shift !== 0; icon.name: "go-jump-today"; icon.color: "white"; onClicked: cal.shift = 0; implicitHeight: win.u * 1.6; implicitWidth: win.u * 1.6 }
                        QQC2.ToolButton { icon.name: "go-next"; icon.color: "white"; onClicked: cal.shift++; implicitHeight: win.u * 1.6; implicitWidth: win.u * 1.6 }
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 7
                        rowSpacing: 2
                        columnSpacing: 2
                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                            QQC2.Label { required property string modelData; text: modelData; color: Qt.rgba(1, 1, 1, 0.5); font: Kirigami.Theme.smallFont; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true }
                        }
                        Repeater {
                            model: 42
                            Rectangle {
                                required property int index
                                readonly property int day: index - cal.lead + 1
                                readonly property bool real: day >= 1 && day <= cal.days
                                readonly property bool today: real && cal.shift === 0 && day === win.now.getDate()
                                visible: index < 35 || cal.lead + cal.days > 35
                                Layout.fillWidth: true
                                implicitHeight: win.u * 1.7
                                radius: height / 2
                                color: today ? win.accent : "transparent"
                                QQC2.Label {
                                    anchors.centerIn: parent
                                    text: parent.real ? parent.day : ""
                                    color: "white"
                                    opacity: (index % 7) > 4 && !parent.today ? 0.6 : 1
                                    font.weight: parent.today ? Font.Bold : Font.Normal
                                }
                            }
                        }
                    }
                }

                // ---- now playing
                Card {
                    panel: win
                    id: music
                    key: "music"
                    icon: "audio-x-generic"
                    clickable: false
                    readonly property var m: win.d.music || {}
                    Small { visible: !music.m.title; text: "Nothing playing. Music and videos you play show up here." }
                    RowLayout {
                        visible: !!music.m.title
                        Layout.fillWidth: true
                        spacing: win.u * 0.6
                        Rectangle {
                            implicitWidth: win.u * 3.4
                            implicitHeight: win.u * 3.4
                            radius: 12
                            color: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.35)
                            clip: true
                            Kirigami.Icon { anchors.centerIn: parent; width: parent.width * 0.5; height: width; source: "audio-x-generic"; color: "white"; visible: art.status !== Image.Ready }
                            Image { id: art; anchors.fill: parent; source: music.m.art || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 160 }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            QQC2.Label { text: music.m.title || ""; color: "white"; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                            QQC2.Label { text: music.m.artist || ""; color: Qt.rgba(1, 1, 1, 0.65); elide: Text.ElideRight; Layout.fillWidth: true }
                            RowLayout {
                                QQC2.ToolButton { icon.name: "media-skip-backward"; icon.color: "white"; onClicked: win.backend.media("Previous") }
                                QQC2.ToolButton { icon.name: music.m.status === "Playing" ? "media-playback-pause" : "media-playback-start"; icon.color: "white"; onClicked: win.backend.media("PlayPause") }
                                QQC2.ToolButton { icon.name: "media-skip-forward"; icon.color: "white"; onClicked: win.backend.media("Next") }
                            }
                        }
                    }
                }

                // ---- battery and storage, side by side
                RowLayout {
                    Layout.fillWidth: true
                    spacing: win.u * 0.7
                    visible: (win.shows("battery") && win.d.battery.present) || win.shows("storage")
                    Card {
                        panel: win
                        key: "battery"
                        icon: (win.d.battery || {}).charging ? "battery-charging" : "battery-good"
                        visible: win.shows("battery") && (win.d.battery || {}).present === true
                        Layout.preferredWidth: 1
                        QQC2.Label { text: (win.d.battery || {}).level + "%"; color: "white"; font.pixelSize: Math.round(win.u * 1.6) }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            radius: 3
                            color: Qt.rgba(1, 1, 1, 0.12)
                            Rectangle {
                                width: parent.width * ((win.d.battery || {}).level || 0) / 100
                                height: parent.height
                                radius: 3
                                color: ((win.d.battery || {}).level || 0) <= 15 && !(win.d.battery || {}).charging ? "#f87171" : (win.d.battery || {}).charging ? "#4ade80" : win.accent
                            }
                        }
                        Small { text: (win.d.battery || {}).left || (win.d.battery || {}).status || "" }
                    }
                    Card {
                        panel: win
                        key: "storage"
                        icon: "drive-harddisk"
                        Layout.preferredWidth: 1
                        QQC2.Label { text: ((win.d.storage || {}).free || 0) + " GB"; color: "white"; font.pixelSize: Math.round(win.u * 1.6) }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            radius: 3
                            color: Qt.rgba(1, 1, 1, 0.12)
                            Rectangle {
                                width: parent.width * ((win.d.storage || {}).used || 0)
                                height: parent.height
                                radius: 3
                                color: ((win.d.storage || {}).used || 0) > 0.9 ? "#f87171" : win.accent
                            }
                        }
                        Small { text: "free of " + ((win.d.storage || {}).total || 0) + " GB" }
                    }
                }

                // ---- screen time
                Card {
                    panel: win
                    id: st
                    key: "screentime"
                    icon: "fendaros-screentime"
                    readonly property var s: win.d.screentime || {}
                    QQC2.Label { text: st.s.total !== undefined ? win.duration(st.s.total) + " today" : "Counting…"; color: "white"; font.pixelSize: Math.round(win.u * 1.3) }
                    Repeater {
                        model: st.s.apps || []
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Kirigami.Icon { source: modelData.icon; fallback: "application-x-executable"; Layout.preferredWidth: win.u * 1.2; Layout.preferredHeight: win.u * 1.2 }
                            QQC2.Label { text: modelData.name; color: "white"; elide: Text.ElideRight; Layout.fillWidth: true }
                            QQC2.Label { text: win.duration(modelData.seconds); color: Qt.rgba(1, 1, 1, 0.6) }
                        }
                    }
                }

                // ---- note
                Card {
                    panel: win
                    key: "note"
                    icon: "document-edit"
                    clickable: false
                    QQC2.TextArea {
                        id: note
                        Layout.fillWidth: true
                        Layout.minimumHeight: win.u * 4
                        wrapMode: TextEdit.Wrap
                        placeholderText: "Jot something down…"
                        color: "white"
                        placeholderTextColor: Qt.rgba(1, 1, 1, 0.4)
                        background: Item {}
                        text: win.backend.note
                        onTextChanged: if (activeFocus) saveTimer.restart()
                        Timer { id: saveTimer; interval: 600; onTriggered: win.backend.saveNote(note.text) }
                    }
                }

                // ---- hidden widgets (when choosing)
                ColumnLayout {
                    visible: win.editing
                    Layout.fillWidth: true
                    QQC2.Label { text: win.backend.hidden.length ? "Hidden widgets" : "All widgets are showing."; color: Qt.rgba(1, 1, 1, 0.7) }
                    Flow {
                        Layout.fillWidth: true
                        spacing: win.u * 0.4
                        Repeater {
                            model: win.backend.hidden
                            QQC2.Button {
                                required property string modelData
                                text: win.names[modelData]
                                icon.name: "list-add"
                                onClicked: win.backend.showWidget(modelData, true)
                            }
                        }
                    }
                }

                Item { implicitHeight: win.u * 0.5 }
            }
        }
    }
}
