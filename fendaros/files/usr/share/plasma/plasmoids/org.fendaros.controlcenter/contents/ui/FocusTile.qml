// Focus: Do Not Disturb (no notification pop-ups or sounds until turned off).
import QtQuick
import QtQuick.Layouts
import org.kde.notificationmanager as NotificationManager

Module {
    id: focus

    NotificationManager.Settings {
        id: settings
        live: true
    }

    readonly property bool on: {
        const until = settings.notificationsInhibitedUntil;
        const timed = until && !isNaN(until.getTime()) && Date.now() < until.getTime();
        return timed || settings.notificationsInhibitedByApplication;
    }

    function toggle() {
        if (on) {
            settings.notificationsInhibitedUntil = undefined;
            settings.revokeApplicationInhibitions();
            settings.screensMirrored = false;
        } else {
            // "In a year" means "until turned off", as in Plasma's own switch.
            const d = new Date();
            d.setFullYear(d.getFullYear() + 1);
            settings.notificationsInhibitedUntil = d;
        }
        settings.save();
    }

    ToggleRow {
        title: "Focus"
        subtitle: focus.on ? "Do Not Disturb" : "Off"
        iconName: "weather-clear-night-symbolic"
        fallbackIcon: "notifications-disabled"
        checked: focus.on
        onToggled: focus.toggle()
        onDetails: focus.toggle()
    }
}
