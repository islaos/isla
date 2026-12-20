# isla_network's Mock methods: IslaAddNetwork, IslaSetStrength, IslaRemoveNetwork, IslaState and IslaWired.

import json

import dbus
import dbus.service
import dbusmock
import nm_activation
import nm_wired
from dbusmock import MOCK_IFACE
from dbusmock.templates import networkmanager as nm
from nm_objects import DEVICE, end_active, find_ap, find_connection, refresh_global, set_device, update
from nm_radio import add_network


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
