# The `fake power` and `fake session` areas.
import json

import dbus
from fakectl.common import LOGIND, PPD, PROPS, mock, on_off, print_json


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
    print(
        json.dumps(
            {
                "profile": str(obj.Get(iface, "ActiveProfile", dbus_interface=PROPS)),
                "holds": [{str(k): str(v) for k, v in h.items()} for h in holds],
            }
        )
    )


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
