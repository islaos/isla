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
import hashlib
import json
import os
import sys
import time

import dbus
import dbusmock
from dbusmock import MOCK_IFACE, mockobject
from dbusmock.templates import networkmanager as nm
from dbusmock.templates.networkmanager import *  # noqa: F403 (the stock Mock methods and bus names)
from gi.repository import GLib

# The nm_* modules sit next to this file, which dbusmock loads by path.
sys.path.insert(0, os.path.dirname(__file__))
import nm_activation  # noqa: E402
import nm_settings  # noqa: E402
import nm_wired  # noqa: E402
from nm_objects import DEVICE, end_active, find_ap, find_connection, key, refresh_global, set_device, update  # noqa: E402

WPA2_PSK = 0x188  # KEY_MGMT_PSK | PAIR_CCMP | GROUP_CCMP, what a WPA2 personal AP advertises
WPA2_EAP = 0x288  # KEY_MGMT_802_1X | PAIR_CCMP | GROUP_CCMP, a WPA2 enterprise AP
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


def set_property(manager, interface, name, value):
    """Properties.Set: WirelessEnabled as NetworkManager takes it, anything else as dbusmock does."""
    if interface != nm.MANAGER_IFACE or name != "WirelessEnabled":
        mockobject.DBusMockObject.Set(manager, interface, name, value)
        return
    if bool(value) == bool(manager.Get(nm.MANAGER_IFACE, "WirelessEnabled")):
        return
    update(manager, nm.MANAGER_IFACE, {"WirelessEnabled": dbus.Boolean(value)})
    if value:
        radio_on(manager)
    else:
        radio_off(manager)


def radio_off(manager):
    """Wi-Fi off: the device goes UNAVAILABLE, its connection drops, its access points go (kept for radio_on)."""
    device = dbusmock.get_object(DEVICE)
    active = str(device.Get(nm.DEVICE_IFACE, "ActiveConnection"))
    current = str(dbusmock.get_object(active).Get(nm.ACTIVE_CONNECTION_IFACE, "SpecificObject")) if active != "/" else ""
    end_active(manager, DEVICE, nm_activation.REASON_USER_DISCONNECTED)
    set_device(DEVICE, nm.DeviceState.UNAVAILABLE, 0)
    refresh_global(manager)
    manager.isla_radio_off = {}
    for ap_path in list(device.access_points):
        ap = dbusmock.get_object(ap_path)
        ssid = bytes(ap.Get(nm.ACCESS_POINT_IFACE, "Ssid")).decode()
        strength = int(ap.Get(nm.ACCESS_POINT_IFACE, "Strength"))
        manager.isla_radio_off[ssid] = (strength, manager.isla_psks.get(ssid, ""), False, ap_path == current)
        manager.RemoveAccessPoint(DEVICE, ap_path)


def radio_on(manager):
    """Wi-Fi on: the access points come back and the device reconnects the network it had, else the strongest known one.

    isla_radio_off maps each hidden SSID to (strength, psk, save, was
    connected); the device has no access points while the radio is off, so
    adding them back cannot collide."""
    hidden, manager.isla_radio_off = manager.isla_radio_off, {}
    set_device(DEVICE, nm.DeviceState.DISCONNECTED, 0)
    for ssid, (strength, psk, save, _was) in hidden.items():
        add_network(manager, ssid, strength, psk, save, "eap" if psk is None else "")
    known = sorted((not n[3], -n[0], ssid) for ssid, n in hidden.items() if find_connection(ssid))
    if known:
        manager.isla_activate(find_connection(known[0][2]), DEVICE)


def add_network(manager, ssid, strength, psk, save, kind):
    """An access point: 5 GHz, its top rate from its signal (866 Mb/s strong, 540 weaker). kind "eap" is
    WPA2 enterprise (no PSK takes it; psk None); "unreachable" goes out of range as it is joined."""
    hw = ":".join(f"{b:02X}" for b in hashlib.md5(ssid.encode()).digest()[:6])
    psk = None if kind == "eap" else psk
    rsn = WPA2_EAP if kind == "eap" else WPA2_PSK if psk else 0
    rate = 866700 if strength >= 70 else 540000
    path = manager.AddAccessPoint(DEVICE, "ap_" + key(ssid), ssid, hw, 2, 5180, rate, dbus.Byte(strength), rsn)
    if rsn:
        dbusmock.get_object(path).UpdateProperties(nm.ACCESS_POINT_IFACE, {"WpaFlags": dbus.UInt32(0), "RsnFlags": dbus.UInt32(rsn)})
    if kind == "unreachable":
        manager.isla_unreachable.add(ssid)
    manager.isla_psks[ssid] = psk
    if save and not find_connection(ssid):
        nm_settings.save(manager, nm_settings.wifi_settings(ssid, psk))
    return path


@dbus.service.method(MOCK_IFACE, in_signature="sysbs", out_signature="s")
def IslaAddNetwork(self, ssid, strength, psk, known, kind):
    """An access point on wlan0: open when psk is empty, else WPA2 accepting only psk; known saves it;
    kind "eap" (enterprise) or "unreachable" (fails with SSID_NOT_FOUND).

    With the radio off it waits, out of the scan, for the radio to come on; returns "" then."""
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    if find_ap(ssid) != "/" or ssid in manager.isla_radio_off:
        raise dbus.exceptions.DBusException(f"{ssid} already exists", name=MOCK_IFACE + ".Exists")
    if nm_activation.radio_is_off(manager):
        manager.isla_radio_off[ssid] = (int(strength), None if kind == "eap" else psk, bool(known), False)
        return ""
    return add_network(manager, ssid, int(strength), psk, known, str(kind))


@dbus.service.method(MOCK_IFACE, in_signature="sy", out_signature="")
def IslaSetStrength(self, ssid, strength):
    """The access point's signal moves, as a rescan would report it."""
    ap_path = find_ap(ssid)
    if ap_path == "/":
        raise dbus.exceptions.DBusException(f"no network {ssid}", name=MOCK_IFACE + ".NotFound")
    update(dbusmock.get_object(ap_path), nm.ACCESS_POINT_IFACE, {"Strength": dbus.Byte(strength)})


@dbus.service.method(MOCK_IFACE, in_signature="s", out_signature="")
def IslaRemoveNetwork(self, ssid):
    """Takes the access point out of range; its saved connection stays, as NetworkManager keeps it."""
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    if manager.isla_radio_off.pop(ssid, None):
        return
    ap_path = find_ap(ssid)
    if ap_path == "/":
        raise dbus.exceptions.DBusException(f"no network {ssid}", name=MOCK_IFACE + ".NotFound")
    active = str(dbusmock.get_object(DEVICE).Get(nm.DEVICE_IFACE, "ActiveConnection"))
    if active != "/" and str(dbusmock.get_object(active).Get(nm.ACTIVE_CONNECTION_IFACE, "SpecificObject")) == ap_path:
        end_active(manager, DEVICE, nm_activation.REASON_DEVICE_DISCONNECTED)
        set_device(DEVICE, nm.DeviceState.DISCONNECTED, nm_activation.REASON_SSID_NOT_FOUND)
        refresh_global(manager)
    self.RemoveAccessPoint(DEVICE, ap_path)
    manager.isla_psks.pop(ssid, None)


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaState(self):
    """The networks as JSON: ssid, strength, secured, known, connected."""
    dev = dbusmock.get_object(DEVICE)
    active = str(dev.Get(nm.DEVICE_IFACE, "ActiveConnection"))
    up = active != "/" and dev.Get(nm.DEVICE_IFACE, "State") == nm.DeviceState.ACTIVATED
    current = str(dbusmock.get_object(active).Get(nm.ACTIVE_CONNECTION_IFACE, "SpecificObject")) if up else ""
    out = []
    for ap_path in dev.access_points:
        ap = dbusmock.get_object(ap_path)
        ssid = bytes(ap.Get(nm.ACCESS_POINT_IFACE, "Ssid")).decode()
        out.append(
            {
                "ssid": ssid,
                "strength": int(ap.Get(nm.ACCESS_POINT_IFACE, "Strength")),
                "secured": dbusmock.get_object(nm.MANAGER_OBJ).isla_psks.get(ssid) != "",
                "known": find_connection(ssid) is not None,
                "connected": ap_path == current,
            }
        )
    return json.dumps(out)


@dbus.service.method(MOCK_IFACE, in_signature="su", out_signature="s")
def IslaWired(self, action, speed):
    """`plug` (at speed Mb/s) or `unplug` the cable of enp6s0; "" only reads. Returns its state as JSON."""
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    if action == "plug":
        nm_wired.plug(manager, int(speed))
    elif action == "unplug":
        nm_wired.unplug(manager)
    elif action:
        raise dbus.exceptions.DBusException(f"unknown action {action}", name=MOCK_IFACE + ".Unknown")
    return json.dumps(nm_wired.state())
