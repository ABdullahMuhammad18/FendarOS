/*
    FendarOS Themes: the look (light, dark, automatic), a colour theme, the
    wallpaper and the sounds. The backend is fendaros-themes (Python).

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: win

    required property var backend
    readonly property var st: backend.state
    readonly property real u: Kirigami.Units.gridUnit
    readonly property color accent: Kirigami.Theme.highlightColor

    title: "Themes"
    width: Math.round(u * 40)
    height: Math.round(u * 46)
    minimumWidth: Math.round(u * 30)
    minimumHeight: Math.round(u * 30)
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.None
    pageStack.initialPage: page

    Connections {
        target: win.backend
        function onMessage(text) { note.text = text; note.visible = true; hideNote.restart() }
    }
    Timer { id: hideNote; interval: 6000; onTriggered: note.visible = false }

    FileDialog {
        id: picker
        title: "Choose a picture for your wallpaper"
        nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp)"]
        onAccepted: win.backend.setWallpaper(selectedFile.toString())
    }

    component Heading: Kirigami.Heading { level: 2; Layout.topMargin: win.u * 0.8 }
    component Hint: QQC2.Label { opacity: 0.7; wrapMode: Text.Wrap; Layout.fillWidth: true }

    Kirigami.ScrollablePage {
        id: page
        padding: win.u * 1.4

        ColumnLayout {
            spacing: win.u * 0.7

            Kirigami.Heading { text: "Themes"; level: 1 }
            Hint { text: "Make FendarOS yours: light or dark, your colour, your wallpaper and your sounds." }

            Kirigami.InlineMessage {
                id: note
                Layout.fillWidth: true
                type: Kirigami.MessageType.Positive
                showCloseButton: true
            }

            // ---- appearance
            Heading { text: "Appearance" }
            RowLayout {
                Layout.fillWidth: true
                spacing: win.u * 0.8
                Repeater {
                    model: [{ key: "light", name: "Light" }, { key: "dark", name: "Dark" }, { key: "auto", name: "Automatic" }]
                    ColumnLayout {
                        required property var modelData
                        readonly property bool chosen: win.st.look === modelData.key
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: win.u * 0.3
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: width * 0.62
                            radius: 14
                            color: "transparent"
                            border.width: parent.chosen ? 3 : 1
                            border.color: parent.chosen ? win.accent : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2)
                            // a little desktop: wallpaper, top bar, a window and the dock
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 5
                                radius: 10
                                clip: true
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: modelData.key === "light" ? "#eef0ff" : "#141026" }
                                    GradientStop { position: modelData.key === "auto" ? 0.5 : 1; color: modelData.key === "light" ? "#dcd4ff" : "#2a1f55" }
                                    GradientStop { position: modelData.key === "auto" ? 0.501 : 1; color: modelData.key === "auto" ? "#eef0ff" : (modelData.key === "light" ? "#dcd4ff" : "#2a1f55") }
                                    GradientStop { position: 1; color: modelData.key === "auto" ? "#dcd4ff" : (modelData.key === "light" ? "#dcd4ff" : "#2a1f55") }
                                }
                                Rectangle { width: parent.width; height: 7; color: modelData.key === "dark" ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.6) }
                                Rectangle {
                                    x: parent.width * 0.16; y: parent.height * 0.22
                                    width: parent.width * 0.6; height: parent.height * 0.5
                                    radius: 6
                                    color: modelData.key === "dark" ? "#2b2540" : "white"
                                    border.color: Qt.rgba(0, 0, 0, 0.12)
                                    Row {
                                        x: 6; y: 5; spacing: 3
                                        Repeater { model: ["#ff5f57", "#febc2e", "#28c840"]; Rectangle { required property string modelData; width: 5; height: 5; radius: 2.5; color: modelData } }
                                    }
                                    Rectangle { x: 8; y: 16; width: parent.width * 0.5; height: 4; radius: 2; color: win.accent }
                                    Rectangle { x: 8; y: 24; width: parent.width * 0.7; height: 3; radius: 1.5; color: modelData.key === "dark" ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(0, 0, 0, 0.2) }
                                }
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 4
                                    width: parent.width * 0.45; height: 9; radius: 4
                                    color: modelData.key === "dark" ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(1, 1, 1, 0.75)
                                }
                            }
                            TapHandler { onTapped: win.backend.setLook(modelData.key) }
                        }
                        QQC2.Label { text: modelData.name; font.weight: parent.chosen ? Font.DemiBold : Font.Normal; Layout.alignment: Qt.AlignHCenter }
                    }
                }
            }
            Hint { text: "Automatic is light by day and dark from sunset to sunrise." }

            // ---- colour
            Heading { text: "Colour" }
            Flow {
                Layout.fillWidth: true
                spacing: win.u * 0.9
                Repeater {
                    model: win.backend.accents
                    ColumnLayout {
                        required property var modelData
                        readonly property bool chosen: win.st.accent === modelData.key
                        spacing: win.u * 0.25
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: win.u * 2.6
                            implicitHeight: implicitWidth
                            radius: width / 2
                            color: "transparent"
                            border.width: parent.chosen ? 3 : 0
                            border.color: modelData.colour
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 10
                                height: width
                                radius: width / 2
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Qt.lighter(modelData.colour, 1.35) }
                                    GradientStop { position: 1; color: modelData.colour }
                                }
                                Kirigami.Icon { anchors.centerIn: parent; width: parent.width * 0.5; height: width; source: "checkmark"; color: "white"; isMask: true; visible: parent.parent.parent.chosen }
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: win.backend.setAccent(modelData.key, matchSwitch.checked) }
                        }
                        QQC2.Label { text: modelData.name; Layout.alignment: Qt.AlignHCenter; font: Kirigami.Theme.smallFont }
                    }
                }
            }
            QQC2.Switch {
                id: matchSwitch
                text: "Change the wallpaper to match"
                checked: true
            }
            Hint { text: "The colour is used for selections, buttons, switches and highlights everywhere." }

            // ---- wallpaper
            Heading { text: "Wallpaper" }
            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor(page.width / (win.u * 11)))
                columnSpacing: win.u * 0.7
                rowSpacing: win.u * 0.7
                Repeater {
                    model: win.backend.wallpapers
                    ColumnLayout {
                        required property var modelData
                        readonly property bool chosen: win.st.wallpaper === modelData.path
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: win.u * 0.25
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: width * 9 / 16
                            radius: 12
                            color: "transparent"
                            border.width: parent.chosen ? 3 : 0
                            border.color: win.accent
                            Image {
                                anchors.fill: parent
                                anchors.margins: parent.parent.chosen ? 5 : 0
                                source: modelData.preview
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 400
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: win.backend.setWallpaper(modelData.path) }
                        }
                        QQC2.Label { text: modelData.name; elide: Text.ElideRight; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font: Kirigami.Theme.smallFont }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: win.u * 0.25
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: width * 9 / 16
                        radius: 12
                        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                        border.width: 1
                        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
                        Kirigami.Icon { anchors.centerIn: parent; width: win.u * 2; height: width; source: "insert-image" }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: picker.open() }
                    }
                    QQC2.Label { text: "Your own picture…"; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font: Kirigami.Theme.smallFont }
                }
            }
            Hint { text: "Light and dark wallpapers change with the look. The lock screen uses the same picture." }

            // ---- sounds
            Heading { text: "Sounds" }
            Repeater {
                model: win.backend.soundThemes
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    QQC2.RadioButton {
                        checked: win.st.sounds.theme === modelData.key
                        text: modelData.name
                        onClicked: win.backend.setSounds(modelData.key, win.st.sounds.tone || "")
                        Layout.preferredWidth: win.u * 8
                    }
                    QQC2.Label { text: modelData.about; opacity: 0.7; Layout.fillWidth: true; elide: Text.ElideRight }
                    QQC2.ToolButton {
                        visible: modelData.key !== "off"
                        icon.name: "media-playback-start"
                        QQC2.ToolTip.text: "Listen"
                        QQC2.ToolTip.visible: hovered
                        onClicked: win.backend.previewTheme(modelData.key)
                    }
                }
            }
            Kirigami.Heading { text: "Notification sound"; level: 4; Layout.topMargin: win.u * 0.4; visible: win.st.sounds.theme !== "off" }
            Flow {
                visible: win.st.sounds.theme !== "off"
                Layout.fillWidth: true
                spacing: win.u * 0.4
                QQC2.Button {
                    text: "The theme's own"
                    checkable: true
                    checked: !win.st.sounds.tone
                    onClicked: win.backend.setSounds(win.st.sounds.theme, "")
                }
                Repeater {
                    model: win.backend.tones
                    QQC2.Button {
                        required property var modelData
                        text: modelData.name
                        icon.name: "audio-volume-high"
                        checkable: true
                        checked: win.st.sounds.tone === modelData.key
                        onClicked: win.backend.setSounds(win.st.sounds.theme, modelData.key)
                    }
                }
            }
            Hint { text: "Picking a notification sound plays it. More sound settings: System Settings › Notifications." }

            RowLayout {
                visible: win.backend.busy !== ""
                Layout.topMargin: win.u
                QQC2.BusyIndicator { running: parent.visible; implicitWidth: win.u * 2; implicitHeight: win.u * 2 }
                QQC2.Label { text: win.backend.busy === "look" || win.backend.busy === "accent" ? "Changing the look…" : "One moment…" }
            }
        }
    }
}
