#!/usr/bin/env python3
# The sandbox's stand-in for the user's switch command (ISLA_SWITCH_COMMAND): plain progress lines for about 20 s, the switch socket's markers and nix log, and the fake polkit's password request before a fake activation.
"""Play an Isla-launched NixOS switch, never running nix.

switch_run.py [ok|units|fail]

As update-sys does under ISLA_SWITCH=1: it builds first, as the user and
with no password (plain lines on stdout, the start marker and a recorded
nix log into isla-system's switch socket, sandbox/fakes/switch.py), then
asks the fake polkitd as update-sys's pkexec does (action
org.example.update-sys.activate, a child process as the subject, as
pkexec is the switch's child), so Isla's dialog shows and the card waits
for the password, waits for the request to end, and activates. `ok`
exits 0, `units` 4 (switched, some services failed), `fail` 1 with a
failed build that never asks for the password. Cancelling the password
dialog exits 126, a refused one 127, nothing switched (update-sys's codes).
The kind comes from the argument, else `$ISLA_SANDBOX_OWNED/
switch-run.mode` (`isla-sandbox fake switch next KIND`), else ok. Runs
only inside a sandbox; SIGTERM (the card's Cancel) exits 143.
"""

import json
import os
import signal
import subprocess
import sys
import threading
import time

import dbus

import switch

KINDS = ("ok", "units", "fail")
UNITS = ["bluetooth.service", "nordvpnd.service"]


def mark(sock, line):
    """A marker into the socket; a restarted isla-system may have lost it
    for a moment, and the real script carries on without it too."""
    try:
        switch.send_line(sock, line)
    except OSError:
        pass


def say(line, wait=0.0):
    print(line, flush=True)
    if wait:
        time.sleep(wait)


def kind_of(args):
    if args and args[0] in KINDS:
        return args[0]
    try:
        with open(os.path.join(os.environ["ISLA_SANDBOX_OWNED"], "switch-run.mode"), encoding="utf-8") as f:
            mode = f.read().strip()
    except OSError:
        return "ok"
    return mode if mode in KINDS else "ok"


def replay_quietly(*args):
    try:
        switch.replay(*args)
    except OSError:
        pass


def build(sock, fixture, fail):
    """The build: nix's recorded log into the socket on a thread, while
    stdout gets the lines nixos-rebuild and nix print without a terminal."""
    replay = threading.Thread(target=replay_quietly, args=(sock, os.path.join(switch.HERE, "switch", fixture), 120.0, 2.0), daemon=True)
    replay.start()
    say("building the system configuration...", 1.0)
    say("evaluating flake .#nixosConfigurations.desk", 1.5)
    names = ["isla-shell", "isla-system-0.4.0", "quickshell-config", "unit-quickshell.service", "home-manager-files", "etc", "system-path"]
    say("these %d derivations will be built:" % len(names))
    for n in names:
        say("  /nix/store/%s-%s.drv" % ("0" * 32, n))
    for i, n in enumerate(names):
        say("building '/nix/store/%s-%s.drv'..." % ("0" * 32, n), 1.4)
        if fail and i == 2:
            say("error: builder for '/nix/store/%s-quickshell-config.drv' failed with exit code 1;" % ("0" * 32))
            say("       last 3 log lines:")
            say("       > shell/glances/nixos/NixosCard.qml:42: error: unknown property")
            break
    replay.join()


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
    authority = dbus.Interface(dbus.SystemBus().get_object("org.freedesktop.PolicyKit1", "/org/freedesktop/PolicyKit1/Authority"), "org.freedesktop.DBus.Mock")
    details = dbus.Dictionary({"polkit.subject-pid": str(subject), "polkit.caller-pid": str(subject)}, signature="ss")
    message = "Authentication is required to switch the system to the new configuration."
    cookie = str(authority.IslaBegin("org.example.update-sys.activate", message, details, dbus.Array([os.getuid()], signature="u")))
    deadline = time.monotonic() + 600
    while time.monotonic() < deadline:
        for r in json.loads(authority.IslaState())["requests"]:
            if r["cookie"] == cookie and r["state"] != "pending":
                return "dismissed" if r["state"].endswith("Cancelled") else r["state"]
        time.sleep(0.5)
    return "denied"


def activate(kind):
    say("activating the configuration...", 1.0)
    say("setting up /etc...", 0.8)
    say("reloading user units for aly...", 0.8)
    say("restarting the following units: quickshell.service", 1.0)
    if kind == "units":
        say("warning: the following units failed: " + ", ".join(UNITS), 0.5)
    say("removing generations older than 7 days", 0.5)


def main(args):
    if not os.environ.get("ISLA_SANDBOX_OWNED"):
        sys.exit("switch_run.py: only inside an isla-sandbox")
    signal.signal(signal.SIGTERM, lambda *_: os._exit(143))
    kind = kind_of(args)
    sock = os.path.join(os.environ["XDG_RUNTIME_DIR"], "isla", "switch.sock")
    mark(sock, '{"isla":"switch","phase":"start"}')
    build(sock, "switch-fail.jsonl" if kind == "fail" else "switch-ok.jsonl", kind == "fail")
    if kind == "fail":
        mark(sock, '{"isla":"switch","phase":"end","status":1}')
        return 1
    say("the build is done; asking for your password to activate it", 0.5)
    answer = ask_password()
    if answer != "authorized":
        # update-sys's codes: 126 dismissed, 127 not authorized.
        code = 126 if answer == "dismissed" else 127
        say("Error executing command as another user: " + ("Request dismissed" if code == 126 else "Not authorized"))
        say("nothing was switched")
        say("syncing claude MCP servers...")
        mark(sock, '{"isla":"switch","phase":"end","status":%d}' % code)
        return code
    activate(kind)
    status = 4 if kind == "units" else 0
    mark(sock, '{"isla":"switch","phase":"end","status":%d}' % status)
    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
