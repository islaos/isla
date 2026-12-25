# The fake tailnet for tailscaled.py: this desktop, its peers and its backend state, as the LocalAPI shows them.
import contextlib
import json
import os
import socket
import threading

STATES = {"NoState": 0, "NeedsLogin": 2, "NeedsMachineAuth": 3, "Stopped": 4, "Starting": 5, "Running": 6}


def peer(n, name, os_name, online, exit_option=False):
    return {
        "ID": "n%dFAKECNTRL" % n,
        "HostName": "localhost" if os_name in ("android", "iOS") else name,
        "DNSName": name + ".example.ts.net.",
        "OS": os_name,
        "TailscaleIPs": ["100.64.0.%d" % n, "fd7a:115c:a1e0::%d" % n],
        "Online": online,
        "ExitNode": False,
        "ExitNodeOption": exit_option,
    }


class Tailnet:
    def __init__(self):
        self.lock = threading.Lock()
        self.backend = "Running"
        self.operator = os.environ.get("ISLA_FAKE_TAILSCALE_OPERATOR", "1") != "0"
        self.peers = [
            peer(2, "homelab", "linux", True, True),
            peer(3, "atlas", "linux", True),
            peer(4, "galaxy-s23", "android", True),
            peer(5, "work-mac", "macOS", True),
            peer(6, "firetv", "android", False),
            peer(7, "wsl", "linux", False),
            peer(8, "ipad", "iOS", False, True),
        ]
        self.watchers = []

    def status(self):
        running = self.backend == "Running"
        return {
            "Version": "1.102.5-fake",
            "BackendState": self.backend,
            "TailscaleIPs": ["100.101.102.103"],
            "Self": {
                "ID": "n1FAKECNTRL",
                "HostName": "desktop",
                "DNSName": "desktop.example.ts.net.",
                "OS": "linux",
                "TailscaleIPs": ["100.101.102.103"],
                "Online": running,
            },
            "CurrentTailnet": {"Name": "example.ts.net", "MagicDNSSuffix": "example.ts.net", "MagicDNSEnabled": True},
            "Peer": {"nodekey:%d" % i: dict(p, Online=p["Online"] and running) for i, p in enumerate(self.peers)},
        }

    def prefs(self):
        exit_id = next((p["ID"] for p in self.peers if p["ExitNode"]), "")
        return {
            "WantRunning": self.backend == "Running",
            "ExitNodeID": exit_id,
            "ExitNodeIP": "",
            "OperatorUser": os.environ.get("USER", "") if self.operator else "",
            "LoggedOut": False,
        }

    def edit(self, masked):
        if masked.get("WantRunningSet"):
            self.backend = "Running" if masked.get("WantRunning") else "Stopped"
        if masked.get("ExitNodeIDSet"):
            for p in self.peers:
                p["ExitNode"] = p["ID"] == masked.get("ExitNodeID")

    def ctl(self, args):
        cmd = args[0] if args else ""
        if cmd == "operator":
            self.operator = args[1] == "on"
        elif cmd == "state" and args[1] in STATES:
            self.backend = args[1]
        elif cmd == "peer":
            for p in self.peers:
                if p["DNSName"].startswith(args[1] + "."):
                    p["Online"] = args[2] == "online"
        elif cmd == "restart":
            self.end_watches()
            return
        else:
            raise ValueError("unknown: " + " ".join(args))

    def notify(self):
        line = (json.dumps({"Version": "1.102.5-fake", "State": STATES.get(self.backend, 0)}) + "\n").encode()
        for w in list(self.watchers):
            try:
                w.wfile.write(line)
                w.wfile.flush()
            except OSError:
                self.watchers.remove(w)

    def end_watches(self):
        for w in self.watchers:
            with contextlib.suppress(OSError):
                w.connection.shutdown(socket.SHUT_RDWR)
        self.watchers = []


NET = Tailnet()
