// FendarOS splash: shown between the login screen and the desktop. No second
// boot screen: just the wallpaper, so signing in looks like the desktop
// appearing straight away (Plasma fades it into the desktop when ready).
// Plain QtQuick only, so it works with any Plasma 6 release.
import QtQuick

Rectangle {
    id: root

    // Set by ksplashqml as the session starts (1 … 6); not shown.
    property int stage: 0

    readonly property bool dark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark

    color: "#07060f"

    Image {
        anchors.fill: parent
        // links to the FendarOS wallpaper (/usr/share/wallpapers/FendarOS)
        source: root.dark ? "images/wallpaper-dark.jpg" : "images/wallpaper-light.jpg"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }
}
