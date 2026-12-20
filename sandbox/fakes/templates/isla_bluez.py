# isla-sandbox BlueZ: dbusmock's bluez5 template with an adapter, devices that report a battery, and pairing that asks the right agent the right question.
#
# Loaded by `isla-sandbox start --with-system-fakes` and driven by
# `isla-sandbox fake bt ...`. The stock template pairs at once; here
# Device1.Pair asks the caller's own org.bluez.Agent1, else the default one
# (agents are remembered with their owner at RegisterAgent and dropped when
# it leaves the bus), with the call the agent's capability and the device's
# IO pick (bt_pairing), and pairs only when the agent's answer is right, as
# bluetoothd does. A pairing sets Paired and Bonded; CancelPairing cancels
# it for good. Devices that report a battery carry org.bluez.Battery1. The
# adapter refuses Discoverable while not powered (bt_adapter).
import os
import sys

import dbus
import dbus.service
from dbusmock import mockobject
from dbusmock.templates import bluez5
from dbusmock.templates.bluez5 import *  # noqa: F403 (the stock Mock methods and bus names)

# The helpers sit in bt/, next to this file, which dbusmock loads by path.
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "bt"))
import bt_adapter  # noqa: E402
import bt_pairing  # noqa: E402
from bt_agents import IslaAgents, install, register_agent, request_default_agent, unregister_agent  # noqa: E402,F401
from bt_devices import (  # noqa: E402,F401
    IslaAddDevice,
    IslaAsk,
    IslaCancel,
    IslaRemoveDevice,
    IslaState,
    IslaType,
)

ADAPTER = bt_pairing.ADAPTER

# name, kind, paired, connected, battery (-1 none), code (-1: from the name), io ("" the kind's), legacy
SEED = [
    ("Studio Buds", "headphones", True, True, 74, -1, "", False),
    ("MX Keys", "keyboard", True, False, 58, -1, "", False),
    ("Pixel 9", "phone", False, False, -1, 482915, "", False),
]


def load(mock, parameters):
    bluez5.load(mock, parameters)
    # dbusmock registers the main object only after load; the stock adapter
    # and device methods need it.
    mockobject.objects[mock.path] = mock
    manager = mockobject.objects["/org/bluez"]
    manager.agent_owners = {}
    manager.default_requests = []
    method = dbus.service.method(bluez5.AGENT_MANAGER_IFACE, in_signature="os", out_signature="", sender_keyword="sender")
    install(manager, bluez5.AGENT_MANAGER_IFACE, "RegisterAgent", method(register_agent))
    method = dbus.service.method(bluez5.AGENT_MANAGER_IFACE, in_signature="o", out_signature="")
    install(manager, bluez5.AGENT_MANAGER_IFACE, "UnregisterAgent", method(unregister_agent))
    method = dbus.service.method(bluez5.AGENT_MANAGER_IFACE, in_signature="o", out_signature="")
    install(manager, bluez5.AGENT_MANAGER_IFACE, "RequestDefaultAgent", method(request_default_agent))
    mock.AddAdapter(ADAPTER, "Isla sandbox")
    bt_adapter.install(mockobject.objects[f"/org/bluez/{ADAPTER}"], install)
    for seed in SEED:
        mock.IslaAddDevice(*seed)
