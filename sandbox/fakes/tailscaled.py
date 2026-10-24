#!/usr/bin/env python3
# A fake tailscaled LocalAPI on a Unix socket for isla-sandbox: status, prefs, the IPN bus watch stream and prefs changes, plus `ctl` to move its state.
"""Fake tailscaled LocalAPI, standard library only.

serve SOCKET   answer /localapi/v0/status, /prefs (GET and PATCH) and
               /watch-ipn-bus (HTTP/1.0, one JSON line per change) as
               tailscaled 1.102 does, from a made up tailnet: this desktop,
               four peers online (one an exit node) and three offline.
               PATCH /prefs needs the operator (ISLA_FAKE_TAILSCALE_OPERATOR=0
               starts without one: HTTP 403, as for a user who is not).
ctl SOCKET CMD changes it: `operator on|off`, `state Running|Stopped|
               NeedsLogin|NeedsMachineAuth`, `peer NAME online|offline`,
               `restart` (ends every watch stream, as a restarting daemon).
"""

import json
import os
import socket
import socketserver
import sys
import threading
from http.server import BaseHTTPRequestHandler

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
            "Self": {"ID": "n1FAKECNTRL", "HostName": "desktop", "DNSName": "desktop.example.ts.net.",
                     "OS": "linux", "TailscaleIPs": ["100.101.102.103"], "Online": running},
            "CurrentTailnet": {"Name": "example.ts.net", "MagicDNSSuffix": "example.ts.net", "MagicDNSEnabled": True},
            "Peer": {"nodekey:%d" % i: dict(p, Online=p["Online"] and running) for i, p in enumerate(self.peers)},
        }

    def prefs(self):
        exit_id = next((p["ID"] for p in self.peers if p["ExitNode"]), "")
        return {"WantRunning": self.backend == "Running", "ExitNodeID": exit_id, "ExitNodeIP": "",
                "OperatorUser": os.environ.get("USER", "") if self.operator else "", "LoggedOut": False}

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
            try:
                w.connection.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
        self.watchers = []


NET = Tailnet()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"

    def log_message(self, fmt, *args):
        sys.stderr.write("tailscaled-fake: " + (fmt % args) + "\n")

    def reply(self, code, body):
        data = (body if isinstance(body, str) else json.dumps(body)).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def body(self):
        return json.loads(self.rfile.read(int(self.headers.get("Content-Length") or 0)) or b"{}")

    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/localapi/v0/watch-ipn-bus":
            return self.watch()
        with NET.lock:
            if path == "/localapi/v0/status":
                return self.reply(200, NET.status())
            if path == "/localapi/v0/prefs":
                return self.reply(200, NET.prefs())
        self.reply(404, "not found\n")

    def watch(self):
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        with NET.lock:
            NET.watchers.append(self)
            NET.notify()
        # Held open until the client leaves or `restart` shuts it.
        while self.rfile.read(1):
            pass
        with NET.lock:
            if self in NET.watchers:
                NET.watchers.remove(self)

    def do_PATCH(self):
        if self.path != "/localapi/v0/prefs":
            return self.reply(404, "not found\n")
        with NET.lock:
            if not NET.operator:
                return self.reply(403, "Access denied: prefs write access denied\n")
            NET.edit(self.body())
            NET.notify()
            self.reply(200, NET.prefs())

    def do_POST(self):
        if self.path != "/isla-fake/ctl":
            return self.reply(404, "not found\n")
        with NET.lock:
            try:
                NET.ctl(self.body())
            except (ValueError, IndexError) as error:
                return self.reply(400, str(error) + "\n")
            NET.notify()
        self.reply(200, "{}")


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def serve(path):
    if os.path.exists(path):
        os.unlink(path)
    with Server(path, Handler) as server:
        os.chmod(path, 0o666)
        server.serve_forever()


def ctl(path, args):
    body = json.dumps(args).encode()
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(path)
        s.sendall(b"POST /isla-fake/ctl HTTP/1.0\r\nHost: local-tailscaled.sock\r\nContent-Length: %d\r\n\r\n" % len(body) + body)
        answer = b"".join(iter(lambda: s.recv(4096), b""))
    status = answer.split(b"\r\n", 1)[0]
    if b" 200 " not in status:
        sys.exit("tailscaled-fake: " + answer.split(b"\r\n\r\n", 1)[-1].decode().strip())


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "serve":
        serve(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "ctl":
        ctl(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)
