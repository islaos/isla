# The steps of a fake switch for switch_run.py: plain progress lines, the build with nix's recorded log replayed into the socket, and the activation.
import contextlib
import os
import threading
import time

import switch

UNITS = ["bluetooth.service", "nordvpnd.service"]


def say(line, wait=0.0):
    print(line, flush=True)
    if wait:
        time.sleep(wait)


def replay_quietly(*args):
    with contextlib.suppress(OSError):
        switch.replay(*args)


def build(sock, fixture, fail):
    """The build: nix's recorded log into the socket on a thread, while
    stdout gets the lines nixos-rebuild and nix print without a terminal."""
    replay = threading.Thread(
        target=replay_quietly, args=(sock, os.path.join(switch.HERE, "switch", fixture), 120.0, 2.0), daemon=True
    )
    replay.start()
    say("building the system configuration...", 1.0)
    say("evaluating flake .#nixosConfigurations.desk", 1.5)
    names = [
        "isla-shell",
        "isla-system-0.4.0",
        "quickshell-config",
        "unit-quickshell.service",
        "home-manager-files",
        "etc",
        "system-path",
    ]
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


def activate(kind):
    say("activating the configuration...", 1.0)
    say("setting up /etc...", 0.8)
    say("reloading user units for aly...", 0.8)
    say("restarting the following units: quickshell.service", 1.0)
    if kind == "units":
        say("warning: the following units failed: " + ", ".join(UNITS), 0.5)
    say("removing generations older than 7 days", 0.5)
