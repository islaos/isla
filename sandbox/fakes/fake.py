#!/usr/bin/env python3
# Drives the sandbox's fake system services (Wi-Fi, Bluetooth, power profiles, logind, polkit, GameMode) on its private buses: `isla-sandbox fake AREA ...`.
#
# Usage (isla-sandbox runs it with the sandbox's environment):
#   fake wifi [list] | add SSID [--strength N] [--psk PSK] [--known] [--eap | --unreachable]
#           | strength SSID N | remove SSID
#   fake wired [list] | plug [--speed MBPS] | unplug
#   fake bt [list] | add NAME [--kind K] [--paired] [--connected] [--battery N] [--code N]
#           [--io IO] [--legacy] | type NAME [--code N] | cancel NAME | ask NAME authorize|service
#           | remove NAME | agents
#   fake power [get] | set PROFILE | hold PROFILE APP_ID [REASON] | release COOKIE
#   fake session [get] | lock | unlock | idle on|off | active on|off | locked-hint on|off
#           | sleep on|off | auth on|off | display on|off
#           (auth: power actions ask the fake polkit first; display: the user's Display, a session appearing late)
#   fake polkit [list] | allow ACTION... | allow-all on|off | cancel COOKIE | restart
#           | pam password|info-first|refuse
#           | begin ACTION [--message M] [--pid PID] [--user NAME]...
#   fake gamemode [list] | on [EXE] | off    (EXE defaults to /usr/bin/steam; on the session bus)
#   fake wait    (start uses it: waits until every fake owns its bus name)
# Refuses to run unless DBUS_SYSTEM_BUS_ADDRESS is a sandbox's own bus, and
# for gamemode and wait DBUS_SESSION_BUS_ADDRESS too.
import argparse
import json
import os
import pwd
import sys
import time

import dbus

MOCK = "org.freedesktop.DBus.Mock"
PROPS = "org.freedesktop.DBus.Properties"
NM = ("org.freedesktop.NetworkManager", "/org/freedesktop")
BLUEZ = ("org.bluez", "/")
PPD = ("org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles")
LOGIND = ("org.freedesktop.login1", "/org/freedesktop/login1")
POLKIT = ("org.freedesktop.PolicyKit1", "/org/freedesktop/PolicyKit1/Authority")
NAMES = [NM[0], BLUEZ[0], PPD[0], LOGIND[0], POLKIT[0], "org.freedesktop.UPower"]
GAMEMODE = ("com.feralinteractive.GameMode", "/com/feralinteractive/GameMode")


def session_bus():
    if "/tmp/isla-" not in os.environ.get("DBUS_SESSION_BUS_ADDRESS", ""):
        sys.exit("fake: no sandbox session bus")
    return dbus.SessionBus()


def mock(bus, where):
    return dbus.Interface(bus.get_object(*where), MOCK)


def on_off(value):
    if value not in ("on", "off"):
        sys.exit("fake: expected on or off")
    return value == "on"


def print_json(text):
    data = json.loads(text)
    for item in data if isinstance(data, list) else [data]:
        print(json.dumps(item, ensure_ascii=False))


def wifi(bus, args):
    nm = mock(bus, NM)
    if args.action == "add":
        kind = "eap" if args.eap else "unreachable" if args.unreachable else ""
        nm.IslaAddNetwork(args.name, dbus.Byte(args.strength), args.psk, args.known, kind)
    elif args.action == "strength":
        nm.IslaSetStrength(args.name, dbus.Byte(int(args.rest[0]) if args.rest else args.strength))
    elif args.action == "remove":
        nm.IslaRemoveNetwork(args.name)
    print_json(nm.IslaState())


def wired(bus, args):
    nm = mock(bus, NM)
    if args.action not in ("list", "plug", "unplug"):
        sys.exit("fake: wired [list] | plug [--speed MBPS] | unplug")
    print_json(nm.IslaWired("" if args.action == "list" else args.action, dbus.UInt32(args.speed)))


def bt(bus, args):
    bluez = mock(bus, BLUEZ)
    if args.action == "add":
        bluez.IslaAddDevice(args.name, args.kind, args.paired, args.connected, args.battery, args.code, args.io, args.legacy)
    elif args.action == "type":
        bluez.IslaType(args.name, args.code)
    elif args.action == "cancel":
        bluez.IslaCancel(args.name)
    elif args.action == "ask":
        bluez.IslaAsk(args.name, args.rest[0] if args.rest else "")
    elif args.action == "remove":
        bluez.IslaRemoveDevice(args.name)
    elif args.action == "agents":
        print_json(bluez.IslaAgents())
        return
    print_json(bluez.IslaState())


def power(bus, args):
    obj = bus.get_object(*PPD)
    iface = PPD[0]
    if args.action == "set":
        obj.Set(iface, "ActiveProfile", dbus.String(args.name), dbus_interface=PROPS)
    elif args.action == "hold":
        reason = " ".join(args.rest) or "Held from the sandbox"
        print(int(obj.HoldProfile(args.name, reason, args.rest_app, dbus_interface=iface)))
        return
    elif args.action == "release":
        obj.ReleaseProfile(dbus.UInt32(int(args.name)), dbus_interface=iface)
    holds = obj.Get(iface, "ActiveProfileHolds", dbus_interface=PROPS)
    print(json.dumps({"profile": str(obj.Get(iface, "ActiveProfile", dbus_interface=PROPS)), "holds": [{str(k): str(v) for k, v in h.items()} for h in holds]}))


SESSION_FLAGS = {"idle": "IdleHint", "active": "Active", "locked-hint": "LockedHint"}


def session(bus, args):
    login = mock(bus, LOGIND)
    if args.action in ("lock", "unlock"):
        login.IslaLock(args.action == "lock")
    elif args.action in SESSION_FLAGS:
        login.IslaSetSession(SESSION_FLAGS[args.action], on_off(args.name))
    elif args.action == "sleep":
        login.IslaPrepareForSleep(on_off(args.name))
    elif args.action == "auth":
        login.IslaAskAuth(on_off(args.name))
    elif args.action == "display":
        login.IslaDisplay(on_off(args.name))
    print_json(login.IslaState())


def polkit_begin(authority, args):
    """polkitd 127 sends the agent only two details: the subject's pid and
    the caller's (here this process, as a mechanism asking polkitd would be)."""
    details = {"polkit.caller-pid": str(os.getpid())}
    if args.pid:
        details["polkit.subject-pid"] = str(args.pid)
    uids = [pwd.getpwnam(u).pw_uid for u in args.user] or [os.getuid()]
    print(authority.IslaBegin(args.name, args.message, dbus.Dictionary(details, signature="ss"), dbus.Array(uids, signature="u")))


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
        sys.exit("fake: polkit [list] | allow ACTION... | allow-all on|off | begin ACTION [...] | cancel COOKIE | restart | pam MODE")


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


AREAS = {"wifi": wifi, "wired": wired, "bt": bt, "power": power, "session": session, "polkit": polkit, "gamemode": gamemode, "wait": wait}


def parser():
    p = argparse.ArgumentParser(prog="isla-sandbox fake")
    p.add_argument("area", choices=list(AREAS))
    p.add_argument("action", nargs="?", default="list")
    p.add_argument("name", nargs="?", default="")
    p.add_argument("rest", nargs="*")
    p.add_argument("--strength", type=int, default=70)
    p.add_argument("--psk", default="")
    p.add_argument("--speed", type=int, default=1000)
    p.add_argument("--known", action="store_true")
    p.add_argument("--eap", action="store_true")
    p.add_argument("--unreachable", action="store_true")
    p.add_argument("--kind", default="headphones")
    p.add_argument("--paired", action="store_true")
    p.add_argument("--connected", action="store_true")
    p.add_argument("--battery", type=int, default=-1)
    p.add_argument("--code", type=int, default=-1)
    p.add_argument("--io", default="")
    p.add_argument("--legacy", action="store_true")
    p.add_argument("--message", default="Authentication is required to restart 'bluetooth.service'.")
    p.add_argument("--pid", type=int, default=0)
    p.add_argument("--user", action="append", default=[])
    return p


def main():
    address = os.environ.get("DBUS_SYSTEM_BUS_ADDRESS", "")
    if "/tmp/isla-" not in address:
        sys.exit("fake: no sandbox system bus (start the sandbox with --with-system-fakes)")
    args = parser().parse_args()
    if args.area == "power" and args.action == "hold":
        if not args.rest:
            sys.exit("fake: power hold PROFILE APP_ID [REASON]")
        args.rest_app, args.rest = args.rest[0], args.rest[1:]
    bus = None if args.area == "gamemode" else dbus.SystemBus()
    try:
        AREAS[args.area](bus, args)
    except dbus.exceptions.DBusException as e:
        sys.exit(f"fake: {e.get_dbus_message()}")


if __name__ == "__main__":
    main()
