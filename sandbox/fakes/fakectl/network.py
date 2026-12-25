# The `fake wifi`, `fake wired` and `fake bt` areas.
import sys

import dbus
from fakectl.common import BLUEZ, NM, mock, print_json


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
        bluez.IslaAddDevice(
            args.name, args.kind, args.paired, args.connected, args.battery, args.code, args.io, args.legacy
        )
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
