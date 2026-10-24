#!/usr/bin/env python3
# Replays a recorded NixOS switch into isla-system's switch socket for isla-sandbox: the start marker, nix's internal-json log, a pause for the activation, and the end marker.
"""Replay a switch, standard library only.

switch.py SOCKET [ok|units|fail|chain|eval] [--speed N] [--evaluate S] [--activate S]

Sends what the user's `switch` sends (packages/isla-system/PROTOCOL.md,
"NixOS switch"): `{"isla":"switch","phase":"start"}` on its own connection,
then a recorded `nix build` log (switch/switch-ok.jsonl or
switch-fail.jsonl, each line `<ms> <json>`, recorded with
`--option json-log-path` from a trivial derivation) on a second connection,
opened S seconds (--evaluate, default 1.5) before its first line, its
timing stretched N times (default 40, about 4 s of building), then S
seconds (--activate, default 2) of "activation" with no connection, and
the end marker. `ok` ends with status 0, `units` replays the same log and
ends with 4 (switched, some units failed); `fail` (the top derivation
fails), `chain` (a leaf fails under two parents) and `eval` (an
evaluation error thrown deep in a call chain, its stack frames first, as
nix 2.34 logs it) end with 1. Never runs nix.
"""

import os
import socket
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
# kind -> (fixture, end status)
KINDS = {"ok": ("ok", 0), "units": ("ok", 4), "fail": ("fail", 1), "chain": ("chain", 1), "eval": ("eval", 1)}


def send_line(path, line):
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(path)
        s.sendall((line + "\n").encode())


def replay(path, fixture, speed, evaluate):
    with socket.socket(socket.AF_UNIX) as s, open(fixture) as lines:
        s.connect(path)
        time.sleep(evaluate)
        start = time.monotonic()
        for line in lines:
            ms, _, record = line.partition(" ")
            wait = start + int(ms) * speed / 1000 - time.monotonic()
            if wait > 0:
                time.sleep(wait)
            s.sendall(record.encode())


def main(args):
    if not args or args[0].startswith("-"):
        sys.exit(__doc__)
    path, kind, speed, evaluate, activate = args[0], "ok", 40.0, 1.5, 2.0
    rest = args[1:]
    while rest:
        arg = rest.pop(0)
        if arg in KINDS:
            kind = arg
        elif arg == "--speed":
            speed = float(rest.pop(0))
        elif arg == "--evaluate":
            evaluate = float(rest.pop(0))
        elif arg == "--activate":
            activate = float(rest.pop(0))
        else:
            sys.exit(__doc__)
    send_line(path, '{"isla":"switch","phase":"start"}')
    fixture, status = KINDS[kind]
    replay(path, os.path.join(HERE, "switch", "switch-%s.jsonl" % fixture), speed, evaluate)
    time.sleep(activate if status in (0, 4) else 0)
    send_line(path, '{"isla":"switch","phase":"end","status":%d}' % status)


if __name__ == "__main__":
    main(sys.argv[1:])
