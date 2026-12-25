# Devices for isla_bluez.py: the kinds a sandbox device can be, adding, removing and listing them, and the Mock methods `fake bt` drives them with.
import hashlib
import json

import bt_pairing
import dbus
import dbus.service
from bt_agents import install
from dbusmock import MOCK_IFACE, mockobject
from dbusmock.templates import bluez5

ADAPTER = bt_pairing.ADAPTER
BATTERY_IFACE = "org.bluez.Battery1"

# BlueZ icon names and the class of device each one goes with.
KINDS = {
    "headset": ("audio-headset", 0x240404),
    "headphones": ("audio-headphones", 0x240418),
    "speaker": ("audio-card", 0x240414),
    "mouse": ("input-mouse", 0x002580),
    "keyboard": ("input-keyboard", 0x002540),
    "gamepad": ("input-gaming", 0x002508),
    "tablet": ("input-tablet", 0x0025C0),
    "phone": ("phone", 0x5A020C),
    "computer": ("computer", 0x10010C),
}


def install_device_methods(device):
    pair = dbus.service.method(
        bluez5.DEVICE_IFACE, in_signature="", out_signature="", sender_keyword="sender", async_callbacks=("ok", "fail")
    )
    install(device, bluez5.DEVICE_IFACE, "Pair", pair(bt_pairing.pair))
    plain = dbus.service.method(bluez5.DEVICE_IFACE, in_signature="", out_signature="")
    install(device, bluez5.DEVICE_IFACE, "CancelPairing", plain(lambda d: bt_pairing.cancel(d, False)))
    install(device, bluez5.DEVICE_IFACE, "Connect", plain(lambda d: set_connected(d, True)))
    install(device, bluez5.DEVICE_IFACE, "Disconnect", plain(lambda d: set_connected(d, False)))


def set_connected(device, on):
    """Connect and Disconnect on the Connected property (the stock ones keep a flag of their own and leave the property stale)."""
    if bool(device.props[bluez5.DEVICE_IFACE]["Connected"]) == on:
        error = "AlreadyConnected" if on else "NotConnected"
        raise dbus.exceptions.DBusException(error, name="org.bluez.Error." + error)
    device.UpdateProperties(bluez5.DEVICE_IFACE, {"Connected": dbus.Boolean(on)})


@dbus.service.method(MOCK_IFACE, in_signature="ssbbiisb", out_signature="s")
def IslaAddDevice(self, name, kind, paired, connected, battery, code, io, legacy):
    """A device on hci0: kind is a KINDS key, battery a percentage or -1, code its passkey or PIN (-1: one from its name), io an --io name or "" for the kind's own."""
    if kind not in KINDS:
        raise dbus.exceptions.DBusException(f"kind is one of {', '.join(KINDS)}", name=MOCK_IFACE + ".BadKind")
    if find_device(name):
        raise dbus.exceptions.DBusException(f"{name} already exists", name=MOCK_IFACE + ".Exists")
    device_io = bt_pairing.device_io(kind, io)
    address = ":".join(f"{b:02X}" for b in hashlib.md5(name.encode()).digest()[:6])
    path = self.AddDevice(ADAPTER, address, name)
    device = mockobject.objects[path]
    icon, cls = KINDS[kind]
    # The stock device has no Bonded; bluetoothd sets it once a pairing stores its keys.
    device.AddProperty(bluez5.DEVICE_IFACE, "Bonded", dbus.Boolean(False))
    device.UpdateProperties(
        bluez5.DEVICE_IFACE, {"Icon": dbus.String(icon), "Class": dbus.UInt32(cls), "Bonded": dbus.Boolean(paired)}
    )
    device.isla_code, device.isla_io, device.isla_legacy = code, device_io, bool(legacy)
    install_device_methods(device)
    if paired:
        self.PairDevice(ADAPTER, address)
        device.UpdateProperties(bluez5.DEVICE_IFACE, {"Trusted": dbus.Boolean(True)})
    if connected:
        self.ConnectDevice(ADAPTER, address)
    if battery >= 0:
        device.AddProperties(BATTERY_IFACE, {"Percentage": dbus.Byte(battery)})
    # Announced again with the final properties: a client that just learnt
    # of the device from the stock InterfacesAdded (Icon "phone") may not
    # watch it yet when the changes above go out.
    interfaces = {iface: device.props[iface] for iface in (bluez5.DEVICE_IFACE, BATTERY_IFACE) if iface in device.props}
    self.EmitSignal(
        "org.freedesktop.DBus.ObjectManager", "InterfacesAdded", "oa{sa{sv}}", [dbus.ObjectPath(path), interfaces]
    )
    return path


def find_device(name):
    for path, obj in mockobject.objects.items():
        if path.startswith(f"/org/bluez/{ADAPTER}/dev_") and obj.props[bluez5.DEVICE_IFACE]["Name"] == name:
            return path
    return None


def device_named(name):
    path = find_device(name)
    if not path:
        raise dbus.exceptions.DBusException(f"no device {name}", name=MOCK_IFACE + ".NotFound")
    return mockobject.objects[path]


@dbus.service.method(MOCK_IFACE, in_signature="s", out_signature="")
def IslaRemoveDevice(self, name):
    """Removes the device, as the adapter's RemoveDevice does."""
    bluez5.RemoveDevice(mockobject.objects[f"/org/bluez/{ADAPTER}"], device_named(name).path)


@dbus.service.method(MOCK_IFACE, in_signature="si", out_signature="")
def IslaType(self, name, code):
    """The user types `code` (-1: the right one) on a keyboard showing a display: it pairs if it matches."""
    bt_pairing.typed(device_named(name), code)


@dbus.service.method(MOCK_IFACE, in_signature="s", out_signature="")
def IslaCancel(self, name):
    """The device gives up the pairing in progress."""
    bt_pairing.cancel(device_named(name), True)


@dbus.service.method(MOCK_IFACE, in_signature="ss", out_signature="")
def IslaAsk(self, name, what):
    """The device asks the default agent itself: "authorize" (pairing with no code) or "service" (a profile)."""
    bt_pairing.incoming(device_named(name), what)


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaState(self):
    """The devices as JSON: name, icon, io, paired, bonded, trusted, connected, battery, code."""
    out = []
    for path, obj in mockobject.objects.items():
        if not path.startswith(f"/org/bluez/{ADAPTER}/dev_"):
            continue
        props = obj.props[bluez5.DEVICE_IFACE]
        out.append(
            {
                "name": str(props["Name"]),
                "icon": str(props["Icon"]),
                "io": obj.isla_io,
                "paired": bool(props["Paired"]),
                "bonded": bool(props.get("Bonded", False)),
                "trusted": bool(props["Trusted"]),
                "connected": bool(props["Connected"]),
                "battery": int(obj.props.get(BATTERY_IFACE, {}).get("Percentage", -1)),
                "code": bt_pairing.code_of(obj),
            }
        )
    return json.dumps(out)
