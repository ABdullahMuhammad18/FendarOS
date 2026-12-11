#!/usr/bin/env python3
"""A pretend Plasma session manager for tests: owns org.kde.Shutdown on the
session bus with Plasma's methods (logout, logoutAndShutdown, logoutAndReboot)
and signals (logoutCancelled, logoutComplete). What happens after a request is
read from the file named by $1 each time: "never" (apps never close),
"complete N" or "cancel N" (after N seconds).
"""
import sys

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

MODE_FILE = sys.argv[1]


class Shutdown(dbus.service.Object):
    def _after_request(self, name):
        try:
            mode = open(MODE_FILE).read().split()
        except OSError:
            mode = ["never"]
        print(f"{name} -> {' '.join(mode)}", flush=True)
        if mode and mode[0] in ("complete", "cancel"):
            secs = float(mode[1]) if len(mode) > 1 else 2
            sig = self.logoutComplete if mode[0] == "complete" else self.logoutCancelled
            GLib.timeout_add(int(secs * 1000), lambda: (sig(), False)[1])

    @dbus.service.method("org.kde.Shutdown")
    def logout(self):
        self._after_request("logout")

    @dbus.service.method("org.kde.Shutdown")
    def logoutAndShutdown(self):
        self._after_request("logoutAndShutdown")

    @dbus.service.method("org.kde.Shutdown")
    def logoutAndReboot(self):
        self._after_request("logoutAndReboot")

    @dbus.service.signal("org.kde.Shutdown")
    def logoutCancelled(self):
        print("signal logoutCancelled", flush=True)

    @dbus.service.signal("org.kde.Shutdown")
    def logoutComplete(self):
        print("signal logoutComplete", flush=True)


DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName("org.kde.Shutdown", bus)
Shutdown(bus, "/Shutdown")
GLib.MainLoop().run()
