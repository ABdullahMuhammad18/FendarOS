#!/usr/bin/env python3
"""A pretend music player for screenshots: it tells the desktop (over MPRIS, the
standard media-player interface) that a song is playing, so Control Center's
Now Playing part shows. It plays nothing. Runs until killed."""
import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

ROOT = "org.mpris.MediaPlayer2"
PLAYER = "org.mpris.MediaPlayer2.Player"
PROPS = {
    ROOT: {"Identity": "Music", "DesktopEntry": "org.kde.elisa", "CanQuit": False, "CanRaise": False,
           "HasTrackList": False, "SupportedUriSchemes": dbus.Array([], "s"), "SupportedMimeTypes": dbus.Array([], "s")},
    PLAYER: {"PlaybackStatus": "Playing", "LoopStatus": "None", "Rate": 1.0, "Shuffle": False, "Volume": 1.0,
             "Position": dbus.Int64(42_000_000), "MinimumRate": 1.0, "MaximumRate": 1.0,
             "CanGoNext": True, "CanGoPrevious": True, "CanPlay": True, "CanPause": True, "CanSeek": False, "CanControl": True,
             "Metadata": dbus.Dictionary({"mpris:trackid": dbus.ObjectPath("/org/fendaros/track/1"),
                                          "mpris:length": dbus.Int64(215_000_000),
                                          "xesam:title": "Midnight Drive",
                                          "xesam:artist": dbus.Array(["FendarOS Sessions"], "s"),
                                          "xesam:album": "Night Lines"}, "sv")},
}


class Player(dbus.service.Object):
    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ss", out_signature="v")
    def Get(self, iface, prop):
        return PROPS[iface][prop]

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="s", out_signature="a{sv}")
    def GetAll(self, iface):
        return PROPS.get(iface, {})

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ssv")
    def Set(self, iface, prop, value):
        pass

    @dbus.service.signal(dbus.PROPERTIES_IFACE, signature="sa{sv}as")
    def PropertiesChanged(self, iface, changed, invalidated):
        pass

    @dbus.service.method(PLAYER)
    def PlayPause(self):
        pass

    @dbus.service.method(PLAYER)
    def Next(self):
        pass

    @dbus.service.method(PLAYER)
    def Previous(self):
        pass


DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName("org.mpris.MediaPlayer2.fendarospreview", bus)
Player(bus, "/org/mpris/MediaPlayer2")
GLib.MainLoop().run()
