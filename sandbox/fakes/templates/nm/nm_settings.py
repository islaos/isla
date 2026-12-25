# Saved connections for isla_network.py: Wi-Fi and wired profiles whose secrets behave as NetworkManager's, and Update, AddConnection and Delete through the fake's own activation.
#
# Real NetworkManager never sends a secret in GetSettings; GetSecrets gives
# it to the profile's owner (here anyone on the test bus). Update replaces
# the profile, AddConnection saves one, and either with autoconnect starts
# an activation, which checks the PSK like any other (manager.isla_activate).
# Delete drops the profile's activation first, as the daemon does.
import uuid

import dbus
import dbusmock
from dbusmock.templates import networkmanager as nm
from nm_objects import SECURITY, WIRED, WIRED_IFACE, end_active, is_wifi, key, refresh_global, set_device, ssid_of

SETTINGS_PREFIX = nm.SETTINGS_OBJ + "/"
REASON_CONNECTION_REMOVED = 38  # NM_DEVICE_STATE_REASON_CONNECTION_REMOVED
REASON_USER_DISCONNECTED = 2


def wifi_settings(ssid, psk):
    settings = {
        "connection": {
            "id": ssid,
            "uuid": str(uuid.uuid4()),
            "type": "802-11-wireless",
            "timestamp": dbus.UInt64(1374828522),
        },
        "802-11-wireless": {"ssid": dbus.ByteArray(ssid.encode()), "mode": "infrastructure"},
        "ipv4": {"method": "auto"},
        "ipv6": {"method": "auto"},
    }
    if psk:
        settings["802-11-wireless"]["security"] = SECURITY
        settings[SECURITY] = {"key-mgmt": "wpa-psk", "auth-alg": "open", "psk": psk}
    return settings


def wired_settings(name):
    return {
        "connection": {"id": name, "uuid": str(uuid.uuid4()), "type": "802-3-ethernet", "interface-name": "enp6s0"},
        "802-3-ethernet": {},
        "ipv4": {"method": "auto"},
        "ipv6": {"method": "auto"},
    }


def device_for(manager, settings):
    """The device a profile is available on: the wired one for Ethernet, else the Wi-Fi one."""
    for dev_path in manager.Get(nm.MANAGER_IFACE, "Devices"):
        wifi = is_wifi(dbusmock.get_object(dev_path))
        if wifi == (settings["connection"]["type"] == "802-11-wireless"):
            return str(dev_path)
    return WIRED


def path_for(settings):
    if settings["connection"]["type"] == "802-11-wireless":
        return SETTINGS_PREFIX + "conn_" + key(ssid_of(settings))
    return SETTINGS_PREFIX + "conn_" + key(str(settings["connection"]["id"]))


def save(manager, settings):
    """A saved profile on the bus, listed in Settings and on its device's AvailableConnections."""
    path = path_for(settings)
    if path in dbusmock.get_objects():
        raise dbus.exceptions.DBusException(
            f"a connection for {settings['connection']['id']} exists", name=nm.SETTINGS_IFACE + ".AlreadyExists"
        )
    settings["connection"].setdefault("uuid", str(uuid.uuid4()))
    manager.AddObject(path, nm.CSETTINGS_IFACE, {"Unsaved": False, "Flags": dbus.UInt32(0), "Filename": ""}, [])
    conn = dbusmock.get_object(path)
    conn.settings = settings
    conn.connection_path = path
    conn.AddMethod(nm.CSETTINGS_IFACE, "GetSettings", "", "a{sa{sv}}", get_settings)
    conn.AddMethod(nm.CSETTINGS_IFACE, "GetSecrets", "s", "a{sa{sv}}", get_secrets)
    conn.AddMethod(nm.CSETTINGS_IFACE, "Update", "a{sa{sv}}", "", update)
    conn.AddMethod(nm.CSETTINGS_IFACE, "Delete", "", "", delete)
    conn.AddMethod(nm.CSETTINGS_IFACE, "ClearSecrets", "", "", clear_secrets)
    manager.object_manager_emit_added(path)
    dev = dbusmock.get_object(device_for(manager, settings))
    dev.Set(
        nm.DEVICE_IFACE,
        "AvailableConnections",
        dbus.Array([*dev.Get(nm.DEVICE_IFACE, "AvailableConnections"), dbus.ObjectPath(path)], signature="o"),
    )
    store = dbusmock.get_object(nm.SETTINGS_OBJ)
    store.Set(
        nm.SETTINGS_IFACE,
        "Connections",
        dbus.Array([*store.Get(nm.SETTINGS_IFACE, "Connections"), dbus.ObjectPath(path)], signature="o"),
    )
    store.EmitSignal(nm.SETTINGS_IFACE, "NewConnection", "o", [dbus.ObjectPath(path)])
    return path


def autoconnect(manager, path):
    """An autoconnect profile starts, through the PSK check, only on a device that is DISCONNECTED and
    available (Wi-Fi with the radio on, wired with a cable): never over an activation in progress."""
    conn = dbusmock.get_object(path)
    if not bool(conn.settings["connection"].get("autoconnect", False)):
        return
    dev = dbusmock.get_object(device_for(manager, conn.settings))
    if dev.Get(nm.DEVICE_IFACE, "State") != nm.DeviceState.DISCONNECTED:
        return
    available = manager.Get(nm.MANAGER_IFACE, "WirelessEnabled") if is_wifi(dev) else dev.Get(WIRED_IFACE, "Carrier")
    if available:
        manager.isla_activate(path, dev.path)


def add_connection(_store, settings):
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    path = save(manager, settings)
    autoconnect(manager, path)
    return dbus.ObjectPath(path)


def get_settings(conn):
    """The profile without its secrets, as NetworkManager answers everyone."""
    out = {}
    for name, setting in conn.settings.items():
        out[name] = dbus.Dictionary(
            {k: v for k, v in setting.items() if not (name == SECURITY and k == "psk")}, signature="sv"
        )
    return out


def get_secrets(conn, setting):
    """The setting's secrets (the PSK), for the profile's owner."""
    secrets = {k: v for k, v in conn.settings.get(str(setting), {}).items() if k == "psk"}
    return {str(setting): dbus.Dictionary(secrets, signature="sv")}


def update(conn, settings):
    """Replaces the profile (its uuid stays), then autoconnects like AddConnection."""
    settings = {str(k): dict(v) for k, v in settings.items()}
    settings.setdefault("connection", {})["uuid"] = conn.settings["connection"]["uuid"]
    conn.settings = settings
    conn.EmitSignal(nm.CSETTINGS_IFACE, "Updated", "", [])
    autoconnect(dbusmock.get_object(nm.MANAGER_OBJ), conn.path)


def clear_secrets(conn):
    conn.settings.get(SECURITY, {}).pop("psk", None)


def delete(conn):
    """Forgets the profile: its activation ends (the device DISCONNECTED), then it leaves every list."""
    manager = dbusmock.get_object(nm.MANAGER_OBJ)
    path = conn.path
    for dev_path in manager.Get(nm.MANAGER_IFACE, "Devices"):
        dev = dbusmock.get_object(dev_path)
        active = str(dev.Get(nm.DEVICE_IFACE, "ActiveConnection"))
        if active != "/" and str(dbusmock.get_object(active).Get(nm.ACTIVE_CONNECTION_IFACE, "Connection")) == path:
            end_active(manager, dev_path, REASON_USER_DISCONNECTED)
            set_device(dev_path, nm.DeviceState.DISCONNECTED, REASON_CONNECTION_REMOVED)
        dev.Set(
            nm.DEVICE_IFACE,
            "AvailableConnections",
            dbus.Array([p for p in dev.Get(nm.DEVICE_IFACE, "AvailableConnections") if str(p) != path], signature="o"),
        )
    refresh_global(manager)
    store = dbusmock.get_object(nm.SETTINGS_OBJ)
    store.Set(
        nm.SETTINGS_IFACE,
        "Connections",
        dbus.Array([p for p in store.Get(nm.SETTINGS_IFACE, "Connections") if str(p) != path], signature="o"),
    )
    store.EmitSignal(nm.SETTINGS_IFACE, "ConnectionRemoved", "o", [dbus.ObjectPath(path)])
    conn.EmitSignal(nm.CSETTINGS_IFACE, "Removed", "", [])
    manager.object_manager_emit_removed(path)
    manager.RemoveObject(path)
