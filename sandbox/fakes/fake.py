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
import os
import sys

import dbus
from fakectl.network import bt, wifi, wired
from fakectl.polkit import gamemode, polkit, wait
from fakectl.power import power, session

AREAS = {
    "wifi": wifi,
    "wired": wired,
    "bt": bt,
    "power": power,
    "session": session,
    "polkit": polkit,
    "gamemode": gamemode,
    "wait": wait,
}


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
