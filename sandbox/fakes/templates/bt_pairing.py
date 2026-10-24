# Pairing for isla_bluez.py: which agent BlueZ asks (the caller's own, else the default), the call its capability and the device's pick, cancellation, and the display a keyboard finishes with `fake bt type`.
#
# As bluetoothd: Device1.Pair asks the agent registered by the caller's own
# connection, else the default agent. The call follows Secure Simple
# Pairing's table for the agent's capability and the device's IO (a phone
# compares a code, a keyboard types the one the agent displays, a headset
# pairs with no question); `--legacy` devices ask for a PIN instead. A
# pairing ends once: a reply that comes after CancelPairing, a device-side
# cancel or a failure never completes it. A display ends with the agent's
# Cancel, as BlueZ dismisses it.
import hashlib

import dbus
from dbusmock import mockobject
from dbusmock.templates import bluez5

ADAPTER = "hci0"
AGENT_IFACE = "org.bluez.Agent1"
CALL_TIMEOUT_S = 60
ERROR = "org.bluez.Error."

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
            raise dbus.exceptions.DBusException(f"io is one of {', '.join(IO_NAMES)}", name="org.freedesktop.DBus.Mock.BadIo")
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


def complete(device):
    address = str(device.props[bluez5.DEVICE_IFACE]["Address"])
    device.PairDevice(ADAPTER, address)
    device.UpdateProperties(bluez5.DEVICE_IFACE, {"Bonded": dbus.Boolean(True)})


def fail_with(state, error, text):
    state["fail"](dbus.exceptions.DBusException(text, name=ERROR + error))


def finish(device, state, success, error="AuthenticationFailed"):
    """Ends the pairing `state` once; a stale reply (cancelled, superseded) does nothing."""
    if getattr(device, "isla_pairing", None) is not state:
        return
    device.isla_pairing = None
    if state["method"].startswith("Display"):
        agent_call(device, state, "Cancel", "", ())
    if success and device.path in mockobject.objects:
        complete(device)
        state["ok"]()
    else:
        fail_with(state, error, "Pairing failed")


def agent_call(device, state, method, signature, args, reply=None, error=None):
    device.connection.call_async(
        state["owner"],
        state["agent"],
        AGENT_IFACE,
        method,
        signature,
        args,
        reply or (lambda *_: None),
        error or (lambda _e: None),
        timeout=CALL_TIMEOUT_S,
    )


def pair(device, ok, fail, sender=None):
    if device.paired:
        fail(dbus.exceptions.DBusException("Already paired", name=ERROR + "AlreadyExists"))
        return
    if getattr(device, "isla_pairing", None):
        fail(dbus.exceptions.DBusException("Pairing in progress", name=ERROR + "InProgress"))
        return
    agent, owner, capability = agent_for(sender)
    method = method_for(capability, device.isla_io, device.isla_legacy)
    if method is None:
        complete(device)
        ok()
        return
    if not agent:
        fail(dbus.exceptions.DBusException("No agent", name=ERROR + "AuthenticationFailed"))
        return
    state = {"ok": ok, "fail": fail, "agent": agent, "owner": owner, "method": method}
    device.isla_pairing = state
    ask(device, state, code_of(device))


def ask(device, state, code):
    path = dbus.ObjectPath(device.path)
    method = state["method"]
    rejected = lambda _e: finish(device, state, False, "AuthenticationRejected")  # noqa: E731
    if method == "RequestConfirmation":
        agent_call(device, state, method, "ou", (path, dbus.UInt32(code)), lambda: finish(device, state, True), rejected)
    elif method == "RequestPasskey":
        agent_call(device, state, method, "o", (path,), lambda key: finish(device, state, int(key) == code), rejected)
    elif method == "RequestPinCode":
        agent_call(device, state, method, "o", (path,), lambda pin: finish(device, state, str(pin) == str(code)), rejected)
    elif method == "DisplayPasskey":
        agent_call(device, state, method, "ouq", (path, dbus.UInt32(code), dbus.UInt16(0)))
    else:
        agent_call(device, state, method, "os", (path, str(code)), error=rejected)


def cancel(device, by_device):
    """CancelPairing (the caller), or the device giving up: the agent hears Cancel and Pair fails as canceled."""
    state = getattr(device, "isla_pairing", None)
    if not state:
        if by_device:
            raise dbus.exceptions.DBusException("Not pairing", name="org.freedesktop.DBus.Mock.NotPairing")
        raise dbus.exceptions.DBusException("No pairing in progress", name=ERROR + "DoesNotExist")
    device.isla_pairing = None
    agent_call(device, state, "Cancel", "", ())
    fail_with(state, "AuthenticationCanceled", "Pairing canceled")


def typed(device, code):
    """The user typed `code` on the device after a display: it pairs when the code matches."""
    state = getattr(device, "isla_pairing", None)
    if not state or not state["method"].startswith("Display"):
        raise dbus.exceptions.DBusException("No code to type", name="org.freedesktop.DBus.Mock.NotDisplaying")
    finish(device, state, int(code if code >= 0 else code_of(device)) == code_of(device))


# A profile UUID per `fake bt ask NAME service` (audio sink).
AUDIO_SINK = "0000110b-0000-1000-8000-00805f9b34fb"


def incoming(device, what):
    """The device starts something: "authorize" an incoming pairing with no
    code (RequestAuthorization, pairs on success), "service" a profile
    (AuthorizeService). Both go to the default agent, as bluetoothd does;
    returns at once, the answer lands in the fake's log."""
    manager = mockobject.objects["/org/bluez"]
    agent = str(manager.default_agent) if manager.default_agent else None
    if not agent:
        raise dbus.exceptions.DBusException("No default agent", name="org.freedesktop.DBus.Mock.NoAgent")
    state = {"agent": agent, "owner": manager.agent_owners.get(agent), "method": what}
    path = dbus.ObjectPath(device.path)
    log = lambda result: lambda *_: print(f"isla-fake: {what} {device.path}: {result}", flush=True)  # noqa: E731
    if what == "authorize":
        agent_call(device, state, "RequestAuthorization", "o", (path,), lambda: (complete(device), log("accepted")()), log("rejected"))
    elif what == "service":
        agent_call(device, state, "AuthorizeService", "os", (path, AUDIO_SINK), log("accepted"), log("rejected"))
    else:
        raise dbus.exceptions.DBusException("ask authorize or service", name="org.freedesktop.DBus.Mock.BadAsk")
