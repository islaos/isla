# isla-sandbox logind: dbusmock's logind template with the sandbox user's display session, its lock signals and locked hint as logind keeps them, and Mock methods to lock it, mark it idle or inactive, announce sleep, and make power actions ask polkit.
#
# Loaded by `isla-sandbox start --with-system-fakes` and driven by
# `isla-sandbox fake session ...`. Suspend, PowerOff, Reboot (and their
# *WithFlags forms) and the Terminate* calls only log their call (`fake
# session` lists them), so a session action tested in the sandbox never
# reaches the real machine. As in logind, LockSession and UnlockSession
# (and LockSessions, UnlockSessions) emit the session's Lock and Unlock
# signals, which a locker (hypridle) follows, and the locker reports the
# lock through the session's SetLockedHint. GetSession takes the session's
# id or the caller's ("", "self", "auto": the sandbox's one session), and
# the paths session/auto and session/self (loginctl's) act on it. The
# session is the user's `Display`, a Wayland one on seat0, so a logout
# finds it; `fake session display off` clears it (`on` sets it back, with
# PropertiesChanged, as a display session that appears late). With `fake
# session auth on`, an interactive Suspend, PowerOff or Reboot first asks
# the fake polkit (its `IslaBegin`: the caller as the subject, logind as
# the caller) and returns only once that request ends: as logind does when
# another user is logged in, so the island's countdown waits on its own
# polkit prompt.
import json
import os
import pwd
import sys

import dbus
import dbusmock
from dbusmock import MOCK_IFACE
from dbusmock.mockobject import loggedmethod
from dbusmock.templates import logind
from dbusmock.templates.logind import *  # noqa: F403 (the stock Mock methods and bus names)

# logind_asking sits in logind/, next to this file, which dbusmock loads by path.
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "logind"))
from logind_asking import (  # noqa: E402
    ASKS,
    MANAGER_CALLS,
    SESSION,
    SESSION_CALLS,
    SESSION_ID,
    SESSION_IFACE,
    SETTABLE,
    SLEEPS,
    asking,
    emit_on_session,
    session_path,
)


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
            # The stock ones return a path that does not exist and emit nothing.
            ("GetSession", "s", "o", lambda _self, name: session_path(name)),
            ("LockSession", "s", "", lambda _self, name: emit_on_session(name, "Lock")),
            ("UnlockSession", "s", "", lambda _self, name: emit_on_session(name, "Unlock")),
            ("LockSessions", "", "", lambda _self: emit_on_session(SESSION_ID, "Lock")),
            ("UnlockSessions", "", "", lambda _self: emit_on_session(SESSION_ID, "Unlock")),
        ]
        # systemctl and hypridle call these first (flags 0), the plain
        # forms only on an old logind.
        + [(name + "WithFlags", "t", "", "") for name in SLEEPS],
    )
    session = dbusmock.get_object(SESSION)
    session.AddMethod(SESSION_IFACE, "SetIdleHint", "b", "", 'self.UpdateProperties("", {"IdleHint": args[0]})')
    session.Set(SESSION_IFACE, "Type", dbus.String("wayland"))
    # logind's special paths for the caller's session (`loginctl
    # lock-session` calls Lock on session/auto): they act on the session,
    # whose own path emits the signals and carries the hint.
    for alias in ("auto", "self"):
        mock.AddObject(
            "/org/freedesktop/login1/session/" + alias,
            SESSION_IFACE,
            {"Id": SESSION_ID},
            [
                ("Lock", "", "", lambda _self: emit_on_session(SESSION_ID, "Lock")),
                ("Unlock", "", "", lambda _self: emit_on_session(SESSION_ID, "Unlock")),
                (
                    "SetLockedHint",
                    "b",
                    "",
                    lambda _self, on: session.UpdateProperties(SESSION_IFACE, {"LockedHint": dbus.Boolean(on)}),
                ),
            ],
        )
    # Over the stock ones, which only log.
    for name in ASKS:
        mock.methods[logind.MAIN_IFACE][name] = ("b", "", "", loggedmethod(mock, asking(name)))


@dbus.service.method(MOCK_IFACE, in_signature="b", out_signature="")
def IslaAskAuth(self, on):
    """Whether interactive power actions first ask polkit (`fake session auth on|off`)."""
    self.isla_ask_auth = on


@dbus.service.method(MOCK_IFACE, in_signature="b", out_signature="")
def IslaDisplay(self, on):
    """Sets or clears the user's `Display` (with its PropertiesChanged): a display session that appears late."""
    uid = os.getuid()
    value = (SESSION_ID, dbus.ObjectPath(SESSION)) if on else ("", dbus.ObjectPath("/"))
    user = dbusmock.get_object(f"/org/freedesktop/login1/user/{uid}")
    user.Set("org.freedesktop.login1.User", "Display", dbus.Struct(value, signature="so"))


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
        if name in MANAGER_CALLS or str(name).startswith(("Terminate", "Lock", "Unlock"))
    ]
    calls += [logged(at, "Session." + str(name), args) for at, name, args in session.call_log if name in SESSION_CALLS]
    state = {k: bool(props[k]) for k in SETTABLE}
    state["State"] = str(props["State"])
    state["calls"] = sorted(calls, key=lambda c: c["at"])
    return json.dumps(state)
