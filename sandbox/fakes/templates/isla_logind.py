# isla-sandbox logind: dbusmock's logind template with the sandbox user's session, and Mock methods to lock it, mark it idle or inactive, and announce sleep.
#
# Loaded by `isla-sandbox start --with-system-fakes` and driven by
# `isla-sandbox fake session ...`. Suspend, PowerOff, Reboot and the rest
# only log their call (`fake session calls` lists them), so a session action
# tested in the sandbox never reaches the real machine.
import json
import os
import pwd

import dbus
import dbusmock
from dbusmock import MOCK_IFACE
from dbusmock.templates import logind
from dbusmock.templates.logind import *  # noqa: F403 (the stock Mock methods and bus names)

SESSION_ID = "isla"
SESSION = "/org/freedesktop/login1/session/" + SESSION_ID
SESSION_IFACE = "org.freedesktop.login1.Session"
SETTABLE = ("Active", "IdleHint", "LockedHint")


def load(mock, parameters):
    logind.load(mock, parameters)
    uid = os.getuid()
    mock.AddSession(SESSION_ID, "seat0", dbus.UInt32(uid), pwd.getpwuid(uid).pw_name, True)
    mock.AddMethods(
        logind.MAIN_IFACE,
        [
            ("GetSessionByPID", "u", "o", f'ret = "{SESSION}"'),
            ("GetUserByPID", "u", "o", f'ret = "/org/freedesktop/login1/user/{uid}"'),
            # systemctl sets one before it suspends or powers off.
            ("SetWallMessage", "sb", "", ""),
        ],
    )
    session = dbusmock.get_object(SESSION)
    session.AddMethod(SESSION_IFACE, "SetIdleHint", "b", "", 'self.UpdateProperties("", {"IdleHint": args[0]})')


@dbus.service.method(MOCK_IFACE, in_signature="b", out_signature="")
def IslaLock(self, locked):
    """Emits the session's Lock or Unlock signal, as `loginctl lock-session` and `unlock-session` do."""
    dbusmock.get_object(SESSION).EmitSignal(SESSION_IFACE, "Lock" if locked else "Unlock", "", [])


@dbus.service.method(MOCK_IFACE, in_signature="sb", out_signature="")
def IslaSetSession(self, name, value):
    """Sets Active, IdleHint or LockedHint on the session (Active also moves State)."""
    if name not in SETTABLE:
        raise dbus.exceptions.DBusException(f"one of {', '.join(SETTABLE)}", name=MOCK_IFACE + ".BadName")
    props = {name: dbus.Boolean(value)}
    if name == "Active":
        props["State"] = dbus.String("active" if value else "online")
    dbusmock.get_object(SESSION).UpdateProperties(SESSION_IFACE, props)
    if name == "IdleHint":
        self.UpdateProperties(logind.MAIN_IFACE, {"IdleHint": dbus.Boolean(value)})


@dbus.service.method(MOCK_IFACE, in_signature="b", out_signature="")
def IslaPrepareForSleep(self, start):
    """Emits PrepareForSleep(start) on the manager, as logind does around a suspend."""
    self.UpdateProperties(logind.MAIN_IFACE, {"PreparingForSleep": dbus.Boolean(start)})
    self.EmitSignal(logind.MAIN_IFACE, "PrepareForSleep", "b", [dbus.Boolean(start)])


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaState(self):
    """The session's flags and the power calls made so far, as JSON."""
    props = dbusmock.get_object(SESSION).props[SESSION_IFACE]
    calls = [
        {"at": int(at), "method": str(name), "args": [bool(a) if isinstance(a, dbus.Boolean) else str(a) for a in args]}
        for at, name, args in self.call_log
        if name in ("PowerOff", "Reboot", "Suspend", "Hibernate", "HybridSleep", "SuspendThenHibernate", "TerminateSession")
    ]
    state = {k: bool(props[k]) for k in SETTABLE}
    state["State"] = str(props["State"])
    state["calls"] = calls
    return json.dumps(state)
