# The fake polkit's password request for switch_run.py, as update-sys's pkexec makes it.
import json
import os
import subprocess
import time

import dbus
from swrun.steps import say


def ask_password():
    """The fake polkitd's request as update-sys's pkexec makes it: the
    subject is a child of this process (pkexec, run by the switch), so the
    run's pid is in its ancestry. "authorized", "dismissed" (the dialog
    cancelled) or "denied"."""
    if "/tmp/isla-" not in os.environ.get("DBUS_SYSTEM_BUS_ADDRESS", ""):
        say("no fake polkit (start the sandbox with --with-system-fakes): activating without a password")
        return "authorized"
    child = subprocess.Popen(["sleep", "700"])
    try:
        return wait_request(child.pid)
    finally:
        child.kill()


def wait_request(subject):
    authority = dbus.Interface(
        dbus.SystemBus().get_object("org.freedesktop.PolicyKit1", "/org/freedesktop/PolicyKit1/Authority"),
        "org.freedesktop.DBus.Mock",
    )
    details = dbus.Dictionary({"polkit.subject-pid": str(subject), "polkit.caller-pid": str(subject)}, signature="ss")
    message = "Authentication is required to switch the system to the new configuration."
    cookie = str(
        authority.IslaBegin(
            "org.example.update-sys.activate", message, details, dbus.Array([os.getuid()], signature="u")
        )
    )
    deadline = time.monotonic() + 600
    while time.monotonic() < deadline:
        for r in json.loads(authority.IslaState())["requests"]:
            if r["cookie"] == cookie and r["state"] != "pending":
                return "dismissed" if r["state"].endswith("Cancelled") else r["state"]
        time.sleep(0.5)
    return "denied"
