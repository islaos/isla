# Activations for isla_network.py: connecting takes a moment and fails as NetworkManager does (wrong PSK, network gone, no cable); disconnecting and deactivating end it with their signals.
#
# An activation gives an ActiveConnection in "activating" and, CONNECT_MS
# later, either "activated" or the failure Quickshell reads: the device
# FAILED with reason NO_SECRETS (a wrong or missing PSK) or SSID_NOT_FOUND,
# then the active connection DEACTIVATED with reason DEVICE_DISCONNECTED.
# The profile stays, as the daemon keeps it, unless it was volatile; a
# moment later the strongest other saved network in range reconnects.
import dbus
import dbusmock
from dbusmock.templates import networkmanager as nm
from gi.repository import GLib
from nm_objects import DEVICE, SECURITY, WIRED, WIRED_IFACE, device_of_active, end_active, find_ap, find_connection, new_active, refresh_global, set_device, ssid_of
from nm_settings import delete, save, wifi_settings

CONNECT_MS = 800
FALLBACK_MS = 1500
REASON_NO_SECRETS = 7
REASON_SSID_NOT_FOUND = 53
REASON_DEVICE_DISCONNECTED = 3
REASON_USER_DISCONNECTED = 2
REASON_USER_REQUESTED = 39  # NM_DEVICE_STATE_REASON_USER_REQUESTED


def install(manager):
    """Puts the fake's activation behind the manager's methods."""
    manager.activate_connection = lambda self, conn, dev, ap: activate(self, conn, dev, ap, False)
    manager.add_and_activate_connection = add_and_activate
    manager.deactivate_connection = deactivate
    manager.isla_activate = lambda conn, dev: activate(manager, conn, dev, "/", False)
    manager.AddMethod(nm.MANAGER_IFACE, "AddAndActivateConnection2", "a{sa{sv}}ooa{sv}", "ooa{sv}", add_and_activate2)


def activate(manager, conn_path, dev_path, _specific, volatile):
    """Starts an activation. A failure keeps the profile, as NetworkManager does
    (a retry goes through Update and ActivateConnection), unless volatile."""
    conn = dbusmock.get_object(conn_path)
    if conn.settings["connection"]["type"] == "802-3-ethernet":
        return activate_wired(manager, conn_path)
    dev_path = DEVICE if str(dev_path) == "/" else str(dev_path)
    check_radio(manager)
    ssid = ssid_of(conn.settings)
    ap_path = find_ap(ssid)
    psk = str(conn.settings.get(SECURITY, {}).get("psk", ""))
    wanted = manager.isla_psks.get(ssid, "")  # None: enterprise, no PSK takes it
    lost = ap_path == "/" or ssid in manager.isla_unreachable
    reason = REASON_SSID_NOT_FOUND if lost else (REASON_NO_SECRETS if wanted is None or (wanted and psk != wanted) else 0)
    return start(manager, conn_path, dev_path, ap_path, conn_path if volatile else None, reason)


def activate_wired(manager, conn_path):
    dev = dbusmock.get_object(WIRED)
    if not dev.Get(WIRED_IFACE, "Carrier"):
        raise dbus.exceptions.DBusException(
            "Connection is not available on device enp6s0 because device has no carrier",
            name=nm.MANAGER_IFACE + ".UnknownConnection",
        )
    return start(manager, conn_path, WIRED, "/", None, 0)


def start(manager, conn_path, dev_path, ap_path, volatile_conn, reason):
    end_active(manager, dev_path, REASON_USER_DISCONNECTED)
    path = new_active(manager, conn_path, dev_path, ap_path)
    set_device(dev_path, nm.DeviceState.PREPARE, 0, path)
    GLib.timeout_add(CONNECT_MS, finish, manager, dev_path, path, volatile_conn, reason)
    return dbus.ObjectPath(path)


def finish(manager, dev_path, path, volatile_conn, reason):
    if path not in dbusmock.get_objects():
        return False
    if reason == 0:
        active = dbusmock.get_object(path)
        active.UpdateProperties(nm.ACTIVE_CONNECTION_IFACE, {"State": dbus.UInt32(2)})
        active.EmitSignal(nm.ACTIVE_CONNECTION_IFACE, "StateChanged", "uu", [dbus.UInt32(2), dbus.UInt32(0)])
        set_device(dev_path, nm.DeviceState.ACTIVATED, 0, path)
        refresh_global(manager)
        return False
    failed = str(dbusmock.get_object(path).Get(nm.ACTIVE_CONNECTION_IFACE, "Connection"))
    set_device(dev_path, nm.DeviceState.FAILED, reason, path)
    end_active(manager, dev_path, REASON_DEVICE_DISCONNECTED)
    set_device(dev_path, nm.DeviceState.DISCONNECTED, reason)
    refresh_global(manager)
    if volatile_conn and volatile_conn in dbusmock.get_objects():
        delete(dbusmock.get_object(volatile_conn))
    if dev_path == DEVICE:
        GLib.timeout_add(FALLBACK_MS, fallback, manager, failed)
    return False


def fallback(manager, failed):
    """After a failure NetworkManager autoconnects the strongest saved network in range, never the one that failed."""
    dev = dbusmock.get_object(DEVICE)
    if dev.Get(nm.DEVICE_IFACE, "State") != nm.DeviceState.DISCONNECTED or radio_is_off(manager):
        return False
    best = None
    for conn_path in dev.Get(nm.DEVICE_IFACE, "AvailableConnections"):
        conn_path = str(conn_path)
        ap = find_ap(ssid_of(dbusmock.get_object(conn_path).settings)) if conn_path != failed else "/"
        strength = int(dbusmock.get_object(ap).Get(nm.ACCESS_POINT_IFACE, "Strength")) if ap != "/" else -1
        if strength >= 0 and (best is None or strength > best[0]):
            best = (strength, conn_path)
    if best:
        activate(manager, best[1], DEVICE, "/", False)
    return False


def add_and_activate(manager, conn_conf, dev_path, ap_path, volatile=False):
    check_radio(manager)
    if "802-11-wireless" in conn_conf and "ssid" in conn_conf["802-11-wireless"]:
        ssid = ssid_of(conn_conf)
    else:
        ssid = bytes(dbusmock.get_object(ap_path).Get(nm.ACCESS_POINT_IFACE, "Ssid")).decode()
    old = find_connection(ssid)
    if old:
        delete(dbusmock.get_object(old))
    psk = str(conn_conf.get(SECURITY, {}).get("psk", ""))
    conn_path = save(manager, wifi_settings(ssid, psk))
    return (dbus.ObjectPath(conn_path), activate(manager, conn_path, dev_path, ap_path, volatile))


def add_and_activate2(manager, conn_conf, dev_path, ap_path, options):
    volatile = str(options.get("persist", "disk")) == "volatile"
    conn, active = add_and_activate(manager, conn_conf, dev_path, ap_path, volatile)
    return (conn, active, dbus.Dictionary({}, signature="sv"))


def radio_is_off(manager):
    return not manager.Get(nm.MANAGER_IFACE, "WirelessEnabled")


def check_radio(manager):
    """The error NetworkManager gives an activation on a device that is not available."""
    if radio_is_off(manager):
        raise dbus.exceptions.DBusException(
            "No suitable device found for this connection (device wlan0 not available because device is not available)",
            name=nm.MANAGER_IFACE + ".UnknownDevice",
        )


def drop(manager, dev_path, reason):
    """The device's connection ends by request: DEACTIVATED, the device DISCONNECTED, the state global again."""
    end_active(manager, dev_path, REASON_USER_DISCONNECTED)
    set_device(dev_path, nm.DeviceState.DISCONNECTED, reason)
    refresh_global(manager)


def disconnect(device):
    """Device.Disconnect."""
    drop(dbusmock.get_object(nm.MANAGER_OBJ), device.path, REASON_USER_REQUESTED)


def deactivate(manager, active_path):
    """Manager.DeactivateConnection: as Disconnect on the device that runs it."""
    dev_path = device_of_active(manager, active_path)
    if dev_path is None:
        raise dbus.exceptions.DBusException(f"{active_path} is not active", name=nm.MANAGER_IFACE + ".ConnectionNotActive")
    drop(manager, dev_path, REASON_USER_REQUESTED)
