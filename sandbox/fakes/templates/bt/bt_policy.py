# Which agent call a pairing makes for bt_pairing.py: a device's IO pick, the call an agent capability and a device IO lead to, the device's code, and the agent a caller gets.
import hashlib

import dbus
from dbusmock import mockobject
from dbusmock.templates import bluez5

ADAPTER = "hci0"

# --io names for the Bluetooth IO capabilities.
IO_NAMES = {
    "display-only": "DisplayOnly",
    "display-yes-no": "DisplayYesNo",
    "keyboard-only": "KeyboardOnly",
    "keyboard-display": "KeyboardDisplay",
    "no-io": "NoInputNoOutput",
}
# A kind's own IO when --io does not say.
KIND_IO = {"keyboard": "KeyboardOnly", "phone": "DisplayYesNo", "computer": "KeyboardDisplay"}


def device_io(kind, io):
    if io:
        if io not in IO_NAMES:
            raise dbus.exceptions.DBusException(
                f"io is one of {', '.join(IO_NAMES)}", name="org.freedesktop.DBus.Mock.BadIo"
            )
        return IO_NAMES[io]
    return KIND_IO.get(kind, "NoInputNoOutput")


def method_for(agent, device, legacy):
    """The agent call a pairing makes, from the agent's capability and the device's IO; None pairs at once (Just Works)."""
    keys = agent in ("KeyboardDisplay", "KeyboardOnly")
    shows = agent in ("KeyboardDisplay", "DisplayYesNo", "DisplayOnly")
    if legacy:
        return "DisplayPinCode" if device == "KeyboardOnly" and shows else "RequestPinCode"
    if agent == "NoInputNoOutput" or device == "NoInputNoOutput":
        return None
    if device == "KeyboardOnly":
        return "RequestPasskey" if agent == "KeyboardOnly" else "DisplayPasskey"
    if device == "DisplayOnly":
        return "RequestPasskey" if keys else None
    if agent == "KeyboardOnly":
        return "RequestPasskey"
    return None if agent == "DisplayOnly" else "RequestConfirmation"


def code_of(device):
    """The device's code: the one it was added with, else one from its name."""
    if device.isla_code >= 0:
        return device.isla_code
    name = str(device.props[bluez5.DEVICE_IFACE]["Name"])
    return int(hashlib.md5(name.encode()).hexdigest(), 16) % 1000000


def agent_for(sender):
    """The caller's own agent, else the default one: (path, owner, capability), or Nones."""
    manager = mockobject.objects["/org/bluez"]
    own = [path for path, owner in manager.agent_owners.items() if owner == sender]
    path = own[0] if own else manager.default_agent
    if not path:
        return None, None, "NoInputNoOutput"
    path = str(path)
    return path, manager.agent_owners.get(path), str(manager.capabilities.get(path, "KeyboardDisplay"))
