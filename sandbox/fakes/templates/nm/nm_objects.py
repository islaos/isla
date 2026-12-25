# NetworkManager objects for isla_network.py: finding access points and connections by SSID, moving device and connection states with their signals.
import dbus
import dbusmock
from dbusmock.templates import networkmanager as nm

DEVICE = "/org/freedesktop/NetworkManager/Devices/wlan0"
WIRED = "/org/freedesktop/NetworkManager/Devices/enp6s0"
ACTIVE_PREFIX = "/org/freedesktop/NetworkManager/ActiveConnection/"
SECURITY = "802-11-wireless-security"
WIRED_IFACE = "org.freedesktop.NetworkManager.Device.Wired"


def key(ssid):
    return ssid.encode().hex()


def find_ap(ssid):
    path = "/org/freedesktop/NetworkManager/AccessPoint/ap_" + key(ssid)
    return path if path in dbusmock.get_objects() else "/"


def find_connection(ssid):
    path = "/org/freedesktop/NetworkManager/Settings/conn_" + key(ssid)
    return path if path in dbusmock.get_objects() else None


def ssid_of(settings):
    return bytes(settings["802-11-wireless"]["ssid"]).decode()


def is_wifi(dev):
    return nm.WIRELESS_DEVICE_IFACE in dev.props


def refresh_global(manager):
    """The manager's State and Connectivity (FULL or NONE) from its devices: online while any is ACTIVATED."""
    up = any(
        dbusmock.get_object(p).Get(nm.DEVICE_IFACE, "State") == nm.DeviceState.ACTIVATED
        for p in manager.Get(nm.MANAGER_IFACE, "Devices")
    )
    state = nm.NMState.NM_STATE_CONNECTED_GLOBAL if up else nm.NMState.NM_STATE_DISCONNECTED
    connectivity = nm.NMConnectivityState.NM_CONNECTIVITY_FULL if up else nm.NMConnectivityState.NM_CONNECTIVITY_NONE
    if manager.Get(nm.MANAGER_IFACE, "State") == state:
        return
    manager.UpdateProperties(nm.MANAGER_IFACE, {"State": dbus.UInt32(state), "Connectivity": dbus.UInt32(connectivity)})
    manager.EmitSignal(nm.MANAGER_IFACE, "StateChanged", "u", [dbus.UInt32(state)])


def update(obj, interface, props):
    """UpdateProperties without its variant wrapping, which fails on object paths in dbusmock 0.37."""
    obj.props[interface].update(props)
    obj.EmitSignal(
        dbus.PROPERTIES_IFACE, "PropertiesChanged", "sa{sv}as", [interface, dbus.Dictionary(props, signature="sv"), []]
    )


def set_device(dev_path, state, reason, active="/"):
    """The device's State, StateReason and ActiveConnection with StateChanged; activated, its IPv4
    config (and on Wi-Fi the access point and its bit rate) come up, else they go."""
    dev = dbusmock.get_object(dev_path)
    old = dev.Get(nm.DEVICE_IFACE, "State")
    up = state == nm.DeviceState.ACTIVATED
    update(
        dev,
        nm.DEVICE_IFACE,
        {
            "State": dbus.UInt32(state),
            "StateReason": dbus.Struct((dbus.UInt32(state), dbus.UInt32(reason)), signature="uu"),
            "ActiveConnection": dbus.ObjectPath(active),
            "Ip4Config": dbus.ObjectPath(dev.isla_ip4 if up else "/"),
        },
    )
    dev.EmitSignal(nm.DEVICE_IFACE, "StateChanged", "uuu", [dbus.UInt32(state), old, dbus.UInt32(reason)])
    if not is_wifi(dev):
        return
    ap = dbusmock.get_object(active).Get(nm.ACTIVE_CONNECTION_IFACE, "SpecificObject") if up else "/"
    rate = dbusmock.get_object(ap).Get(nm.ACCESS_POINT_IFACE, "MaxBitrate") if ap != "/" else 0
    update(dev, nm.WIRELESS_DEVICE_IFACE, {"ActiveAccessPoint": dbus.ObjectPath(ap), "Bitrate": dbus.UInt32(rate)})


def set_actives(manager, change):
    actives = list(manager.Get(nm.MANAGER_IFACE, "ActiveConnections"))
    change(actives)
    update(manager, nm.MANAGER_IFACE, {"ActiveConnections": dbus.Array(actives, signature="o")})


def end_active(manager, dev_path, reason):
    """Drops the device's active connection: DEACTIVATED with reason, then gone."""
    dev = dbusmock.get_object(dev_path)
    path = str(dev.Get(nm.DEVICE_IFACE, "ActiveConnection"))
    if path == "/" or path not in dbusmock.get_objects():
        return
    active = dbusmock.get_object(path)
    active.UpdateProperties(nm.ACTIVE_CONNECTION_IFACE, {"State": dbus.UInt32(4)})
    active.EmitSignal(nm.ACTIVE_CONNECTION_IFACE, "StateChanged", "uu", [dbus.UInt32(4), dbus.UInt32(reason)])
    set_actives(manager, lambda actives: actives.remove(path) if path in actives else None)
    manager.object_manager_emit_removed(path)
    manager.RemoveObject(path)


def device_of_active(manager, active_path):
    for dev_path in manager.Get(nm.MANAGER_IFACE, "Devices"):
        if str(dbusmock.get_object(dev_path).Get(nm.DEVICE_IFACE, "ActiveConnection")) == str(active_path):
            return str(dev_path)
    return None


def new_active(manager, conn_path, dev_path, ap_path):
    """A new ActiveConnection, numbered like NetworkManager's: never reused, so a stale timer cannot finish it."""
    manager.isla_next_active = getattr(manager, "isla_next_active", 0) + 1
    path = f"{ACTIVE_PREFIX}{manager.isla_next_active}"
    settings = dbusmock.get_object(conn_path).settings
    manager.AddObject(
        path,
        nm.ACTIVE_CONNECTION_IFACE,
        {
            "Devices": dbus.Array([dbus.ObjectPath(dev_path)], signature="o"),
            "Default": True,
            "Default6": False,
            "Type": settings["connection"]["type"],
            "Vpn": False,
            "Connection": dbus.ObjectPath(conn_path),
            "Master": dbus.ObjectPath("/"),
            "SpecificObject": dbus.ObjectPath(ap_path),
            "Uuid": settings["connection"]["uuid"],
            "State": dbus.UInt32(1),
            "Id": settings["connection"]["id"],
        },
        [],
    )
    manager.object_manager_emit_added(path)
    set_actives(manager, lambda actives: actives.append(dbus.ObjectPath(path)))
    return path
