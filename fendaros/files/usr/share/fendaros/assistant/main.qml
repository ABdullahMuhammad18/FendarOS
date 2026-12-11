/*
    FendarOS Assistant (Win+C): a glass panel at the top of the screen. Type a
    question or something to do; the answer streams in under it. The first
    time, it offers to download its brain (it then works offline).
    The backend is fendaros-assistant (Python).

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

    width: Math.round(u * 38)
    height: Math.min(Math.round(Screen.height * 0.78), panel.implicitHeight + u * 2)
    x: Math.round((Screen.width - width) / 2)
    y: Math.round(Screen.height * 0.12)
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Assistant"
    visible: true

    ListModel { id: chat }

    function showMe() {
        visible = true;
        raise();
        requestActivate();
        field.forceActiveFocus();
        backend.prepare();
    }
    function send(text) {
        text = text.trim();
        if (!text || backend.busy || !backend.ready) {
            return;
        }
        chat.append({ who: "you", text: text, notes: "" });
        chat.append({ who: "assistant", text: "", notes: "" });
        field.text = "";
        backend.ask(text);
        list.positionViewAtEnd();
    }

    Component.onCompleted: {
        showMe();
        if (backend.talkOnStart) talkTimer.start();
    }
    Timer { id: talkTimer; interval: 350; onTriggered: win.talk() }
    property bool voiceOffer: false
    function talk() {
        if (!backend.ready) return;
        if (!backend.voiceReady) { voiceOffer = true; return; }
        backend.listen();
    }
    onActiveChanged: if (!active && !backend.busy && !backend.downloading && !backend.voiceDownloading && !backend.listening) hideTimer.start()
    Timer { id: hideTimer; interval: 250; onTriggered: if (!win.active) win.visible = false }

    Connections {
        target: win.backend
        function onToggled() { win.visible && win.active ? win.visible = false : win.showMe() }
        function onTalkRequested() { win.showMe(); talkTimer.start(); }
        function onHeard(text) { field.text = text; win.send(text) }
        function onToken(text) {
            if (chat.count) {
                chat.setProperty(chat.count - 1, "text", text);
                list.positionViewAtEnd();
            }
        }
        function onNote(note) {
            if (chat.count) {
                const old = chat.get(chat.count - 1).notes;
                chat.setProperty(chat.count - 1, "notes", old ? old + "\n" + note : note);
            }
        }
        function onAnswered(text) {
            if (chat.count && text) {
                chat.setProperty(chat.count - 1, "text", text);
            }
            if (chat.count && !chat.get(chat.count - 1).text && !chat.get(chat.count - 1).notes) {
                chat.setProperty(chat.count - 1, "text", "Done.");
            }
            list.positionViewAtEnd();
        }
        function onFailed(message) {
            if (chat.count && chat.get(chat.count - 1).who === "assistant" && !chat.get(chat.count - 1).text) {
                chat.setProperty(chat.count - 1, "text", message);
            } else {
                chat.append({ who: "assistant", text: message, notes: "" });
            }
        }
    }

    Shortcut { sequences: ["Escape"]; onActivated: backend.busy ? backend.stop() : (win.visible = false) }
    Shortcut { sequences: ["Ctrl+N"]; onActivated: { chat.clear(); backend.newChat(); } }

    Rectangle {
        id: panel
        anchors.fill: parent
        anchors.margins: u
        implicitHeight: column.implicitHeight + u * 2
        radius: 28
        color: Qt.rgba(0.075, 0.06, 0.13, 0.94)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: u
            spacing: u * 0.8

            // ---- ask
            RowLayout {
                Layout.fillWidth: true
                spacing: u * 0.6
                Orb {
                    Layout.preferredWidth: u * 2.2
                    Layout.preferredHeight: u * 2.2
                    busy: win.backend.busy || win.backend.listening === "understanding"
                    level: win.backend.listening === "listening" ? win.backend.level : 0
                }
                QQC2.TextField {
                    id: field
                    Layout.fillWidth: true
                    font.pixelSize: Math.round(u * 1.05)
                    placeholderText: win.backend.listening === "listening" ? "Listening… say what you want"
                                   : win.backend.listening === "understanding" ? "Getting what you said…"
                                   : win.backend.ready ? "Ask anything, or tell me what to do…" : "Download the assistant below to start"
                    enabled: win.backend.ready
                    background: Item {}
                    color: "white"
                    placeholderTextColor: Qt.rgba(1, 1, 1, 0.5)
                    onAccepted: win.send(text)
                }
                QQC2.ToolButton {
                    visible: win.backend.ready && !win.backend.busy
                    icon.name: win.backend.listening ? "media-playback-stop" : "audio-input-microphone"
                    icon.color: win.backend.listening === "listening" ? "#f87171" : "white"
                    QQC2.ToolTip.text: win.backend.listening ? "Stop listening" : "Talk (Win+Shift+C)"
                    QQC2.ToolTip.visible: hovered
                    onClicked: win.talk()
                }
                QQC2.ToolButton {
                    visible: win.backend.busy
                    icon.name: "media-playback-stop"
                    QQC2.ToolTip.text: "Stop"
                    QQC2.ToolTip.visible: hovered
                    onClicked: win.backend.stop()
                }
                QQC2.ToolButton {
                    visible: chat.count > 0 && !win.backend.busy
                    icon.name: "edit-clear-history"
                    QQC2.ToolTip.text: "New chat (Ctrl+N)"
                    QQC2.ToolTip.visible: hovered
                    onClicked: { chat.clear(); win.backend.newChat(); }
                }
            }

            // ---- first time: get the brain
            ColumnLayout {
                visible: !win.backend.ready
                Layout.fillWidth: true
                spacing: u * 0.6
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(1, 1, 1, 0.1) }
                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: "white"
                    text: "Hi " + win.backend.userName + "! I run entirely on this laptop: what you ask stays private, and I work without internet. I need a one-time download first."
                }
                Repeater {
                    model: win.backend.models
                    QQC2.RadioButton {
                        required property var modelData
                        checked: win.backend.model === modelData.key
                        enabled: !win.backend.downloading
                        text: modelData.name + " (" + modelData.size + "): " + modelData.about
                        onClicked: win.backend.setModel(modelData.key)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    QQC2.Button {
                        visible: !win.backend.downloading
                        text: "Download"
                        icon.name: "download"
                        highlighted: true
                        onClicked: win.backend.download()
                    }
                    QQC2.ProgressBar {
                        visible: win.backend.downloading
                        Layout.fillWidth: true
                        from: 0
                        to: 1
                        value: win.backend.progress
                    }
                    QQC2.Button {
                        visible: win.backend.downloading
                        text: "Pause"
                        onClicked: win.backend.cancel()
                    }
                }
                QQC2.Label {
                    visible: win.backend.downloading
                    text: win.backend.progressText
                    opacity: 0.75
                    color: "white"
                }
            }

            // ---- talking needs a one-time download
            RowLayout {
                visible: win.voiceOffer && !win.backend.voiceReady && win.backend.ready
                Layout.fillWidth: true
                spacing: u * 0.6
                Kirigami.Icon { source: "audio-input-microphone"; color: "white"; isMask: true; Layout.preferredWidth: u * 1.4; Layout.preferredHeight: u * 1.4 }
                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: "white"
                    text: win.backend.voiceDownloading ? "Getting ready to listen… " + win.backend.voiceProgress
                          : "To talk to me, I need a one-time download (about 150 MB). After that it works offline, and what you say never leaves this PC."
                }
                QQC2.Button {
                    visible: !win.backend.voiceDownloading
                    text: "Download"
                    icon.name: "download"
                    highlighted: true
                    onClicked: win.backend.downloadVoice()
                }
                QQC2.BusyIndicator { visible: win.backend.voiceDownloading; running: visible; implicitWidth: u * 1.6; implicitHeight: u * 1.6 }
            }
            Connections {
                target: win.backend
                function onVoiceChanged() { if (win.voiceOffer && win.backend.voiceReady) { win.voiceOffer = false; win.backend.listen(); } }
            }

            // ---- ideas, before the first question
            Flow {
                visible: win.backend.ready && chat.count === 0
                Layout.fillWidth: true
                spacing: u * 0.4
                Repeater {
                    model: ["What can you do?", "Set a timer for 10 minutes", "Turn on dark mode", "How is my battery?",
                            "What is 18% of 3,450?", "Open the camera", "How long did I use the PC today?", "Remind me at 17:30 to call home"]
                    Rectangle {
                        required property string modelData
                        width: chipText.implicitWidth + u * 1.2
                        height: chipText.implicitHeight + u * 0.6
                        radius: height / 2
                        color: chipArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
                        QQC2.Label { id: chipText; anchors.centerIn: parent; text: modelData; color: "white"; font: Kirigami.Theme.smallFont }
                        MouseArea { id: chipArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.send(modelData) }
                    }
                }
            }

            // ---- the conversation
            ListView {
                id: list
                visible: chat.count > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, Screen.height * 0.55)
                clip: true
                spacing: u * 0.7
                model: chat
                QQC2.ScrollBar.vertical: QQC2.ScrollBar {}
                delegate: ColumnLayout {
                    required property string who
                    required property string text
                    required property string notes
                    required property int index
                    width: ListView.view.width - u * 0.5
                    spacing: u * 0.3

                    Rectangle {
                        Layout.alignment: who === "you" ? Qt.AlignRight : Qt.AlignLeft
                        Layout.maximumWidth: parent.width * 0.86
                        implicitWidth: bubble.implicitWidth + u * 1.4
                        implicitHeight: bubble.implicitHeight + u * 0.9
                        radius: u * 0.9
                        color: who === "you" ? win.accent : Qt.rgba(1, 1, 1, 0.09)
                        visible: text.length > 0 || who === "assistant"
                        QQC2.Label {
                            id: bubble
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, parent.Layout.maximumWidth - u * 1.4)
                            text: parent.parent.text.length ? parent.parent.text : (win.backend.busy && index === chat.count - 1 ? "…" : "")
                            textFormat: parent.parent.who === "you" ? Text.PlainText : Text.MarkdownText
                            wrapMode: Text.Wrap
                            color: "white"
                            onLinkActivated: (link) => Qt.openUrlExternally(link)
                        }
                    }
                    Repeater {
                        model: notes.length ? notes.split("\n") : []
                        Rectangle {
                            required property string modelData
                            Layout.alignment: Qt.AlignLeft
                            implicitWidth: noteRow.implicitWidth + u
                            implicitHeight: noteRow.implicitHeight + u * 0.4
                            radius: height / 2
                            color: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.25)
                            RowLayout {
                                id: noteRow
                                anchors.centerIn: parent
                                Kirigami.Icon { source: "checkmark"; Layout.preferredWidth: u * 0.8; Layout.preferredHeight: u * 0.8; color: "white"; isMask: true }
                                QQC2.Label { text: modelData; color: "white"; font: Kirigami.Theme.smallFont }
                            }
                        }
                    }
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: "Runs on this PC · private · works offline · Esc to close"
                font: Kirigami.Theme.smallFont
                opacity: 0.45
                color: "white"
            }
        }
    }

    // the assistant's mark: a violet orb that glows while it thinks
    component Orb: Item {
        id: orb
        property bool busy: false
        property real level: 0
        // listening: a ring that grows with your voice
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * (1.05 + orb.level * 0.5)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: "#f0abfc"
            opacity: orb.level > 0.02 ? 0.85 : 0
            Behavior on width { NumberAnimation { duration: 90 } }
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0; color: "#c4b5fd" }
                GradientStop { position: 0.55; color: "#8b5cf6" }
                GradientStop { position: 1; color: "#ec4899" }
            }
            RotationAnimator on rotation { from: 0; to: 360; duration: 2400; loops: Animation.Infinite; running: orb.busy }
        }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.42
            height: width
            radius: width / 2
            color: "white"
            opacity: 0.9
            SequentialAnimation on scale {
                running: orb.busy
                loops: Animation.Infinite
                NumberAnimation { to: 0.6; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 500; easing.type: Easing.InOutSine }
            }
        }
    }
}
