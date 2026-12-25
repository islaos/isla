#!/usr/bin/env python3
# A stand-in for rclone with two fake Google Drive accounts, so Isla Files' Drive can be tried in the sandbox without Google.
"""Usage: ISLA_RCLONE=tools/drive/fake_rclone.py (isla-sandbox sets it), then rclone's own commands:
  version, listremotes [--long], config dump|file|create NAME drive k=v...|reconnect REMOTE: [--auto-confirm]|delete NAME,
  about REMOTE: [--json], lsjson REMOTE:PATH [-R] [--dirs-only|--files-only|--stat], mkdir REMOTE:PATH,
  copy|copyto|sync SRC DST [--dry-run] [--use-json-log] [--stats 1s] [-v] [--backup-dir REMOTE:PATH] [--max-delete N]
  [--max-transfer SIZE [--cutoff-mode hard]] (a local SRC's real bytes land in the fake Drive; a copy into a local DST
  is instant; past SIZE it stops with rclone's error and exit 8), cat [--count N] REMOTE:PATH,
  RCLONE_BASEURL=/TOKEN serve http REMOTE: --addr 127.0.0.1:0 [--read-only] (or --baseurl /TOKEN; byte ranges; 404
  outside /TOKEN/).
State lives in $ISLA_FAKE_DRIVE (default $XDG_RUNTIME_DIR/isla-fake-drive), seeded on first use with gdrive-pessoal
and gdrive-trabalho. Each call is appended to calls.log there. Switches (REMOTE may be * for every remote):
  ctl signedOut|offline|uploadLimit|denied REMOTE on|off   calls fail with rclone's text (invalid_grant; no such host;
                                                          userRateLimitExceeded after 40% of a run; sign in refused)
  ctl seconds N         a copy or sync takes about N seconds whatever its size (default 30, 0 is instant)
  ctl plant REMOTE:PATH N   N files there, as if put in Drive from elsewhere (a Mirror's dry run then removes them)
  ctl status            the switches; ctl reset   delete the state and seed it again
"""

import os
import pathlib
import shlex
import sys
import time

# The modules sit beside this file, read-only in the sandbox's store copy: no __pycache__.
sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "lib"))

import auth  # noqa: E402
import listing  # noqa: E402
import run  # noqa: E402
import serve  # noqa: E402
import state  # noqa: E402
from log import Log  # noqa: E402

VERSION = """rclone v1.68.2
- os/version: nixos 25.05 (64 bit)
- os/kernel: 6.12.0 (x86_64)
- os/type: linux
- os/arch: amd64
- go/version: go1.23.4
- go/linking: static
- go/tags: none"""

# Flags that take a value as the next word; any other flag is a switch.
VALUE_FLAGS = {
    "--stats",
    "--stats-log-level",
    "--backup-dir",
    "--max-delete",
    "--config",
    "--transfers",
    "--checkers",
    "--log-level",
    "--log-file",
    "--files-from",
    "--include",
    "--exclude",
    "--filter",
    "--max-depth",
    "--drive-chunk-size",
    "--bwlimit",
    "--retries",
    "--low-level-retries",
    "--contimeout",
    "--timeout",
    "--suffix",
    "--user-agent",
    "--tpslimit",
    "--max-age",
    "--min-age",
    "--max-size",
    "--min-size",
    "--order-by",
    "--addr",
    "--baseurl",
    "--vfs-cache-mode",
    "--count",
    "--offset",
    "--max-transfer",
    "--cutoff-mode",
}


def parse(argv: list):
    words, flags, i = [], {}, 0
    while i < len(argv):
        a = argv[i]
        if a.startswith("--") and "=" in a:
            k, _, v = a.partition("=")
            flags[k] = v
        elif a in VALUE_FLAGS:
            flags[a] = argv[i + 1] if i + 1 < len(argv) else ""
            i += 1
        elif a.startswith("-") and len(a) > 1:
            flags[a] = True
        else:
            words.append(a)
        i += 1
    return words, flags


def ctl_switch(kind: str, remote: str, on: str) -> None:
    s = state.settings()
    names = [r for r in s.get(kind, []) if r != remote]
    s[kind] = names + [remote] if on == "on" else names
    state.save("switches.json", s)


def ctl_plant(spec: str, count: int) -> None:
    remote, rel = state.split(spec)
    if remote not in state.remotes():
        raise SystemExit(f"no remote {remote!r}")
    for n in range(1, count + 1):
        state.put_file(state.resolve(remote, rel) / f"only-in-drive-{n:03d}.txt", 2048 + n, time.time() - 86400)


def ctl(args: list) -> None:
    if args[:1] == ["reset"]:
        return state.reset()
    state.ensure()
    if args[:1] == ["status"]:
        s = state.settings()
        for key in (*state.SWITCHES, "seconds"):
            print(f"{key}: {s.get(key, 30 if key == 'seconds' else [])}")
    elif len(args) == 3 and args[0] in state.SWITCHES and args[2] in ("on", "off"):
        ctl_switch(args[0], args[1].rstrip(":"), args[2])
    elif len(args) == 2 and args[0] == "seconds":
        state.save("switches.json", {**state.settings(), "seconds": float(args[1])})
    elif len(args) == 3 and args[0] == "plant":
        ctl_plant(args[1], int(args[2]))
    else:
        raise SystemExit(__doc__)


COMMANDS = {
    "listremotes": auth.listremotes,
    "config": auth.config,
    "about": listing.about,
    "lsjson": listing.lsjson,
    "mkdir": listing.mkdir,
    "cat": serve.cat,
    "serve": serve.serve,
}


def main(argv: list) -> None:
    if argv[:1] == ["ctl"]:
        return ctl(argv[1:])
    words, flags = parse(argv)
    if not words or words[0] == "version" or "--version" in flags:
        print(VERSION)
        return
    state.ensure()
    with open(state.home() / "calls.log", "a") as f:
        f.write(f"{time.strftime('%H:%M:%S')} {os.getpid()} {shlex.join(argv)}\n")
    log = Log(flags)
    cmd = words[0]
    if cmd in ("copy", "copyto", "sync"):
        return run.transfer(log, cmd, words[1:], flags)
    if cmd not in COMMANDS:
        log.fatal(
            "execute",
            f'unknown command "{cmd}" for "rclone" (the fake knows {", ".join([*COMMANDS, "copy", "copyto", "sync"])})',
        )
    COMMANDS[cmd](log, words[1:], flags)


if __name__ == "__main__":
    main(sys.argv[1:])
