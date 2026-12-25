# The `fake polkit`, `fake gamemode` and `fake wait` areas.
import json
import os
import pwd
import sys
import time

import dbus
from fakectl.common import GAMEMODE, NAMES, POLKIT, mock, on_off, print_json, session_bus


def polkit_begin(authority, args):
    """polkitd 127 sends the agent only two details: the subject's pid and
    the caller's (here this process, as a mechanism asking polkitd would be)."""
    details = {"polkit.caller-pid": str(os.getpid())}
    if args.pid:
        details["polkit.subject-pid"] = str(args.pid)
    uids = [pwd.getpwnam(u).pw_uid for u in args.user] or [os.getuid()]
    print(
        authority.IslaBegin(
            args.name, args.message, dbus.Dictionary(details, signature="ss"), dbus.Array(uids, signature="u")
        )
    )


def polkit(bus, args):
    authority = mock(bus, POLKIT)
    if args.action == "allow":
        authority.SetAllowed(dbus.Array([args.name, *args.rest], signature="s"))
    elif args.action == "allow-all":
        authority.AllowUnknown(on_off(args.name))
    elif args.action == "begin" and args.name:
        polkit_begin(authority, args)
    elif args.action == "cancel" and args.name:
        authority.IslaCancel(args.name)
    elif args.action == "restart":
        authority.IslaRestart()
    elif args.action == "pam" and args.name in ("password", "info-first", "refuse"):
        polkit_pam(args.name)
    elif args.action == "list":
        print(json.dumps(json.loads(authority.IslaState()), indent=1))
    else:
        sys.exit(
            "fake: polkit [list] | allow ACTION... | allow-all on|off | begin ACTION [...] | cancel COOKIE | restart | pam MODE"
        )


def polkit_pam(stack):
    """The PAM stack the fake helper plays from now on (fakes/polkit/helper.py)."""
    socket = os.environ["DBUS_SYSTEM_BUS_ADDRESS"].removeprefix("unix:path=")
    sandbox = os.path.dirname(os.path.dirname(socket))
    with open(os.path.join(sandbox, "polkit-helper.mode"), "w", encoding="utf-8") as f:
        f.write(stack + "\n")


def gamemode(_bus, args):
    game = mock(session_bus(), GAMEMODE)
    if args.action in ("on", "off"):
        game.IslaGame(args.action == "on", args.name or "/usr/bin/steam")
    elif args.action != "list":
        sys.exit("fake: gamemode [list] | on [EXE] | off")
    print_json(game.IslaState())


def wait(bus, _args):
    session = session_bus()
    wanted = [(bus, n) for n in NAMES] + [(session, GAMEMODE[0])]
    deadline = time.monotonic() + 15
    missing = wanted
    while time.monotonic() < deadline:
        missing = [(b, n) for b, n in wanted if not b.name_has_owner(n)]
        if not missing:
            return
        time.sleep(0.1)
    sys.exit("fake: no owner yet for " + ", ".join(n for _, n in missing))
