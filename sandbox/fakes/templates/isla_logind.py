# isla-sandbox logind: dbusmock's logind template with the sandbox user's display session, and Mock methods to lock it, mark it idle or inactive, and announce sleep.
#
# Loaded by `isla-sandbox start --with-system-fakes` and driven by
# `isla-sandbox fake session ...`. Suspend, PowerOff, Reboot, the Lock* and
# Terminate* calls and the session's own Lock, Unlock and Terminate only
# log their call (`fake session` lists them), so a session action tested in
# the sandbox never reaches the real machine. The session is the user's
# `Display`, a Wayland one on seat0, so a logout finds it.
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
MANAGER_CALLS = ("PowerOff", "Reboot", "Suspend", "Hibernate", "HybridSleep", "SuspendThenHibernate")
SESSION_CALLS = ("Lock", "Unlock", "Terminate")


def load(mock, parameters):
    logind.load(mock, parameters)
    uid = os.getuid()
    mock.AddSession(SESSION_ID, "seat0", dbus.UInt32(uid), pwd.getpwuid(uid).pw_name, True)
    display = dbus.Struct((SESSION_ID, dbus.ObjectPath(SESSION)), signature="so")
    dbusmock.get_object(f"/org/freedesktop/login1/user/{uid}").Set("org.freedesktop.login1.User", "Display", display)
    mock.AddMethods(
        logind.MAIN_IFACE,
        [
            ("GetSessionByPID", "u", "o", f'ret = "{SESSION}"'),
            ("GetUserByPID", "u", "o", f'ret = "/org/freedesktop/login1/user/{uid}"'),
            # The stock one adds the uid to a string and fails.
            ("GetUser", "u", "o", 'ret = "/org/freedesktop/login1/user/%d" % args[0]'),
            # systemctl sets one before it suspends or powers off.
            ("SetWallMessage", "sb", "", ""),
        ],
    )
    session = dbusmock.get_object(SESSION)
    session.AddMethod(SESSION_IFACE, "SetIdleHint", "b", "", 'self.UpdateProperties("", {"IdleHint": args[0]})')
    session.Set(SESSION_IFACE, "Type", dbus.String("wayland"))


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


def logged(at, method, args):
    return {"at": int(at), "method": method, "args": [bool(a) if isinstance(a, dbus.Boolean) else str(a) for a in args]}


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaState(self):
    """The session's flags and the power, lock and terminate calls made so far (the session's own as Session.NAME), as JSON."""
    session = dbusmock.get_object(SESSION)
    props = session.props[SESSION_IFACE]
    calls = [
        logged(at, str(name), args)
        for at, name, args in self.call_log
        if name in MANAGER_CALLS or str(name).startswith(("Terminate", "Lock"))
    ]
    calls += [logged(at, "Session." + str(name), args) for at, name, args in session.call_log if name in SESSION_CALLS]
    state = {k: bool(props[k]) for k in SETTABLE}
    state["State"] = str(props["State"])
    state["calls"] = sorted(calls, key=lambda c: c["at"])
    return json.dumps(state)
