# Agent registration for isla_bluez.py: RegisterAgent, UnregisterAgent and RequestDefaultAgent as bluetoothd keeps them, and the `fake bt` view of them.
#
# Agents are remembered with their owner and dropped when it leaves the bus;
# the default is the last one that asked, falling back to the one before it.
import json

import dbus
import dbus.service
from dbusmock import MOCK_IFACE, mockobject
from dbusmock.templates import bluez5


def install(obj, interface, name, fn):
    """Puts a dbus-python method (sender or async callbacks) where dbusmock's dispatch finds it.

    Decorated here rather than at module level, where dbusmock would also
    put them on the main object."""
    fn.__name__ = name
    obj.methods.setdefault(interface, {})[name] = (fn._dbus_in_signature, fn._dbus_out_signature, "", fn)


def register_agent(manager, agent_path, capability, sender=None):
    """Registers like bluetoothd: never the default until it asks (the stock template makes the first one default), and dropped when its owner leaves the bus."""
    default = manager.default_agent
    bluez5.RegisterAgent(manager, agent_path, capability)
    manager.default_agent = default
    path = str(agent_path)
    manager.agent_owners[path] = sender

    def owner_changed(owner):
        if not owner and manager.agent_owners.get(path) == sender and path in manager.agent_paths:
            unregister_agent(manager, path)

    manager.connection.watch_name_owner(sender, owner_changed)


def unregister_agent(manager, agent_path):
    """Unregisters; when it was the default, the agent that asked before it takes over, else none."""
    path = str(agent_path)
    bluez5.UnregisterAgent(manager, agent_path)
    manager.agent_owners.pop(path, None)
    manager.default_requests = [p for p in manager.default_requests if p != path]
    manager.default_agent = dbus.ObjectPath(manager.default_requests[-1]) if manager.default_requests else None


def request_default_agent(manager, agent_path):
    bluez5.RequestDefaultAgent(manager, agent_path)
    path = str(agent_path)
    manager.default_requests = [p for p in manager.default_requests if p != path] + [path]


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaAgents(self):
    """The registered agents with their capability, and the default one, as JSON."""
    manager = mockobject.objects["/org/bluez"]
    agents = {str(a): str(manager.capabilities.get(str(a), "")) for a in manager.agent_paths}
    default = str(manager.default_agent) if manager.default_agent else None
    return json.dumps({"agents": agents, "default": default})
