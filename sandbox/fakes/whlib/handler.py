# The fake Wallhaven's HTTP handler: routing, the search, the control endpoints and request counting.

import json
import time
from http.server import BaseHTTPRequestHandler
from urllib.parse import parse_qs, urlsplit

from wallhaven_art import BY_ID, image
from wallhaven_search import search
from whlib.full import FullMixin
from whlib.state import ELSEWHERE, FULL_PATH, KEY, MODES, STATE, THUMB_PATH


class Handler(FullMixin, BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def address_string(self):
        return "unix"

    def log_message(self, fmt, *args):
        pass

    def log_request(self, code="-", size="-"):
        host = self.headers.get("Host", "") if getattr(self, "headers", None) else ""
        parts = urlsplit(getattr(self, "path", ""))
        # The search's query (never a key: that travels in a header) shows
        # which filters the helper sent.
        query = "?" + parts.query if parts.path.endswith("/search") and parts.query else ""
        print(
            "wallhaven-fake: %s %s%s%s %s" % (getattr(self, "command", "-"), host, parts.path, query, code), flush=True
        )

    def head(self, code, kind, length=None, close=False):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        if length is not None:
            self.send_header("Content-Length", str(length))
        if close:
            self.send_header("Connection", "close")
            self.close_connection = True
        self.end_headers()

    def reply(self, code, body, kind="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.head(code, kind, len(data))
        self.wfile.write(data)

    def do_GET(self):
        url = urlsplit(self.path)
        try:
            self.route(url.path, parse_qs(url.query))
        except (BrokenPipeError, ConnectionResetError):
            self.close_connection = True

    def route(self, path, params):
        if path.startswith("/_fake/"):
            return self.control(path[len("/_fake/") :], params)
        self.watch(path)
        with STATE.lock:
            mode = STATE.mode
        if mode == "redirect":
            self.send_response(302)
            self.send_header("Location", ELSEWHERE + path)
            self.send_header("Content-Length", "0")
            return self.end_headers()
        if path == "/api/v1/search":
            return self.search(params)
        thumb, full = THUMB_PATH.match(path), FULL_PATH.match(path)
        wid = (thumb or full).group(1) if thumb or full else None
        if wid not in BY_ID:
            return self.reply(404, {"error": "Not Found"})
        if thumb:
            STATE.count("thumb")
            with STATE.lock:
                late = STATE.delays.get("thumb", 0)
            time.sleep(late / 10)
            return self.reply(200, image(wid, False), "image/png")
        STATE.count("full")
        self.full(wid)

    def watch(self, path):
        """Counts a request for another host, or with the key off the API."""
        host = self.headers.get("Host", "")
        if host != "wallhaven.cc" and not host.endswith(".wallhaven.cc"):
            STATE.count("foreign")
        if self.headers.get("X-API-Key") is not None and not (host == "wallhaven.cc" and path.startswith("/api/")):
            STATE.count("keyOutsideApi")

    def search(self, params):
        STATE.count("search")
        key = self.headers.get("X-API-Key")
        if key is not None and key != KEY:
            return self.reply(401, {"error": "Unauthorized"})
        page = params.get("page", ["1"])[0]
        with STATE.lock:
            delay = STATE.delays.get(params.get("sorting", [""])[0], 0)
            throttled = STATE.throttle and page.isdigit() and int(page) >= STATE.throttle
        time.sleep(delay)
        if throttled:
            return self.reply(429, {"error": "Too Many Requests"})
        self.reply(200, search(params, key == KEY))

    def control(self, what, params):
        def arg(name):
            return params.get(name, [""])[0]

        with STATE.lock:
            if what == "mode" and arg("set") in MODES:
                STATE.mode = arg("set")
            elif what == "delay" and arg("seconds").isdigit():
                STATE.delays[arg("sorting")] = int(arg("seconds"))
            elif what == "throttle":
                STATE.throttle = int(arg("page")) if arg("page").isdigit() else 0
            elif what != "stats":
                return self.reply(400, {"error": "modes: " + ", ".join(MODES)})
            state = {**STATE.counts, "mode": STATE.mode, "delays": STATE.delays, "throttle": STATE.throttle}
        self.reply(200, state)
