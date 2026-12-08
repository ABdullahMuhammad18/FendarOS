/*
    FendarOS touchpad gestures, added to Plasma's own (which follow your fingers):

      Plasma:  swipe up with 4 fingers ........ all windows (Overview)
               swipe down with 4 fingers ...... all desktops (Grid)
               swipe left/right, 3 or 4 fingers  switch desktop
      FendarOS: swipe up with 3 fingers ....... all windows (like Mission Control)
               swipe down with 3 fingers ...... windows of the current app (App Exposé)
               pinch in with 4 fingers ........ app menu (like Launchpad)
               spread 4 fingers apart ......... show the desktop

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.kde.kwin

Item {
    id: root

    function shortcut(component, name) {
        call.path = "/component/" + component;
        call.arguments = [name];
        call.call();
    }

    DBusCall {
        id: call
        service: "org.kde.kglobalaccel"
        path: "/component/kwin"
        dbusInterface: "org.kde.kglobalaccel.Component"
        method: "invokeShortcut"
    }

    SwipeGestureHandler {
        direction: SwipeGestureHandler.Direction.Up
        fingerCount: 3
        deviceType: SwipeGestureHandler.Device.Touchpad
        onActivated: root.shortcut("kwin", "Overview")
    }
    SwipeGestureHandler {
        direction: SwipeGestureHandler.Direction.Down
        fingerCount: 3
        deviceType: SwipeGestureHandler.Device.Touchpad
        onActivated: root.shortcut("kwin", "ExposeClass")
    }
    PinchGestureHandler {
        direction: PinchGestureHandler.Direction.Contracting
        fingerCount: 4
        onActivated: root.shortcut("plasmashell", "activate application launcher")
    }
    PinchGestureHandler {
        direction: PinchGestureHandler.Direction.Expanding
        fingerCount: 4
        onActivated: root.shortcut("kwin", "Show Desktop")
    }
}
