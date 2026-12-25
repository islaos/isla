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

import contextlib
import os
import signal
import sys

import switch
from swrun.auth import ask_password
from swrun.steps import activate, build, say

KINDS = ("ok", "units", "fail")


def mark(sock, line):
    """A marker into the socket; a restarted isla-system may have lost it
    for a moment, and the real script carries on without it too."""
    with contextlib.suppress(OSError):
        switch.send_line(sock, line)


def kind_of(args):
    if args and args[0] in KINDS:
        return args[0]
    try:
        with open(os.path.join(os.environ["ISLA_SANDBOX_OWNED"], "switch-run.mode"), encoding="utf-8") as f:
            mode = f.read().strip()
    except OSError:
        return "ok"
    return mode if mode in KINDS else "ok"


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
