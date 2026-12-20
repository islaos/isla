# The fake tailscaled LocalAPI request handler for tailscaled.py: status, prefs, the IPN bus watch stream and the fake's own ctl.
import json
import sys
from http.server import BaseHTTPRequestHandler

from tslib.tailnet import NET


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
