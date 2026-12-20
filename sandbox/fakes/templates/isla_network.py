# isla-sandbox NetworkManager: dbusmock's template with a Wi-Fi device whose access points accept one PSK, a wired device with a cable, and activations that take a moment and fail like NetworkManager's.
#
# Loaded by `isla-sandbox start --with-system-fakes` (python3 -m dbusmock
# --system -t this file) and driven by `isla-sandbox fake wifi|wired ...`
# through the Mock methods below. The stock template answers at once and
# never fails; the nm_* modules beside this file make it behave like the
# daemon: activations (nm_activation), saved profiles and their secrets
# (nm_settings), the wired device and the IPv4 configs (nm_wired). Setting
# WirelessEnabled false makes wlan0 UNAVAILABLE and empties the scan; true
# brings both back and reconnects.
import os
import sys
import time

import dbus
import dbusmock
from dbusmock.templates import networkmanager as nm
from dbusmock.templates.networkmanager import *  # noqa: F403 (the stock Mock methods and bus names)
from gi.repository import GLib

# The nm_* modules sit in nm/, next to this file, which dbusmock loads by path.
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "nm"))
import nm_activation  # noqa: E402
import nm_settings  # noqa: E402
import nm_wired  # noqa: E402
from nm_methods import IslaAddNetwork, IslaRemoveNetwork, IslaSetStrength, IslaState, IslaWired  # noqa: E402,F401 (the Mock methods)
from nm_objects import DEVICE, find_connection, update  # noqa: E402
from nm_radio import set_property  # noqa: E402

SCAN_MS = 300

# ssid, strength, psk ("" is open), known (a saved connection, connected at start)
SEED = [
    ("Isla Home", 82, "islandlife", True),
    ("Cafe Aurora", 64, "", False),
    ("Neighbor 5G", 35, "letmein123", False),
]


def load(mock, parameters):
    nm.load(mock, parameters)
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    manager.AddMethod(nm.MANAGER_IFACE, "GetAllDevices", "", "ao", lambda _self: nm_devices())
    manager.isla_psks = {}
    manager.isla_radio_off = {}
    manager.isla_unreachable = set()
    nm_activation.install(manager)
    manager.AddMethod(dbus.PROPERTIES_IFACE, "Set", "ssv", "", set_property)
    store = dbusmock.get_object(nm.SETTINGS_OBJ)
    store.AddMethod(nm.SETTINGS_IFACE, "AddConnection", "a{sa{sv}}", "o", nm_settings.add_connection)
    store.AddMethod(nm.SETTINGS_IFACE, "AddConnectionUnsaved", "a{sa{sv}}", "o", nm_settings.add_connection)
    # What nmcli and Quickshell read besides the stock properties: the
    # radio, the connectivity check, the device's flags, the AP in use.
    manager.AddProperties(
        nm.MANAGER_IFACE,
        {
            "RadioFlags": dbus.UInt32(1),
            "ConnectivityCheckAvailable": dbus.Boolean(True),
            "ConnectivityCheckEnabled": dbus.Boolean(True),
        },
    )
    mock.AddWiFiDevice("wlan0", "wlan0", nm.DeviceState.DISCONNECTED)
    device = dbusmock.get_object(DEVICE)
    device.AddProperties(
        nm.DEVICE_IFACE,
        {
            "HwAddress": dbus.String("11:22:33:44:55:66"),
            "Autoconnect": dbus.Boolean(True),
            "InterfaceFlags": dbus.UInt32(0x10003),  # UP | LOWER_UP | CARRIER
        },
    )
    nm_wired.add_ip_props(device, nm_wired.add_ip4(mock, 1, "192.168.15.42", "192.168.15.1"))
    device.AddProperty(nm.WIRELESS_DEVICE_IFACE, "ActiveAccessPoint", dbus.ObjectPath("/"))
    device.AddProperty(nm.WIRELESS_DEVICE_IFACE, "LastScan", dbus.Int64(boot_ms()))
    device.AddMethod(nm.DEVICE_IFACE, "Disconnect", "", "", nm_activation.disconnect)
    device.AddMethod(nm.WIRELESS_DEVICE_IFACE, "RequestScan", "a{sv}", "", request_scan)
    # nmcli registers a secret agent before it connects; secrets come in the
    # call here, so the agent is never asked.
    mock.AddObject(
        "/org/freedesktop/NetworkManager/AgentManager",
        "org.freedesktop.NetworkManager.AgentManager",
        {},
        [("Register", "s", "", ""), ("RegisterWithCapabilities", "su", "", ""), ("Unregister", "", "", "")],
    )
    manager.UpdateProperties(nm.MANAGER_IFACE, {"State": dbus.UInt32(nm.NMState.NM_STATE_DISCONNECTED)})
    nm_wired.add_wired(mock, manager)
    for ssid, strength, psk, known in SEED:
        mock.IslaAddNetwork(ssid, strength, psk, known, "")
        if known:
            manager.isla_activate(find_connection(ssid), DEVICE)


def boot_ms():
    return int(time.clock_gettime(time.CLOCK_BOOTTIME) * 1000)


def request_scan(device, _options):
    """A scan that finds what is already there, done SCAN_MS later (nmcli waits for LastScan)."""
    GLib.timeout_add(SCAN_MS, lambda: update(device, nm.WIRELESS_DEVICE_IFACE, {"LastScan": dbus.Int64(boot_ms())}))


def nm_devices():
    return [dbus.ObjectPath(p) for p in dbusmock.get_objects() if "/Devices/" in p]
