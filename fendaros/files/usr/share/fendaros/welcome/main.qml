/*
    FendarOS Welcome: picture, look, face unlock, Windows apps, shortcuts.
    The backend (fendaros-welcome, Python) runs the actual commands.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtCore
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components as KirigamiComponents

Kirigami.ApplicationWindow {
    id: win

    required property var backend

    title: "Welcome"
    width: Kirigami.Units.gridUnit * 56
    height: Kirigami.Units.gridUnit * 37
    minimumWidth: Kirigami.Units.gridUnit * 46
    minimumHeight: Kirigami.Units.gridUnit * 32
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.None
    pageStack.initialPage: mainPage

    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property var pages: [
        { key: "welcome", title: "Welcome", icon: "go-home" },
        { key: "picture", title: "You", icon: "user-identity" },
        { key: "look", title: "Dark or light", icon: "preferences-desktop-theme-global" },
        { key: "face", title: "Face unlock", icon: "camera-web" },
        { key: "windows", title: "Windows apps", icon: "wine" },
        { key: "privacy", title: "Privacy & safety", icon: "security-high" },
        { key: "share", title: "Share & mirror", icon: "folder-network" },
        { key: "keys", title: "Shortcuts & touchpad", icon: "input-touchpad" },
        { key: "apps", title: "Apps & updates", icon: "system-software-update" },
        { key: "new", title: "What's new", icon: "emblem-favorite" },
        { key: "about", title: "About FendarOS", icon: "help-about" }
    ]
    property int current: Math.max(0, pages.findIndex(p => p.key === backend.startPage))

    function go(key) {
        current = Math.max(0, pages.findIndex(p => p.key === key));
    }

    Connections {
        target: win.backend
        function onMessage(text) {
            win.showPassiveNotification(text, "long");
        }
    }

    FileDialog {
        id: pictureDialog
        title: "Choose a picture"
        nameFilters: ["Pictures (*.png *.jpg *.jpeg *.webp *.bmp *.gif)"]
        currentFolder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
        onAccepted: win.backend.setAvatar(selectedFile.toString())
    }

    //BEGIN reusable pieces
    component PageTitle: ColumnLayout {
        property alias text: heading.text
        property alias subtitle: sub.text
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Heading {
            id: heading
            level: 1
            font.weight: Font.Bold
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
        QQC2.Label {
            id: sub
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            opacity: 0.8
            visible: text.length > 0
        }
    }

    component Card: Rectangle {
        default property alias content: inner.data
        property bool selected: false
        property alias hovered: hover.hovered
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + Kirigami.Units.largeSpacing * 4
        radius: 14
        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b,
                       hover.hovered ? 0.08 : 0.05)
        border.width: selected ? 2 : 1
        border.color: selected ? win.accent : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1)
        HoverHandler { id: hover }
        TapHandler { onTapped: parent.clicked() }
        ColumnLayout {
            id: inner
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing * 2
            spacing: Kirigami.Units.largeSpacing
        }
    }

    // An app or feature: icon, name, what it does, and a button.
    component ToolCard: Card {
        id: tool
        property string icon
        property string title
        property string text
        property string buttonText
        property string buttonIcon: "system-run"
        signal action()
        RowLayout {
            spacing: Kirigami.Units.largeSpacing
            Kirigami.Icon { source: tool.icon; fallback: "applications-other"; Layout.preferredWidth: 48; Layout.preferredHeight: 48; Layout.alignment: Qt.AlignTop }
            ColumnLayout {
                Layout.fillWidth: true
                QQC2.Label { text: tool.title; font.weight: Font.DemiBold }
                QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.8; text: tool.text }
                QQC2.Button {
                    visible: tool.buttonText.length > 0
                    text: tool.buttonText
                    icon.name: tool.buttonIcon
                    onClicked: tool.action()
                }
            }
        }
    }

    component Bullet: RowLayout {
        property alias text: label.text
        property string icon: "checkmark"
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing
        Kirigami.Icon {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            source: parent.icon
            color: win.accent
        }
        QQC2.Label {
            id: label
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
    }

    component KeyRow: RowLayout {
        property string keys
        property string action
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing
        Row {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            spacing: 4
            Repeater {
                model: keys.split("+")
                delegate: Rectangle {
                    required property string modelData
                    width: keyText.implicitWidth + 14
                    height: keyText.implicitHeight + 8
                    radius: 6
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1)
                    border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.18)
                    QQC2.Label {
                        id: keyText
                        anchors.centerIn: parent
                        text: modelData
                        font.weight: Font.DemiBold
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                    }
                }
            }
        }
        QQC2.Label {
            Layout.fillWidth: true
            text: action
            wrapMode: Text.Wrap
        }
    }

    // A tiny drawing of the desktop in the dark or light look.
    component LookPreview: Rectangle {
        property bool darkLook: true
        implicitHeight: Kirigami.Units.gridUnit * 9
        radius: 10
        clip: true
        gradient: Gradient {
            GradientStop { position: 0; color: darkLook ? "#2a1458" : "#e9ddff" }
            GradientStop { position: 1; color: darkLook ? "#0e0a1f" : "#f8f5ff" }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 10
            color: darkLook ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(1, 1, 1, 0.6)
        }
        Rectangle {
            x: parent.width * 0.16
            y: parent.height * 0.2
            width: parent.width * 0.6
            height: parent.height * 0.52
            radius: 7
            color: darkLook ? "#241d33" : "#ffffff"
            border.color: darkLook ? "#3a3150" : "#ddd6ee"
            Row {
                x: 7; y: 6; spacing: 4
                Repeater {
                    model: ["#ff5f57", "#febc2e", "#28c840"]
                    delegate: Rectangle { required property string modelData; width: 7; height: 7; radius: 3.5; color: modelData }
                }
            }
            Column {
                x: 10; y: 20; spacing: 5
                Repeater {
                    model: 4
                    delegate: Rectangle {
                        required property int index
                        width: (index % 2 ? 0.5 : 0.75) * parent.parent.width
                        height: 5; radius: 2.5
                        color: darkLook ? "#4a4062" : "#e4ddf2"
                    }
                }
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 7
            width: parent.width * 0.42
            height: 16
            radius: 8
            color: darkLook ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.75)
            Row {
                anchors.centerIn: parent
                spacing: 5
                Repeater {
                    model: ["#8b5cf6", "#38bdf8", "#f97316", "#22c55e", "#e11d48"]
                    delegate: Rectangle { required property string modelData; width: 9; height: 9; radius: 3; color: modelData }
                }
            }
        }
    }
    //END

    Kirigami.Page {
        id: mainPage
        padding: 0
        globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // ---- sidebar
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: Kirigami.Units.gridUnit * 13
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.04)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.margins: Kirigami.Units.largeSpacing
                        spacing: Kirigami.Units.largeSpacing
                        Kirigami.Icon {
                            source: "org.gnome.Tour"
                            fallback: "help-about"
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                        }
                        ColumnLayout {
                            spacing: 0
                            QQC2.Label { text: "FendarOS"; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.2 }
                            QQC2.Label { text: "Welcome"; opacity: 0.7; font: Kirigami.Theme.smallFont }
                        }
                    }

                    Repeater {
                        model: win.pages
                        delegate: QQC2.ItemDelegate {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            text: modelData.title
                            icon.name: modelData.icon
                            highlighted: win.current === index
                            onClicked: win.current = index
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }

            // ---- content
            QQC2.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth

                Item {
                    width: parent.width
                    implicitHeight: pageColumn.implicitHeight + Kirigami.Units.gridUnit * 3

                    StackLayout {
                        id: pageColumn
                        x: Kirigami.Units.gridUnit * 2
                        y: Kirigami.Units.gridUnit * 1.5
                        width: parent.width - Kirigami.Units.gridUnit * 4
                        currentIndex: win.current

                        //BEGIN welcome
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            Image {
                                source: "file:///usr/share/fendaros/logo.svg"
                                sourceSize: Qt.size(96, 96)
                                Layout.preferredWidth: 96
                                Layout.preferredHeight: 96
                                Layout.topMargin: Kirigami.Units.gridUnit
                            }
                            PageTitle {
                                text: "Welcome to FendarOS, " + win.backend.fullName.split(" ")[0]
                                subtitle: "A few quick things to make this PC yours. Each takes under a minute, and you can come back here any time: Start → Welcome."
                            }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: Kirigami.Units.largeSpacing
                                rowSpacing: Kirigami.Units.largeSpacing
                                Repeater {
                                    model: [
                                        { key: "picture", icon: "user-identity", title: "Add your picture", text: "Shown on the lock screen, the login screen and in Start." },
                                        { key: "look", icon: "preferences-desktop-theme-global", title: "Dark or light", text: "Pick the look you like. Both have the glass effect." },
                                        { key: "face", icon: "camera-web", title: "Face unlock", text: "Unlock by looking at your Windows Hello camera." },
                                        { key: "windows", icon: "wine", title: "Windows apps", text: "Run .exe programs, or Windows 11 in a sealed box." }
                                    ]
                                    delegate: Card {
                                        required property var modelData
                                        onClicked: win.go(modelData.key)
                                        RowLayout {
                                            spacing: Kirigami.Units.largeSpacing
                                            Kirigami.Icon { source: modelData.icon; Layout.preferredWidth: 40; Layout.preferredHeight: 40 }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                QQC2.Label { text: modelData.title; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                                QQC2.Label { text: modelData.text; wrapMode: Text.Wrap; opacity: 0.75; Layout.fillWidth: true; font: Kirigami.Theme.smallFont }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        //END

                        //BEGIN picture
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "You"
                                subtitle: "Your picture shows on the lock screen, on the login screen and in Start. Tell FendarOS your name and birthday, and it will greet you and celebrate with you."
                            }
                            RowLayout {
                                spacing: Kirigami.Units.gridUnit
                                KirigamiComponents.Avatar {
                                    Layout.preferredWidth: Kirigami.Units.gridUnit * 7
                                    Layout.preferredHeight: Kirigami.Units.gridUnit * 7
                                    source: win.backend.avatar
                                    name: win.backend.fullName
                                    cache: false
                                }
                                ColumnLayout {
                                    spacing: Kirigami.Units.smallSpacing
                                    Kirigami.Heading { level: 2; text: win.backend.fullName }
                                    QQC2.Label { text: win.backend.userName; opacity: 0.7 }
                                    RowLayout {
                                        Layout.topMargin: Kirigami.Units.largeSpacing
                                        QQC2.Button {
                                            text: "Choose a photo…"
                                            icon.name: "document-open"
                                            highlighted: true
                                            onClicked: pictureDialog.open()
                                        }
                                        QQC2.Button {
                                            text: "Account settings"
                                            icon.name: "system-users"
                                            onClicked: win.backend.settings("kcm_users")
                                        }
                                    }
                                }
                            }
                            Card {
                                id: youCard
                                readonly property var bday: win.backend.birthday
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: Kirigami.Units.largeSpacing
                                    rowSpacing: Kirigami.Units.largeSpacing
                                    QQC2.Label { text: "Your name" }
                                    QQC2.TextField {
                                        id: callMe
                                        Layout.fillWidth: true
                                        text: win.backend.callMe
                                        placeholderText: "What should FendarOS call you?"
                                    }
                                    QQC2.Label { text: "Your birthday" }
                                    RowLayout {
                                        QQC2.ComboBox {
                                            id: bdayDay
                                            model: ["Day"].concat(Array.from({ length: 31 }, (_, i) => String(i + 1)))
                                            currentIndex: youCard.bday[0]
                                        }
                                        QQC2.ComboBox {
                                            id: bdayMonth
                                            model: ["Month", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
                                            currentIndex: youCard.bday[1]
                                        }
                                        QQC2.TextField {
                                            id: bdayYear
                                            Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                                            placeholderText: "Year"
                                            text: youCard.bday[2] > 0 ? String(youCard.bday[2]) : ""
                                            inputMethodHints: Qt.ImhDigitsOnly
                                            validator: IntValidator { bottom: 1900; top: 2100 }
                                        }
                                    }
                                }
                                Bullet { icon: "view-calendar-birthday"; text: "On your birthday FendarOS celebrates with you when you sign in, and the lock screen wishes you a happy birthday. The year is optional." }
                                RowLayout {
                                    QQC2.Button {
                                        text: "Save"
                                        icon.name: "document-save"
                                        highlighted: true
                                        onClicked: win.backend.saveYou(callMe.text, bdayDay.currentIndex, bdayMonth.currentIndex, parseInt(bdayYear.text) || 0)
                                    }
                                    QQC2.Button {
                                        text: "Preview the celebration"
                                        icon.name: "view-calendar-birthday"
                                        onClicked: win.backend.previewBirthday()
                                    }
                                }
                            }
                            Kirigami.Heading { level: 3; text: "Or pick one of these pictures"; Layout.topMargin: Kirigami.Units.largeSpacing }
                            Flow {
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.largeSpacing
                                Repeater {
                                    model: win.backend.builtInAvatars
                                    delegate: KirigamiComponents.AvatarButton {
                                        required property string modelData
                                        width: Kirigami.Units.gridUnit * 4
                                        height: width
                                        source: modelData
                                        text: "Use this picture"
                                        onClicked: win.backend.setAvatar(modelData)
                                    }
                                }
                            }
                        }
                        //END

                        //BEGIN look
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "Dark or light"
                                subtitle: "Both looks have the glass top bar, the floating dock and the coloured window buttons. You can switch whenever you like."
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.gridUnit
                                Card {
                                    selected: win.backend.dark
                                    onClicked: win.backend.setDark(true)
                                    LookPreview { darkLook: true; Layout.fillWidth: true }
                                    QQC2.RadioButton { text: "Dark glass"; checked: win.backend.dark; onClicked: win.backend.setDark(true) }
                                }
                                Card {
                                    selected: !win.backend.dark
                                    onClicked: win.backend.setDark(false)
                                    LookPreview { darkLook: false; Layout.fillWidth: true }
                                    QQC2.RadioButton { text: "Light glass"; checked: !win.backend.dark; onClicked: win.backend.setDark(false) }
                                }
                            }
                            RowLayout {
                                QQC2.Button { text: "Wallpaper"; icon.name: "preferences-desktop-wallpaper"; onClicked: win.backend.settings("kcm_wallpaper") }
                                QQC2.Button { text: "More appearance settings"; icon.name: "preferences-desktop-theme-global"; onClicked: win.backend.settings("kcm_lookandfeel") }
                            }
                        }
                        //END

                        //BEGIN face unlock
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "Face unlock"
                                subtitle: "Like Windows Hello: look at the camera to unlock the screen, log in, or approve admin prompts."
                            }
                            Kirigami.Chip {
                                closable: false
                                checkable: false
                                icon.name: win.backend.faceStatus === "on" ? "emblem-checked" : "emblem-information"
                                text: win.backend.faceStatus === "on" ? "Face unlock is on"
                                    : (win.backend.faceStatus === "off" ? "Face unlock is off" : "Face unlock is not installed")
                            }
                            Card {
                                Bullet { text: "Works best with a Windows Hello (infrared) camera: it also works in the dark and a photo can't fool it." }
                                Bullet { text: "Your face data stays on this PC. Pictures of unlock attempts are never kept." }
                                Bullet { text: "Your password always keeps working too." }
                                Bullet { text: "The first set-up builds the face engine for your processor (5 to 15 minutes, needs internet)."; icon: "clock" }
                            }
                            RowLayout {
                                QQC2.Button {
                                    visible: win.backend.faceStatus !== "on"
                                    enabled: win.backend.faceStatus !== "missing"
                                    highlighted: true
                                    text: "Set up face unlock"
                                    icon.name: "camera-web"
                                    onClicked: win.backend.face("setup")
                                }
                                QQC2.Button {
                                    visible: win.backend.faceStatus === "on"
                                    text: "Learn my face again"
                                    icon.name: "list-add"
                                    onClicked: win.backend.face("add")
                                }
                                QQC2.Button {
                                    visible: win.backend.faceStatus === "on"
                                    text: "Turn off"
                                    icon.name: "process-stop"
                                    onClicked: win.backend.face("off")
                                }
                            }
                            QQC2.Label {
                                visible: win.backend.faceStatus === "missing"
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: "To add it, open Terminal and run:  sudo /usr/lib/fendaros/setup.sh"
                                opacity: 0.8
                            }
                        }
                        //END

                        //BEGIN windows apps
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "Windows apps"
                                subtitle: "Most Windows programs run on FendarOS. Pick the way that suits the app."
                            }
                            Card {
                                RowLayout {
                                    spacing: Kirigami.Units.largeSpacing
                                    Kirigami.Icon { source: "wine"; Layout.preferredWidth: 48; Layout.preferredHeight: 48 }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        QQC2.Label { text: "Just double-click it"; font.weight: Font.DemiBold }
                                        QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.8; text: "Any .exe or .msi file opens with Wine, which runs Windows programs directly. Good for small tools and installers." }
                                    }
                                }
                            }
                            Card {
                                RowLayout {
                                    spacing: Kirigami.Units.largeSpacing
                                    Kirigami.Icon { source: "com.usebottles.bottles"; fallback: "package-x-generic"; Layout.preferredWidth: 48; Layout.preferredHeight: 48 }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        QQC2.Label { text: "Bottles, for bigger apps and games"; font.weight: Font.DemiBold }
                                        QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.8; text: "Keeps each Windows app in its own sealed “bottle” with the right settings, so one app can't break another or touch the rest of the PC." }
                                        QQC2.Button {
                                            text: win.backend.bottlesInstalled ? "Open Bottles" : "Get Bottles"
                                            icon.name: win.backend.bottlesInstalled ? "system-run" : "download"
                                            onClicked: win.backend.open(win.backend.bottlesInstalled ? "flatpak run com.usebottles.bottles" : "appstream://com.usebottles.bottles")
                                        }
                                    }
                                }
                            }
                            Card {
                                visible: win.backend.vmInstalled
                                RowLayout {
                                    spacing: Kirigami.Units.largeSpacing
                                    Kirigami.Icon { source: "virt-manager"; fallback: "computer"; Layout.preferredWidth: 48; Layout.preferredHeight: 48 }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        QQC2.Label { text: "Full Windows 11 in a virtual machine"; font.weight: Font.DemiBold }
                                        QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.8; text: "For apps that need real Windows. It runs in a sealed box (TPM and Secure Boot included) and can't change FendarOS. In Virtual Machines: File → New Virtual Machine → pick the Windows ISO." }
                                        QQC2.Button { text: "Open Virtual Machines"; icon.name: "virt-manager"; onClicked: win.backend.open("virt-manager") }
                                    }
                                }
                            }
                        }
                        //END

                        //BEGIN privacy and safety
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "Privacy & safety"
                                subtitle: "FendarOS blocks everything coming in from the internet, keeps itself updated and protects apps from each other. These tools do the rest."
                            }
                            ToolCard {
                                icon: "org.keepassxc.KeePassXC"
                                title: "Passwords (KeePassXC)"
                                text: "An offline password manager: your vault is an encrypted file on this PC, never in someone's cloud. With its Firefox add-on (already installed) it spots sign-in forms and fills them in. First time: create a vault, then in Passwords → Settings → Browser Integration, tick Firefox."
                                buttonText: "Open Passwords"
                                onAction: win.backend.open("keepassxc")
                            }
                            ToolCard {
                                icon: "fr.romainvigier.MetadataCleaner"
                                title: "Metadata Cleaner"
                                text: "Photos and documents carry hidden details: where a photo was taken, the camera or phone, the author, editing history. Drop files in to remove them before you share."
                                buttonText: "Open Metadata Cleaner"
                                onAction: win.backend.open("metadata-cleaner")
                            }
                            ToolCard {
                                icon: "torbrowser"
                                title: "Tor Browser"
                                text: "Browse through the Tor network: websites can't see where you are, and your internet provider can't see which sites you visit. The first start downloads Tor Browser and checks its signature."
                                buttonText: "Open Tor Browser"
                                onAction: win.backend.open("torbrowser-launcher")
                            }
                            ToolCard {
                                icon: "com.protonvpn.www"
                                title: "VPN"
                                text: "Proton VPN is free, keeps no logs and shows no ads (one click to install). Have another VPN? Add its WireGuard or OpenVPN file in Settings → Wi-Fi & Internet → +."
                                buttonText: win.backend.flatpakInstalled("com.protonvpn.www") ? "Open Proton VPN" : "Get Proton VPN"
                                buttonIcon: win.backend.flatpakInstalled("com.protonvpn.www") ? "system-run" : "download"
                                onAction: win.backend.flatpakInstalled("com.protonvpn.www") ? win.backend.open("flatpak run com.protonvpn.www") : win.backend.installFlatpaks("com.protonvpn.www")
                            }
                            ToolCard {
                                icon: "onionshare"
                                title: "OnionShare"
                                text: "Send someone a file, or chat, privately over Tor, without any company in between."
                                buttonText: "Open OnionShare"
                                onAction: win.backend.open("onionshare")
                            }
                            ToolCard {
                                icon: "timeshift"
                                title: "System Restore"
                                text: "Snapshots of the system (not your files). Take one before big changes; if something breaks, go back to it."
                                buttonText: "Open System Restore"
                                onAction: win.backend.open("timeshift-launcher")
                            }
                        }
                        //END

                        //BEGIN share and mirror
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "Share & mirror"
                                subtitle: "Send files and show screens between this PC, phones and tablets on the same Wi-Fi."
                            }
                            ToolCard {
                                icon: "folder-network"
                                title: "Nearby Share"
                                text: "Android: use Quick Share on the phone, it's built in. iPhone, iPad and Mac: install the free LocalSend app on them; it works like AirDrop. (AirDrop itself only works between Apple devices.) Both open together from Control Center → Nearby Share."
                                buttonText: win.backend.flatpakInstalled("io.github.nozwock.Packet") ? "Open Nearby Share" : "Get Nearby Share"
                                buttonIcon: win.backend.flatpakInstalled("io.github.nozwock.Packet") ? "system-run" : "download"
                                onAction: win.backend.flatpakInstalled("io.github.nozwock.Packet") ? win.backend.open("/usr/local/bin/fendaros-nearby-share") : win.backend.installFlatpaks("io.github.nozwock.Packet org.localsend.localsend_app")
                            }
                            ToolCard {
                                icon: "video-display"
                                title: "Screen Mirroring from iPhone, iPad or Mac"
                                text: "Turn it on (or use Control Center → Mirroring), then on the iPhone: Control Center → Screen Mirroring → " + win.backend.hostName + ". Works like an Apple TV."
                                buttonText: "Turn on Screen Mirroring"
                                onAction: win.backend.open("/usr/local/bin/fendaros-mirroring on --notify")
                            }
                            ToolCard {
                                visible: win.backend.installed("scrcpy")
                                icon: "smartphone"
                                title: "Android Screen"
                                text: "See and control an Android phone on this PC. On the phone, turn on Developer options → USB debugging, plug it in with a cable, then open Android Screen."
                                buttonText: "Open Android Screen"
                                onAction: win.backend.open("scrcpy")
                            }
                            ToolCard {
                                icon: "org.gnome.NetworkDisplays"
                                title: "Cast to TV"
                                text: "Show this PC's screen on a TV or projector that supports Miracast or Chromecast."
                                buttonText: "Open Cast to TV"
                                onAction: win.backend.open("gnome-network-displays")
                            }
                            ToolCard {
                                icon: "kdeconnect"
                                title: "Phone Link"
                                text: "Pair your phone once (KDE Connect app on Android or iPhone) to share the clipboard and files, see notifications and send texts from the PC."
                                buttonText: "Open Phone Link"
                                onAction: win.backend.open("kdeconnect-app")
                            }
                        }
                        //END

                        //BEGIN shortcuts and touchpad
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "Shortcuts & touchpad"
                                subtitle: "The keys you know from Windows, and the touchpad gestures you know from a MacBook. (Win is the Windows key.)"
                            }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: Kirigami.Units.gridUnit
                                rowSpacing: Kirigami.Units.gridUnit
                                Card {
                                    Layout.alignment: Qt.AlignTop
                                    Kirigami.Heading { level: 3; text: "Keyboard" }
                                    KeyRow { keys: "Win"; action: "Start" }
                                    KeyRow { keys: "Win+A"; action: "All apps" }
                                    KeyRow { keys: "Win+S"; action: "Search (also Win+R)" }
                                    KeyRow { keys: "Win+E"; action: "Files" }
                                    KeyRow { keys: "Win+I"; action: "Settings" }
                                    KeyRow { keys: "Win+Tab"; action: "All windows" }
                                    KeyRow { keys: "Win+D"; action: "Show the desktop" }
                                    KeyRow { keys: "Win+L"; action: "Lock" }
                                    KeyRow { keys: "Win+↑"; action: "Maximise (Win+↓ minimise)" }
                                    KeyRow { keys: "Win+←"; action: "Snap left (Win+→ right)" }
                                    KeyRow { keys: "Win+Shift+S"; action: "Screenshot of an area" }
                                    KeyRow { keys: "Win+V"; action: "Clipboard history" }
                                    KeyRow { keys: "Win+."; action: "Emoji" }
                                    KeyRow { keys: "Ctrl+Shift+Esc"; action: "System Monitor" }
                                    KeyRow { keys: "Alt+Tab"; action: "Switch windows" }
                                    QQC2.Button { text: "All shortcuts"; icon.name: "input-keyboard"; onClicked: win.backend.settings("kcm_keys") }
                                }
                                Card {
                                    Layout.alignment: Qt.AlignTop
                                    Kirigami.Heading { level: 3; text: "Touchpad" }
                                    Bullet { icon: "input-touchpad"; text: "Tap to click. Click with two fingers for a right click." }
                                    Bullet { icon: "input-touchpad"; text: "Two fingers scroll, and the page follows your fingers." }
                                    Bullet { icon: "input-touchpad"; text: "Three fingers up: all windows. Down: this app's windows." }
                                    Bullet { icon: "input-touchpad"; text: "Three or four fingers left / right: switch desktop." }
                                    Bullet { icon: "input-touchpad"; text: "Four fingers up: Overview, following your fingers." }
                                    Bullet { icon: "input-touchpad"; text: "Pinch in with four fingers: Start. Spread them: the desktop." }
                                    Bullet { icon: "input-touchpad"; text: "In the web browser: two fingers left / right to go back and forward, pinch to zoom." }
                                    QQC2.Button { text: "Touchpad settings"; icon.name: "input-touchpad"; onClicked: win.backend.settings("kcm_touchpad") }
                                }
                            }
                        }
                        //END

                        //BEGIN apps and updates
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "Apps & updates"
                                subtitle: "Get apps from the App Store. Security updates install by themselves; everything else waits for you."
                            }
                            Card {
                                Bullet { icon: "plasmadiscover"; text: "App Store: thousands of apps, including Flatpak apps that run in their own sandbox." }
                                Bullet { icon: "security-high"; text: "The firewall is on, AppArmor guards apps, and security updates install automatically." }
                                Bullet { icon: "drive-harddisk"; text: "Firmware updates for your PC also come through the App Store." }
                                RowLayout {
                                    QQC2.Button { text: "Open App Store"; icon.name: "plasmadiscover"; highlighted: true; onClicked: win.backend.open("plasma-discover") }
                                    QQC2.Button { text: "Check for updates"; icon.name: "system-software-update"; onClicked: win.backend.open("plasma-discover --mode update") }
                                }
                            }
                        }
                        //END

                        //BEGIN what's new
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "What's new"
                                subtitle: win.backend.build ? "In FendarOS " + win.backend.version + " build " + win.backend.build + ", the newest update." : "In the newest FendarOS update."
                            }
                            Card {
                                Repeater {
                                    model: win.backend.whatsNew
                                    Bullet {
                                        required property var modelData
                                        icon: modelData.icon
                                        text: "<b>" + modelData.title + "</b><br>" + modelData.text
                                    }
                                }
                                QQC2.Label {
                                    visible: win.backend.whatsNew.length === 0
                                    text: "Nothing to show yet."
                                }
                            }
                            RowLayout {
                                QQC2.Button { text: "Check for updates"; icon.name: "system-software-update"; onClicked: win.backend.open("plasma-discover --mode update") }
                            }
                        }
                        //END

                        //BEGIN about
                        ColumnLayout {
                            spacing: Kirigami.Units.gridUnit
                            PageTitle {
                                text: "FendarOS " + win.backend.version
                                subtitle: "Based on Debian 13, with the KDE Plasma 6 desktop."
                            }
                            Card {
                                Bullet { text: "Glass desktop with a floating dock, coloured window buttons and smooth animations." }
                                Bullet { text: "Windows apps with Wine and Bottles; Windows 11 or any OS in a virtual machine." }
                                Bullet { text: "Face unlock, firewall, AppArmor and automatic security updates." }
                                Bullet { text: "Light on your PC: compressed memory, quick animations, light file indexing." }
                            }
                            RowLayout {
                                QQC2.Button { text: "fendaro.online"; icon.name: "internet-web-browser"; onClicked: win.backend.open("https://fendaro.online/") }
                                QQC2.Button { text: "About this PC"; icon.name: "computer"; onClicked: win.backend.open("kinfocenter kcm_about-distro") }
                            }
                        }
                        //END
                    }
                }
            }
        }
    }
}
