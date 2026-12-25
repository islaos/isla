# isla_network's radio and its access points: Wi-Fi on and off (Properties.Set) and adding a network.

import hashlib

import dbus
import dbusmock
import nm_activation
import nm_settings
from dbusmock import mockobject
from dbusmock.templates import networkmanager as nm
from nm_objects import DEVICE, end_active, find_connection, key, refresh_global, set_device, update

WPA2_PSK = 0x188  # KEY_MGMT_PSK | PAIR_CCMP | GROUP_CCMP, what a WPA2 personal AP advertises
WPA2_EAP = 0x288  # KEY_MGMT_802_1X | PAIR_CCMP | GROUP_CCMP, a WPA2 enterprise AP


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
    current = (
        str(dbusmock.get_object(active).Get(nm.ACTIVE_CONNECTION_IFACE, "SpecificObject")) if active != "/" else ""
    )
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
        dbusmock.get_object(path).UpdateProperties(
            nm.ACCESS_POINT_IFACE, {"WpaFlags": dbus.UInt32(0), "RsnFlags": dbus.UInt32(rsn)}
        )
    if kind == "unreachable":
        manager.isla_unreachable.add(ssid)
    manager.isla_psks[ssid] = psk
    if save and not find_connection(ssid):
        nm_settings.save(manager, nm_settings.wifi_settings(ssid, psk))
    return path
