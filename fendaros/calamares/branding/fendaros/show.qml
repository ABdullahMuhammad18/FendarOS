/* FendarOS installer slideshow (Calamares slideshow API 2). */
import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: presentation

    function onActivate() { presentation.currentSlide = 0; }
    function onLeave() { }

    Timer {
        interval: 9000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Rectangle {
        anchors.fill: parent
        z: -1
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#070a1d" }
            GradientStop { position: 1.0; color: "#101a4a" }
        }
    }

    Slide {
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.86
            spacing: 18
            Image { source: "logo.png"; width: 96; height: 96; anchors.horizontalCenter: parent.horizontalCenter; smooth: true; mipmap: true }
            Text { text: qsTr("Welcome to FendarOS"); color: "#ffffff"; font.pixelSize: 30; font.weight: Font.DemiBold; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
            Text { text: qsTr("A glass-smooth desktop on a rock-solid Debian 13 base. The rest installs by itself in a few minutes."); color: "#c8d4ff"; font.pixelSize: 17; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.25 }
        }
    }

    Slide {
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.86
            spacing: 18
            Text { text: qsTr("Bring your Windows apps"); color: "#ffffff"; font.pixelSize: 30; font.weight: Font.DemiBold; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
            Text { text: qsTr("Double-click an .exe or .msi file to run it with Wine, or use Bottles to keep each app in its own sealed space. Many programs and games work; some, like the newest Adobe or Microsoft Office versions, don't."); color: "#c8d4ff"; font.pixelSize: 17; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.25 }
        }
    }

    Slide {
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.86
            spacing: 18
            Text { text: qsTr("Look at the screen to unlock"); color: "#ffffff"; font.pixelSize: 30; font.weight: Font.DemiBold; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
            Text { text: qsTr("With a Windows Hello camera, face unlock signs you in, unlocks the screen and approves admin prompts. Set it up later in FendarOS Welcome."); color: "#c8d4ff"; font.pixelSize: 17; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.25 }
        }
    }

    Slide {
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.86
            spacing: 18
            Text { text: qsTr("Safe by default"); color: "#ffffff"; font.pixelSize: 30; font.weight: Font.DemiBold; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
            Text { text: qsTr("Firewall on, AppArmor, automatic security updates, and sealed virtual machines for Windows 11 or any other system, so whatever you try inside them stays away from FendarOS."); color: "#c8d4ff"; font.pixelSize: 17; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.25 }
        }
    }
}
