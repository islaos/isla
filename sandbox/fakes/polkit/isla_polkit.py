# isla-sandbox polkit: dbusmock's polkitd with authentication agents that register and unregister as polkitd's do, and Mock methods that start or cancel an authentication on the registered agent.
#
# Loaded by `isla-sandbox start --with-system-fakes`, driven by `isla-sandbox
# fake polkit ...`. As polkitd: one agent per session (a second one fails
# with "An authentication agent already exists for the given subject"), an
# agent leaves with its connection, `UnregisterAuthenticationAgent` takes
# only the caller's own, and `Changed` goes out whenever an agent comes or
# goes. polkitd declares the agent's path a string: an `o` there is refused
# with InvalidArgs, as GDBus does (dbus-python itself checks nothing).
# `IslaBegin` calls the agent's `BeginAuthentication`
# with the chosen action, message, details and users and a fresh cookie;
# the sandbox's fake helper (helper.py) answers with
# `AuthenticationAgentResponse2` for that cookie when the test password is
# typed. A request ends `authorized` only when the helper answered for its
# cookie and the agent then returned, as polkitd decides; `denied` when the
# agent returned without that, else the agent's error name. `IslaRestart`
# plays polkitd restarting: its name goes, with every agent and request
# (`restarted`), and comes back a second later.
import json
import uuid

import dbus
from dbusmock import MOCK_IFACE
from dbusmock.templates import polkitd
from dbusmock.templates.polkitd import *  # noqa: F403 (the stock CheckAuthorization and Mock methods, bus names)
from gi.repository import GLib

AGENT_IFACE = "org.freedesktop.PolicyKit1.AuthenticationAgent"
ERROR = "org.freedesktop.PolicyKit1.Error."
# BeginAuthentication waits for the user; dbus-python's default would give up.
CALL_TIMEOUT_S = 3600


def load(mock, parameters):
    polkitd.load(mock, parameters)
    mock.isla_agents = {}
    mock.isla_requests = []


def session_of(subject):
    kind, fields = subject
    if kind != "unix-session" or "session-id" not in fields:
        raise dbus.exceptions.DBusException("Only unix-session subjects are supported", name=ERROR + "Failed")
    return str(fields["session-id"])


def forget(self, sender):
    for session, agent in list(self.isla_agents.items()):
        if agent["sender"] == sender:
            del self.isla_agents[session]
            changed(self)


def changed(self):
    """polkitd's Authority.Changed, sent whenever an agent comes or goes."""
    self.EmitSignal(polkitd.MAIN_IFACE, "Changed", "", [])


def typed(message, expected):
    """GDBus checks a call's signature against polkitd's introspection, which
    declares the agent's path a string (s): an `o` there is InvalidArgs.
    dbusmock converts arguments to the declared types before the method
    sees them, so the check reads the message's own signature."""
    got = message.get_signature()
    if got != expected:
        raise dbus.exceptions.DBusException(
            f"Type of message, '({got})', does not match the expected type '({expected})'",
            name="org.freedesktop.DBus.Error.InvalidArgs",
        )


@dbus.service.method(polkitd.MAIN_IFACE, in_signature="(sa{sv})ss", sender_keyword="sender", message_keyword="message")
def RegisterAuthenticationAgent(self, subject, locale, object_path, sender=None, message=None):
    typed(message, "(sa{sv})ss")
    session = session_of(subject)
    if session in self.isla_agents:
        raise dbus.exceptions.DBusException(
            "An authentication agent already exists for the given subject", name=ERROR + "Failed"
        )
    self.isla_agents[session] = {"session": session, "sender": sender, "path": str(object_path), "locale": str(locale)}
    self.connection.watch_name_owner(sender, lambda owner: owner or forget(self, sender))
    changed(self)


@dbus.service.method(polkitd.MAIN_IFACE, in_signature="(sa{sv})s", sender_keyword="sender", message_keyword="message")
def UnregisterAuthenticationAgent(self, subject, object_path, sender=None, message=None):
    typed(message, "(sa{sv})s")
    session = session_of(subject)
    agent = self.isla_agents.get(session)
    if not agent or agent["sender"] != sender or agent["path"] != str(object_path):
        raise dbus.exceptions.DBusException("No such agent registered", name=ERROR + "Failed")
    del self.isla_agents[session]
    changed(self)


def responded(self, cookie, uid):
    for request in self.isla_requests:
        if request["cookie"] == str(cookie):
            request["responded"] = int(uid)


@dbus.service.method(polkitd.MAIN_IFACE, in_signature="us(sa{sv})")
def AuthenticationAgentResponse2(self, uid, cookie, _identity):
    responded(self, cookie, uid)


@dbus.service.method(polkitd.MAIN_IFACE, in_signature="s(sa{sv})")
def AuthenticationAgentResponse(self, cookie, identity):
    responded(self, cookie, identity[1].get("uid", 0))


def ended(request, state):
    if request["state"] == "pending":
        request["state"] = state


@dbus.service.method(MOCK_IFACE, in_signature="ssa{ss}au", out_signature="s")
def IslaBegin(self, action, message, details, uids):
    """Starts an authentication on the registered agent; returns its cookie."""
    if not self.isla_agents:
        raise dbus.exceptions.DBusException("No authentication agent", name=ERROR + "Failed")
    agent = next(iter(self.isla_agents.values()))
    cookie = "isla-" + uuid.uuid4().hex[:12]
    request = {"cookie": cookie, "action": str(action), "state": "pending", "responded": None}
    self.isla_requests.append(request)
    identities = dbus.Array(
        [dbus.Struct(("unix-user", {"uid": dbus.UInt32(u, variant_level=1)}), signature="sa{sv}") for u in uids],
        signature="(sa{sv})",
    )
    args = (action, message, "dialog-password", dbus.Dictionary(details, signature="ss"), cookie, identities)
    self.connection.call_async(
        agent["sender"],
        agent["path"],
        AGENT_IFACE,
        "BeginAuthentication",
        "sssa{ss}sa(sa{sv})",
        args,
        lambda *_: ended(request, "authorized" if request["responded"] is not None else "denied"),
        lambda e: ended(request, e.get_dbus_name() or "error"),
        timeout=CALL_TIMEOUT_S,
    )
    return cookie


@dbus.service.method(MOCK_IFACE, in_signature="s")
def IslaCancel(self, cookie):
    """polkitd's CancelAuthentication(cookie) on the registered agent."""
    for agent in self.isla_agents.values():
        self.connection.call_async(
            agent["sender"],
            agent["path"],
            AGENT_IFACE,
            "CancelAuthentication",
            "s",
            (cookie,),
            lambda *_: None,
            lambda _e: None,
        )


@dbus.service.method(MOCK_IFACE)
def IslaRestart(self):
    """polkitd restarting: the name goes, agents and requests with it, and it comes back in 1 s."""
    for request in self.isla_requests:
        ended(request, "restarted")
    self.isla_agents.clear()
    self.connection.release_name(polkitd.BUS_NAME)
    GLib.timeout_add(1000, lambda: self.connection.request_name(polkitd.BUS_NAME) and False)


@dbus.service.method(MOCK_IFACE, out_signature="s")
def IslaState(self):
    return json.dumps({"agents": list(self.isla_agents.values()), "requests": self.isla_requests})
