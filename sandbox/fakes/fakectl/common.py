# Shared by the `fake` areas: the services' bus names and paths, the private buses, and printing.
import json
import os
import sys

import dbus

MOCK = "org.freedesktop.DBus.Mock"
PROPS = "org.freedesktop.DBus.Properties"
NM = ("org.freedesktop.NetworkManager", "/org/freedesktop")
BLUEZ = ("org.bluez", "/")
PPD = ("org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles")
LOGIND = ("org.freedesktop.login1", "/org/freedesktop/login1")
POLKIT = ("org.freedesktop.PolicyKit1", "/org/freedesktop/PolicyKit1/Authority")
NAMES = [NM[0], BLUEZ[0], PPD[0], LOGIND[0], POLKIT[0], "org.freedesktop.UPower"]
GAMEMODE = ("com.feralinteractive.GameMode", "/com/feralinteractive/GameMode")


def session_bus():
    if "/tmp/isla-" not in os.environ.get("DBUS_SESSION_BUS_ADDRESS", ""):
        sys.exit("fake: no sandbox session bus")
    return dbus.SessionBus()


def mock(bus, where):
    return dbus.Interface(bus.get_object(*where), MOCK)


def on_off(value):
    if value not in ("on", "off"):
        sys.exit("fake: expected on or off")
    return value == "on"


def print_json(text):
    data = json.loads(text)
    for item in data if isinstance(data, list) else [data]:
        print(json.dumps(item, ensure_ascii=False))
