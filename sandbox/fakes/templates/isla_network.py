# isla-sandbox NetworkManager: dbusmock's template with a Wi-Fi device whose access points accept one PSK, and activations that take a moment and fail like NetworkManager's.
#
# Loaded by `isla-sandbox start --with-system-fakes` (python3 -m dbusmock
# --system -t this file) and driven by `isla-sandbox fake wifi ...` through
# the Mock methods below. The stock template answers at once and never fails;
# here ActivateConnection and AddAndActivateConnection give an
# ActiveConnection in "activating" and, CONNECT_MS later, either "activated"
# or the failure Quickshell reads: the device FAILED with reason NO_SECRETS
# (a wrong or missing PSK) or SSID_NOT_FOUND, then the active connection
# DEACTIVATED with reason DEVICE_DISCONNECTED; the profile stays, as the
# daemon keeps it. Setting WirelessEnabled false makes the device
# UNAVAILABLE and empties the scan; true brings both back and reconnects.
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

# nm_objects sits next to this file, which dbusmock loads by path.
sys.path.insert(0, os.path.dirname(__file__))
from nm_objects import DEVICE, end_active, find_ap, find_connection, key, new_active, set_device, set_global, ssid_of, update  # noqa: E402

WPA2_PSK = 0x188  # KEY_MGMT_PSK | PAIR_CCMP | GROUP_CCMP, what a WPA2 personal AP advertises
CONNECT_MS = 800
SCAN_MS = 300
REASON_NO_SECRETS = 7
REASON_SSID_NOT_FOUND = 53
REASON_DEVICE_DISCONNECTED = 3
REASON_USER_DISCONNECTED = 2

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
    manager.activate_connection = lambda self, conn, dev, ap: activate(self, conn, dev, ap, False)
    manager.add_and_activate_connection = add_and_activate
    manager.AddMethod(dbus.PROPERTIES_IFACE, "Set", "ssv", "", set_property)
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
            "InterfaceFlags": dbus.UInt32(0x10001),  # UP | LOWER_UP
        },
    )
    device.AddProperty(nm.WIRELESS_DEVICE_IFACE, "ActiveAccessPoint", dbus.ObjectPath("/"))
    device.AddProperty(nm.WIRELESS_DEVICE_IFACE, "LastScan", dbus.Int64(boot_ms()))
    device.AddMethod(nm.DEVICE_IFACE, "Disconnect", "", "", disconnect)
    device.AddMethod(nm.WIRELESS_DEVICE_IFACE, "RequestScan", "a{sv}", "", request_scan)
    manager.AddMethod(nm.MANAGER_IFACE, "AddAndActivateConnection2", "a{sa{sv}}ooa{sv}", "ooa{sv}", add_and_activate2)
    # nmcli registers a secret agent before it connects; secrets come in the
    # call here, so the agent is never asked.
    mock.AddObject(
        "/org/freedesktop/NetworkManager/AgentManager",
        "org.freedesktop.NetworkManager.AgentManager",
        {},
        [("Register", "s", "", ""), ("RegisterWithCapabilities", "su", "", ""), ("Unregister", "", "", "")],
    )
    set_global(manager, False)
    for ssid, strength, psk, known in SEED:
        mock.IslaAddNetwork(ssid, strength, psk, known)
        if known:
            activate(manager, find_connection(ssid), DEVICE, find_ap(ssid), False)


def boot_ms():
    return int(time.clock_gettime(time.CLOCK_BOOTTIME) * 1000)


def request_scan(device, _options):
    """A scan that finds what is already there, done SCAN_MS later (nmcli waits for LastScan)."""
    GLib.timeout_add(SCAN_MS, lambda: update(device, nm.WIRELESS_DEVICE_IFACE, {"LastScan": dbus.Int64(boot_ms())}))


def add_and_activate2(manager, conn_conf, dev_path, ap_path, options):
    volatile = str(options.get("persist", "disk")) == "volatile"
    conn, active = add_and_activate(manager, conn_conf, dev_path, ap_path, volatile)
    return (conn, active, dbus.Dictionary({}, signature="sv"))


def nm_devices():
    return [dbus.ObjectPath(p) for p in dbusmock.get_objects() if "/Devices/" in p]


def save_connection(manager, ssid, psk):
    """A saved connection for ssid on wlan0, with psk when given."""
    path = manager.AddWiFiConnection(DEVICE, "conn_" + key(ssid), ssid, "")
    conn = dbusmock.get_object(path)
    if psk:
        conn.settings["802-11-wireless"]["security"] = "802-11-wireless-security"
        conn.settings["802-11-wireless-security"] = {"key-mgmt": "wpa-psk", "auth-alg": "open", "psk": psk}
    conn.AddMethod(nm.CSETTINGS_IFACE, "ClearSecrets", "", "", clear_secrets)
    return path


def clear_secrets(conn):
    conn.settings.get("802-11-wireless-security", {}).pop("psk", None)


def activate(manager, conn_path, dev_path, _specific, volatile):
    """Starts an activation. A failure keeps the profile, as NetworkManager does
    (a retry goes through Update and ActivateConnection), unless volatile."""
    dev_path = DEVICE if str(dev_path) == "/" else str(dev_path)
    check_radio(manager)
    conn = dbusmock.get_object(conn_path)
    ssid = ssid_of(conn.settings)
    ap_path = find_ap(ssid)
    psk = str(conn.settings.get("802-11-wireless-security", {}).get("psk", ""))
    wanted = manager.isla_psks.get(ssid, "")
    reason = REASON_SSID_NOT_FOUND if ap_path == "/" else (REASON_NO_SECRETS if wanted and psk != wanted else 0)
    end_active(manager, dev_path, REASON_USER_DISCONNECTED)
    path = new_active(manager, conn_path, dev_path, ap_path)
    set_device(dev_path, nm.DeviceState.PREPARE, 0, path)
    GLib.timeout_add(CONNECT_MS, finish, manager, dev_path, path, conn_path if volatile else None, reason)
    return dbus.ObjectPath(path)


def finish(manager, dev_path, path, volatile_conn, reason):
    if path not in dbusmock.get_objects():
        return False
    if reason == 0:
        active = dbusmock.get_object(path)
        active.UpdateProperties(nm.ACTIVE_CONNECTION_IFACE, {"State": dbus.UInt32(2)})
        active.EmitSignal(nm.ACTIVE_CONNECTION_IFACE, "StateChanged", "uu", [dbus.UInt32(2), dbus.UInt32(0)])
        set_device(dev_path, nm.DeviceState.ACTIVATED, 0, path)
        set_global(manager, True)
        return False
    set_device(dev_path, nm.DeviceState.FAILED, reason, path)
    end_active(manager, dev_path, REASON_DEVICE_DISCONNECTED)
    set_device(dev_path, nm.DeviceState.DISCONNECTED, reason)
    set_global(manager, False)
    if volatile_conn and volatile_conn in dbusmock.get_objects():
        nm.RemoveWifiConnection(manager, dev_path, volatile_conn)
    return False


def add_and_activate(manager, conn_conf, dev_path, ap_path, volatile=False):
    check_radio(manager)
    if "802-11-wireless" in conn_conf and "ssid" in conn_conf["802-11-wireless"]:
        ssid = ssid_of(conn_conf)
    else:
        ssid = bytes(dbusmock.get_object(ap_path).Get(nm.ACCESS_POINT_IFACE, "Ssid")).decode()
    old = find_connection(ssid)
    if old:
        nm.RemoveWifiConnection(manager, DEVICE, old)
    psk = str(conn_conf.get("802-11-wireless-security", {}).get("psk", ""))
    conn_path = save_connection(manager, ssid, psk)
    return (dbus.ObjectPath(conn_path), activate(manager, conn_path, dev_path, ap_path, volatile))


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
    end_active(manager, DEVICE, REASON_USER_DISCONNECTED)
    set_device(DEVICE, nm.DeviceState.UNAVAILABLE, 0)
    set_global(manager, False)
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
        add_network(manager, ssid, strength, psk, save)
    known = sorted((not n[3], -n[0], ssid) for ssid, n in hidden.items() if find_connection(ssid))
    if known:
        ssid = known[0][2]
        activate(manager, find_connection(ssid), DEVICE, find_ap(ssid), False)


def add_network(manager, ssid, strength, psk, save):
    hw = ":".join(f"{b:02X}" for b in hashlib.md5(ssid.encode()).digest()[:6])
    security = nm.NM80211ApSecurityFlags.NM_802_11_AP_SEC_KEY_MGMT_PSK if psk else 0
    path = manager.AddAccessPoint(DEVICE, "ap_" + key(ssid), ssid, hw, 2, 5180, 540000, dbus.Byte(strength), security)
    if psk:
        flags = {"WpaFlags": dbus.UInt32(0), "RsnFlags": dbus.UInt32(WPA2_PSK)}
        dbusmock.get_object(path).UpdateProperties(nm.ACCESS_POINT_IFACE, flags)
    manager.isla_psks[ssid] = psk
    if save and not find_connection(ssid):
        save_connection(manager, ssid, psk)
    return path


def radio_is_off(manager):
    return not manager.Get(nm.MANAGER_IFACE, "WirelessEnabled")


def check_radio(manager):
    """The error NetworkManager gives an activation on a device that is not available."""
    if radio_is_off(manager):
        raise dbus.exceptions.DBusException(
            "No suitable device found for this connection (device wlan0 not available because device is not available)",
            name=nm.MANAGER_IFACE + ".UnknownDevice",
        )


def disconnect(device):
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    end_active(manager, device.path, REASON_USER_DISCONNECTED)
    set_device(device.path, nm.DeviceState.DISCONNECTED, REASON_USER_DISCONNECTED)
    set_global(manager, False)


@dbus.service.method(MOCK_IFACE, in_signature="sysb", out_signature="s")
def IslaAddNetwork(self, ssid, strength, psk, known):
    """An access point on wlan0: open when psk is empty, else WPA2 accepting only psk; known saves it.

    With the radio off it waits, out of the scan, for the radio to come on; returns "" then."""
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    if find_ap(ssid) != "/" or ssid in manager.isla_radio_off:
        raise dbus.exceptions.DBusException(f"{ssid} already exists", name=MOCK_IFACE + ".Exists")
    if radio_is_off(manager):
        manager.isla_radio_off[ssid] = (int(strength), psk, bool(known), False)
        return ""
    return add_network(manager, ssid, strength, psk, known)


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
        end_active(manager, DEVICE, REASON_DEVICE_DISCONNECTED)
        set_device(DEVICE, nm.DeviceState.DISCONNECTED, REASON_SSID_NOT_FOUND)
        set_global(manager, False)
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
                "secured": bool(dbusmock.get_object(nm.MANAGER_OBJ).isla_psks.get(ssid)),
                "known": find_connection(ssid) is not None,
                "connected": ap_path == current,
            }
        )
    return json.dumps(out)
