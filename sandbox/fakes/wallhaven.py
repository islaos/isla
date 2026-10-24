#!/usr/bin/env python3
# A fake Wallhaven (API search, thumbnails, full images) on a Unix socket for isla-sandbox, with switchable download failures, plus `ctl` to switch them.
"""Fake Wallhaven, standard library only.

serve SOCKET          HTTP/1.1 on a Unix socket, reached by isla-system's curl
                      through --unix-socket (Host wallhaven.cc, th.wallhaven.cc,
                      w.wallhaven.cc). GET /api/v1/search answers like
                      wallhaven.cc's API from a made up catalogue of 60
                      wallpapers (wallhaven_art.py); NSFW entries only with
                      `X-API-Key: fakekey12345678`, any other key is HTTP 401.
                      Thumbs (/lg/xx/ID.jpg) and full images
                      (/full/xx/wallhaven-ID.EXT) are PNGs drawn on demand.
ctl SOCKET mode NAME  how full images fail: ok, slow (headers, then 40 s of
                      nothing), html, lie (image/jpeg holding HTML), huge
                      (Content-Length 60 MB of zeros), chunked-huge (60 MB of
                      zeros, chunked), error (HTTP 500); redirect answers
                      every path (the API, thumbs, full images) with a 302 to
                      another host.
ctl SOCKET delay SORTING SECONDS   searches with that sorting answer late
                      (0 clears it): two searches can finish out of order.
                      `delay thumb TENTHS` slows every thumb by TENTHS of a
                      second, as a real network: the thumb queue matters.
ctl SOCKET throttle PAGE|off       searches of that page and later answer
                      HTTP 429, as Wallhaven's rate limit.
ctl SOCKET stats      request counts by kind (search, thumb, full), requests
                      that named another host (`foreign`) or carried the key
                      outside the API (`keyOutsideApi`), and the settings.
"""

import json
import os
import re
import socket
import socketserver
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler
from urllib.parse import parse_qs, urlsplit

from wallhaven_art import BY_ID, image
from wallhaven_search import search

KEY = "fakekey12345678"
MODES = ["ok", "slow", "html", "lie", "huge", "chunked-huge", "error", "redirect"]
ELSEWHERE = "http://wallhaven.cc.example.net"
HUGE = 60 * 1024 * 1024
HTML = b"<!DOCTYPE html><html><body><h1>Wallhaven</h1><p>Not an image.</p></body></html>\n"
THUMB_PATH = re.compile(r"^/(?:lg|orig|small)/[a-z0-9]{2}/([a-z0-9]+)\.jpg$")
FULL_PATH = re.compile(r"^/full/[a-z0-9]{2}/wallhaven-([a-z0-9]+)\.(?:png|jpg)$")


class State:
    def __init__(self):
        self.lock = threading.Lock()
        self.mode = "ok"
        self.delays = {}
        self.throttle = 0
        self.counts = {"search": 0, "thumb": 0, "full": 0, "foreign": 0, "keyOutsideApi": 0}

    def count(self, kind):
        with self.lock:
            self.counts[kind] += 1


STATE = State()


class Handler(BaseHTTPRequestHandler):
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
        print("wallhaven-fake: %s %s%s%s %s" % (getattr(self, "command", "-"), host, parts.path, query, code), flush=True)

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

    def full(self, wid):
        with STATE.lock:
            mode = STATE.mode
        if mode == "ok":
            return self.reply(200, image(wid, True), "image/png")
        if mode == "html":
            return self.reply(200, HTML, "text/html; charset=utf-8")
        if mode == "lie":
            return self.reply(200, HTML, "image/jpeg")
        if mode == "error":
            return self.reply(500, {"error": "Internal Server Error"})
        if mode == "slow":
            data = image(wid, True)
            self.head(200, "image/png", len(data), close=True)
            self.wfile.flush()
            time.sleep(40)
            return self.wfile.write(data)
        self.zeros(mode == "chunked-huge")

    def zeros(self, chunked):
        """60 MB of zeros, with a Content-Length or chunked."""
        if chunked:
            self.send_response(200)
            self.send_header("Content-Type", "image/png")
            self.send_header("Transfer-Encoding", "chunked")
            self.send_header("Connection", "close")
            self.close_connection = True
            self.end_headers()
        else:
            self.head(200, "image/png", HUGE, close=True)
        block = bytes(64 * 1024)
        for _ in range(HUGE // len(block)):
            self.wfile.write(b"%x\r\n%s\r\n" % (len(block), block) if chunked else block)
        if chunked:
            self.wfile.write(b"0\r\n\r\n")


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def serve(path):
    if os.path.exists(path):
        os.unlink(path)
    with Server(path, Handler) as server:
        os.chmod(path, 0o666)
        print("wallhaven-fake: serving on " + path, flush=True)
        server.serve_forever()


def ctl(path, args):
    if args[:1] == ["mode"] and len(args) == 2:
        target = "/_fake/mode?set=" + args[1]
    elif args[:1] == ["delay"] and len(args) == 3:
        target = "/_fake/delay?sorting=%s&seconds=%s" % (args[1], args[2])
    elif args[:1] == ["throttle"] and len(args) == 2:
        target = "/_fake/throttle?page=" + args[1]
    elif args == ["stats"]:
        target = "/_fake/stats"
    else:
        sys.exit("usage: wallhaven.py ctl SOCKET mode NAME | delay SORTING SECONDS | throttle PAGE|off | stats")
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(path)
        s.sendall(b"GET %s HTTP/1.1\r\nHost: wallhaven.cc\r\nConnection: close\r\n\r\n" % target.encode())
        answer = b"".join(iter(lambda: s.recv(4096), b""))
    head, _, body = answer.partition(b"\r\n\r\n")
    if b" 200 " not in head.split(b"\r\n", 1)[0]:
        sys.exit("wallhaven-fake: " + body.decode().strip())
    print(body.decode().strip())


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "serve":
        serve(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "ctl":
        ctl(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)
