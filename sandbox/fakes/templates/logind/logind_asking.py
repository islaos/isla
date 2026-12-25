# Session names and power-action polkit asks for isla_logind.py: the names GetSession resolves, the Lock and Unlock signals, and the Suspend, PowerOff and Reboot that wait on the fake polkit.
import json
import os

import dbus
import dbus.service
import dbusmock
from dbusmock import MOCK_IFACE
from dbusmock.templates import logind
from gi.repository import GLib

SESSION_ID = "isla"
SESSION = "/org/freedesktop/login1/session/" + SESSION_ID
SESSION_IFACE = "org.freedesktop.login1.Session"
SETTABLE = ("Active", "IdleHint", "LockedHint")
SLEEPS = ("PowerOff", "Reboot", "Suspend", "Hibernate", "HybridSleep", "SuspendThenHibernate")
MANAGER_CALLS = SLEEPS + tuple(name + "WithFlags" for name in SLEEPS)
SESSION_CALLS = ("Lock", "Unlock", "Terminate", "SetLockedHint")
# The names that resolve to the session: its id, and the caller's own,
# which outside a session logind takes as the user's display session.
SESSION_NAMES = ("", "self", "auto", SESSION_ID)
POLKIT = ("org.freedesktop.PolicyKit1", "/org/freedesktop/PolicyKit1/Authority")
# What logind asks polkit when another user is logged in, and its message.
ASKS = {
    "Reboot": ("org.freedesktop.login1.reboot-multiple-sessions", "reboot the system while other users are logged in"),
    "PowerOff": (
        "org.freedesktop.login1.power-off-multiple-sessions",
        "power off the system while other users are logged in",
    ),
    "Suspend": (
        "org.freedesktop.login1.suspend-multiple-sessions",
        "suspend the system while other users are logged in",
    ),
}


def session_path(name):
    """The session's object path for a name GetSession accepts, as logind resolves it."""
    if name not in SESSION_NAMES:
        raise dbus.exceptions.DBusException(f"No session '{name}' known", name="org.freedesktop.login1.NoSuchSession")
    return dbus.ObjectPath(SESSION)


def emit_on_session(name, signal):
    """The session's Lock or Unlock, as logind emits it for (Un)LockSession."""
    dbusmock.get_object(str(session_path(name))).EmitSignal(SESSION_IFACE, signal, "", [])


def asking(name):
    """A power action that, while auth is on, waits for a polkit request of its own."""

    @dbus.service.method(logind.MAIN_IFACE, in_signature="b", sender_keyword="sender", async_callbacks=("ok", "err"))
    def call(self, interactive, sender=None, ok=None, err=None):
        if not (getattr(self, "isla_ask_auth", False) and interactive):
            ok()
            return
        action, what = ASKS[name]
        pid = self.connection.get_object("org.freedesktop.DBus", "/org/freedesktop/DBus").GetConnectionUnixProcessID(
            sender
        )
        polkit = self.connection.get_object(*POLKIT, introspect=False)
        # As polkitd: the subject is the process asking logind, the caller logind.
        details = dbus.Dictionary(
            {"polkit.subject-pid": str(pid), "polkit.caller-pid": str(os.getpid())}, signature="ss"
        )
        message = f"Authentication is required to {what}."
        cookie = polkit.IslaBegin(
            action, message, details, dbus.Array([os.getuid()], signature="u"), dbus_interface=MOCK_IFACE
        )

        def ended():
            requests = json.loads(polkit.IslaState(dbus_interface=MOCK_IFACE))["requests"]
            state = next((r["state"] for r in requests if r["cookie"] == cookie), "gone")
            if state == "pending":
                return True
            if state == "authorized":
                ok()
            else:
                err(dbus.exceptions.DBusException("Access denied", name="org.freedesktop.DBus.Error.AccessDenied"))
            return False

        GLib.timeout_add(200, ended)

    call.__name__ = name
    return call
