// FendarOS splash: shown between the login screen and the desktop. Normally
// no second boot screen, just the wallpaper, so signing in looks like the
// desktop appearing straight away (Plasma fades it into the desktop when
// ready). When an account signs in automatically (no login screen), it shows
// "Welcome to FendarOS" in the start-up screen's look instead, drawn by
// fendaros-boot-screens in the system language.
// Plain QtQuick only, so it works with any Plasma 6 release.
import QtQuick

Rectangle {
    id: root

    // Set by ksplashqml as the session starts (1 … 6); not shown.
    property int stage: 0

    readonly property bool dark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark
    readonly property bool welcome: welcomeWords.status === Image.Ready

    color: "#07060f"

    Image {
        anchors.fill: parent
        visible: !root.welcome
        // links to the FendarOS wallpaper (/usr/share/wallpapers/FendarOS)
        source: root.dark ? "images/wallpaper-dark.jpg" : "images/wallpaper-light.jpg"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    // present only while auto-login is on (fendaros-boot-screens sync)
    Image { id: welcomeWords; visible: false; source: "file:///var/lib/fendaros/boot/welcome.png" }
    Image { id: stillMarker; visible: false; source: "file:///var/lib/fendaros/boot/reduced-motion.png" }

    Loader {
        anchors.fill: parent
        active: root.welcome
        source: "file:///usr/share/fendaros/boot/qml/BootColumn.qml"
        onLoaded: {
            item.kind = "welcome";
            item.textImage = welcomeWords.source;
            item.still = stillMarker.status === Image.Ready;
        }
    }
}
