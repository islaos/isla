#!/usr/bin/env python3
# Puts N fake tray apps (StatusNotifierItems) on the sandbox's session bus, so the panel's tray row can be tested past its width.
#
# Usage: PY=$(nix build --no-link --print-out-paths --impure --expr \
#          'let p = (builtins.getFlake (toString ./.)).inputs.nixpkgs.legacyPackages.x86_64-linux;
#           in p.python3.withPackages (ps: [ ps.dbus-python ps.pygobject3 ])')
#        isla-sandbox -s DIR run $PY/bin/python3 tools/tray/fake_tray.py [N]
#   N (default 9) items "Fake 1".."Fake N", each on its own bus connection with a stock
#   icon name, registered with the StatusNotifierWatcher Quickshell runs. They stay
#   until the process is killed (the sandbox's stop kills it).
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

ITEM = "org.kde.StatusNotifierItem"
ICONS = [
    "folder",
    "user-home",
    "network-wired",
    "audio-volume-high",
    "battery",
    "weather-clear",
    "mail-unread",
    "printer",
    "camera-web",
    "input-keyboard",
    "bluetooth",
]


class Item(dbus.service.Object):
    def __init__(self, bus, n):
        super().__init__(bus, "/StatusNotifierItem")
        self.props = {
            "Category": "ApplicationStatus",
            "Id": f"fake-tray-{n}",
            "Title": f"Fake {n}",
            "Status": "Active",
            "IconName": ICONS[(n - 1) % len(ICONS)],
            "ItemIsMenu": False,
        }

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ss", out_signature="v")
    def Get(self, iface, name):
        return self.props.get(name, "")

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="s", out_signature="a{sv}")
    def GetAll(self, iface):
        return self.props

    @dbus.service.method(ITEM, in_signature="ii")
    def Activate(self, x, y):
        print(f"{self.props['Title']} activated", flush=True)

    @dbus.service.method(ITEM, in_signature="ii")
    def SecondaryActivate(self, x, y):
        pass


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 9
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    items = []
    for n in range(1, count + 1):
        bus = dbus.bus.BusConnection(dbus.bus.BUS_SESSION)
        items.append(Item(bus, n))
        watcher = bus.get_object("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher")
        watcher.RegisterStatusNotifierItem(bus.get_unique_name(), dbus_interface="org.kde.StatusNotifierWatcher")
    print(f"{count} fake tray items", flush=True)
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
