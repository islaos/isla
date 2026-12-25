# The wired side of isla_network.py: enp6s0 with a cable, a link speed and a saved profile, plugged and unplugged by `fake wired`, and the IPv4 configs both devices show while activated.
import socket

import dbus
import dbusmock
from dbusmock.templates import networkmanager as nm
from nm_activation import disconnect
from nm_objects import WIRED, WIRED_IFACE, end_active, refresh_global, set_device, update
from nm_settings import save, wired_settings

IP4_IFACE = "org.freedesktop.NetworkManager.IP4Config"
IP4_PREFIX = "/org/freedesktop/NetworkManager/IP4Config/"
FLAGS_UP = 0x1
FLAGS_CARRIER = 0x10003  # UP | LOWER_UP | CARRIER
REASON_CARRIER = 40  # NM_DEVICE_STATE_REASON_CARRIER
DNS = ["1.1.1.1", "9.9.9.9"]


def packed(address):
    """An IPv4 address as NetworkManager's legacy `u`: the bytes in network order read as a host integer."""
    return dbus.UInt32(int.from_bytes(socket.inet_aton(address), "little"))


def add_ip4(mock, n, address, gateway):
    """An IP4Config object: what nmcli and the network details read (address, gateway, DNS)."""
    path = IP4_PREFIX + str(n)
    mock.AddObject(
        path,
        IP4_IFACE,
        {
            "Addresses": dbus.Array(
                [dbus.Array([packed(address), dbus.UInt32(24), packed(gateway)], signature="u")], signature="au"
            ),
            "AddressData": dbus.Array(
                [dbus.Dictionary({"address": address, "prefix": dbus.UInt32(24)}, signature="sv")], signature="a{sv}"
            ),
            "Gateway": gateway,
            "Routes": dbus.Array([], signature="au"),
            "RouteData": dbus.Array([], signature="a{sv}"),
            "Nameservers": dbus.Array([packed(d) for d in DNS], signature="u"),
            "NameserverData": dbus.Array(
                [dbus.Dictionary({"address": d}, signature="sv") for d in DNS], signature="a{sv}"
            ),
            "Domains": dbus.Array([], signature="s"),
            "Searches": dbus.Array([], signature="s"),
            "DnsOptions": dbus.Array([], signature="s"),
            "DnsPriority": dbus.Int32(100),
            "WinsServers": dbus.Array([], signature="u"),
            "WinsServerData": dbus.Array([], signature="s"),
        },
        [],
    )
    return path


def add_ip_props(dev, ip4):
    dev.isla_ip4 = ip4
    dev.AddProperties(nm.DEVICE_IFACE, {"Ip4Config": dbus.ObjectPath("/"), "Ip6Config": dbus.ObjectPath("/")})


def add_wired(mock, manager):
    """enp6s0, plugged at 1 Gb/s with "Wired connection 1" saved and activated."""
    mock.AddEthernetDevice("enp6s0", "enp6s0", nm.DeviceState.DISCONNECTED)
    dev = dbusmock.get_object(WIRED)
    dev.AddProperties(
        nm.DEVICE_IFACE,
        {
            "HwAddress": dbus.String("02:00:00:D2:3D:43"),
            "Autoconnect": dbus.Boolean(True),
            "InterfaceFlags": dbus.UInt32(FLAGS_CARRIER),
        },
    )
    add_ip_props(dev, add_ip4(mock, 2, "192.168.15.20", "192.168.15.1"))
    update(dev, WIRED_IFACE, {"Carrier": dbus.Boolean(True), "Speed": dbus.UInt32(1000)})
    dev.AddMethod(nm.DEVICE_IFACE, "Disconnect", "", "", disconnect)
    conn = save(manager, wired_settings("Wired connection 1"))
    manager.isla_activate(conn, WIRED)


def plug(manager, speed):
    """The cable in at `speed` Mb/s: the link comes up and the saved profile connects."""
    dev = dbusmock.get_object(WIRED)
    update(dev, WIRED_IFACE, {"Carrier": dbus.Boolean(True), "Speed": dbus.UInt32(speed)})
    update(dev, nm.DEVICE_IFACE, {"InterfaceFlags": dbus.UInt32(FLAGS_CARRIER)})
    if dev.Get(nm.DEVICE_IFACE, "State") == nm.DeviceState.UNAVAILABLE:
        set_device(WIRED, nm.DeviceState.DISCONNECTED, REASON_CARRIER)
    conns = dev.Get(nm.DEVICE_IFACE, "AvailableConnections")
    if conns and dev.Get(nm.DEVICE_IFACE, "ActiveConnection") == "/":
        manager.isla_activate(str(conns[0]), WIRED)


def unplug(manager):
    """The cable out: the connection drops and the device is UNAVAILABLE, no link and no speed."""
    dev = dbusmock.get_object(WIRED)
    end_active(manager, WIRED, 3)
    set_device(WIRED, nm.DeviceState.UNAVAILABLE, REASON_CARRIER)
    update(dev, WIRED_IFACE, {"Carrier": dbus.Boolean(False), "Speed": dbus.UInt32(0)})
    update(dev, nm.DEVICE_IFACE, {"InterfaceFlags": dbus.UInt32(FLAGS_UP)})
    refresh_global(manager)


def state():
    dev = dbusmock.get_object(WIRED)
    return {
        "device": "enp6s0",
        "plugged": bool(dev.Get(WIRED_IFACE, "Carrier")),
        "speed": int(dev.Get(WIRED_IFACE, "Speed")),
        "connected": dev.Get(nm.DEVICE_IFACE, "State") == nm.DeviceState.ACTIVATED,
    }
