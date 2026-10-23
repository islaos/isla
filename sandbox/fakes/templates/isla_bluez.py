# isla-sandbox BlueZ: dbusmock's bluez5 template with an adapter, devices that report a battery, and pairing that asks the registered agent to confirm a passkey.
#
# Loaded by `isla-sandbox start --with-system-fakes` and driven by
# `isla-sandbox fake bt ...`. The stock template pairs at once; here
# Device1.Pair on a device added with a passkey calls RequestConfirmation on
# the default org.bluez.Agent1 (its owner is remembered at RegisterAgent) and
# pairs only when the agent answers without an error, as bluetoothd does.
# Without an agent such a pairing fails with AuthenticationFailed.
import hashlib
import json

import dbus
import dbus.service
import dbusmock
from dbusmock import MOCK_IFACE, mockobject
from dbusmock.templates import bluez5
from dbusmock.templates.bluez5 import *  # noqa: F403 (the stock Mock methods and bus names)

ADAPTER = "hci0"
BATTERY_IFACE = "org.bluez.Battery1"
AGENT_IFACE = "org.bluez.Agent1"
CONFIRM_TIMEOUT_S = 60

# BlueZ icon names and the class of device each one goes with.
KINDS = {
    "headset": ("audio-headset", 0x240404),
    "headphones": ("audio-headphones", 0x240418),
    "speaker": ("audio-card", 0x240414),
    "mouse": ("input-mouse", 0x002580),
    "keyboard": ("input-keyboard", 0x002540),
    "gamepad": ("input-gaming", 0x002508),
    "phone": ("phone", 0x5A020C),
    "computer": ("computer", 0x10010C),
}

# name, kind, paired, connected, battery (-1 none), passkey (-1 none)
SEED = [
    ("Studio Buds", "headphones", True, True, 74, -1),
    ("MX Keys", "keyboard", True, False, 58, -1),
    ("Pixel 9", "phone", False, False, -1, 482915),
]


def load(mock, parameters):
    bluez5.load(mock, parameters)
    # dbusmock registers the main object only after load; the stock adapter
    # and device methods need it.
    mockobject.objects[mock.path] = mock
    manager = mockobject.objects["/org/bluez"]
    manager.agent_owners = {}
    method = dbus.service.method(bluez5.AGENT_MANAGER_IFACE, in_signature="os", out_signature="", sender_keyword="sender")
    install(manager, bluez5.AGENT_MANAGER_IFACE, "RegisterAgent", method(register_agent))
    mock.AddAdapter(ADAPTER, "Isla sandbox")
    for seed in SEED:
        mock.IslaAddDevice(*seed)


def install(obj, interface, name, fn):
    """Puts a dbus-python method (sender or async callbacks) where dbusmock's dispatch finds it.

    Decorated here rather than at module level, where dbusmock would also
    put them on the main object."""
    fn.__name__ = name
    obj.methods.setdefault(interface, {})[name] = (fn._dbus_in_signature, fn._dbus_out_signature, "", fn)


def register_agent(manager, agent_path, capability, sender=None):
    """Registers like the stock template, and drops the agent when its owner leaves the bus, as bluetoothd does."""
    bluez5.RegisterAgent(manager, agent_path, capability)
    path = str(agent_path)
    manager.agent_owners[path] = sender

    def owner_changed(owner):
        if not owner and manager.agent_owners.get(path) == sender:
            del manager.agent_owners[path]
            if path in manager.agent_paths:
                bluez5.UnregisterAgent(manager, path)

    manager.connection.watch_name_owner(sender, owner_changed)


def pair(device, ok, fail):
    """Pairs at once, or after the default agent confirms the device's passkey."""
    if device.paired:
        fail(dbus.exceptions.DBusException("Already paired", name="org.bluez.Error.AlreadyExists"))
        return
    address = str(device.props[bluez5.DEVICE_IFACE]["Address"])
    if device.isla_passkey < 0:
        device.PairDevice(ADAPTER, address)
        ok()
        return
    manager = mockobject.objects["/org/bluez"]
    agent = manager.default_agent
    if not agent:
        fail(dbus.exceptions.DBusException("No agent", name="org.bluez.Error.AuthenticationFailed"))
        return

    def confirmed():
        if device.path in mockobject.objects:
            device.PairDevice(ADAPTER, address)
        ok()

    def rejected(_error):
        fail(dbus.exceptions.DBusException("Rejected", name="org.bluez.Error.AuthenticationRejected"))

    device.connection.call_async(
        manager.agent_owners.get(str(agent)),
        agent,
        AGENT_IFACE,
        "RequestConfirmation",
        "ou",
        (dbus.ObjectPath(device.path), dbus.UInt32(device.isla_passkey)),
        confirmed,
        rejected,
        timeout=CONFIRM_TIMEOUT_S,
    )


@dbus.service.method(MOCK_IFACE, in_signature="ssbbii", out_signature="s")
def IslaAddDevice(self, name, kind, paired, connected, battery, passkey):
    """A device on hci0: kind is a KINDS key, battery a percentage or -1, passkey the code pairing asks to confirm or -1."""
    if kind not in KINDS:
        raise dbus.exceptions.DBusException(f"kind is one of {', '.join(KINDS)}", name=MOCK_IFACE + ".BadKind")
    if find_device(name):
        raise dbus.exceptions.DBusException(f"{name} already exists", name=MOCK_IFACE + ".Exists")
    address = ":".join(f"{b:02X}" for b in hashlib.md5(name.encode()).digest()[:6])
    path = self.AddDevice(ADAPTER, address, name)
    device = mockobject.objects[path]
    icon, cls = KINDS[kind]
    device.UpdateProperties(bluez5.DEVICE_IFACE, {"Icon": dbus.String(icon), "Class": dbus.UInt32(cls)})
    device.isla_passkey = passkey
    method = dbus.service.method(bluez5.DEVICE_IFACE, in_signature="", out_signature="", async_callbacks=("ok", "fail"))
    install(device, bluez5.DEVICE_IFACE, "Pair", method(pair))
    if paired:
        self.PairDevice(ADAPTER, address)
        device.UpdateProperties(bluez5.DEVICE_IFACE, {"Trusted": dbus.Boolean(True)})
    if connected:
        self.ConnectDevice(ADAPTER, address)
    if battery >= 0:
        device.AddProperties(BATTERY_IFACE, {"Percentage": dbus.Byte(battery)})
        self.EmitSignal(
            "org.freedesktop.DBus.ObjectManager",
            "InterfacesAdded",
            "oa{sa{sv}}",
            [dbus.ObjectPath(path), {BATTERY_IFACE: device.props[BATTERY_IFACE]}],
        )
    return path


def find_device(name):
    for path, obj in mockobject.objects.items():
        if path.startswith(f"/org/bluez/{ADAPTER}/dev_") and obj.props[bluez5.DEVICE_IFACE]["Name"] == name:
            return path
    return None


@dbus.service.method(MOCK_IFACE, in_signature="s", out_signature="")
def IslaRemoveDevice(self, name):
    """Removes the device, as the adapter's RemoveDevice does."""
    path = find_device(name)
    if not path:
        raise dbus.exceptions.DBusException(f"no device {name}", name=MOCK_IFACE + ".NotFound")
    bluez5.RemoveDevice(mockobject.objects[f"/org/bluez/{ADAPTER}"], path)


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaState(self):
    """The devices as JSON: name, icon, paired, connected, battery, passkey."""
    out = []
    for path, obj in mockobject.objects.items():
        if not path.startswith(f"/org/bluez/{ADAPTER}/dev_"):
            continue
        props = obj.props[bluez5.DEVICE_IFACE]
        out.append(
            {
                "name": str(props["Name"]),
                "icon": str(props["Icon"]),
                "paired": bool(props["Paired"]),
                "connected": bool(props["Connected"]),
                "battery": int(obj.props.get(BATTERY_IFACE, {}).get("Percentage", -1)),
                "passkey": obj.isla_passkey,
            }
        )
    return json.dumps(out)


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaAgents(self):
    """The registered agents and the default one, as JSON."""
    manager = mockobject.objects["/org/bluez"]
    return json.dumps({"agents": [str(a) for a in manager.agent_paths], "default": manager.default_agent})
