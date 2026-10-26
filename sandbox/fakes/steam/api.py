#!/usr/bin/env python3
# A fake Steam (the Web API's IPublishedFileService/QueryFiles and the Workshop preview CDN) on a Unix socket for isla-sandbox, with switchable failures, plus `ctl` to switch them.
"""Fake Steam Web API and preview CDN, standard library only.

serve SOCKET          HTTP/1.1 on a Unix socket, reached by isla-system's curl
                      through --unix-socket. Host api.steampowered.com answers
                      GET /IPublishedFileService/QueryFiles/v1/ like Steam from
                      500 made up Wallpaper Engine items (catalogue.py), only
                      with key=0123456789ABCDEF0123456789ABCDEF (any other key,
                      or none, is Steam's HTTP 403 page). Host
                      images.steamusercontent.com (or
                      steamuserimages-a.akamaihd.net) answers /ugc/N/HEX/ with
                      the item's preview, a JPEG, PNG or GIF (art.py).
ctl SOCKET mode NAME  ok; error (HTTP 500 everywhere); redirect (a 302 to
                      another host everywhere); previews only: html, lie
                      (image/jpeg holding HTML), huge (3 MiB), giant (a
                      9000x9000 header).
ctl SOCKET filter off|on   off: the API ignores requiredtags and excludedtags
                      (isla-system's own filter must hold).
ctl SOCKET delay SORT SECONDS   searches of that sort (trend, popular,
                      recent, or a query_type number) answer late; `delay
                      preview TENTHS` slows every preview. 0 clears it.
ctl SOCKET throttle PAGE|off    searches of that page and later answer 429.
ctl SOCKET stats      request counts (search, preview, forbidden, foreign:
                      another host or path, keyOutsideApi: the key anywhere
                      but the API's query, always 0) and the settings.
The log (stdout) never holds the key.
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
from urllib.parse import parse_qs, unquote, urlsplit

from art import draw, giant
from catalogue import PREVIEWS, query

KEY = "0123456789ABCDEF0123456789ABCDEF"
API_HOST = "api.steampowered.com"
API_PATH = "/IPublishedFileService/QueryFiles/v1/"
IMAGE_HOSTS = ("images.steamusercontent.com", "steamuserimages-a.akamaihd.net")
MODES = ["ok", "error", "redirect", "html", "lie", "huge", "giant"]
SORTS = {"trend": "3", "popular": "9", "recent": "1"}
ELSEWHERE = "http://steamcommunity.com.example.net"
HUGE = 3 * 1024 * 1024
HTML = b"<!DOCTYPE html><html><body><h1>Steam Community</h1><p>Not an image.</p></body></html>\n"
FORBIDDEN = (
    b"<html><head><title>Forbidden</title></head><body><h1>Forbidden</h1>Access is denied. "
    b"Retrying will not help. Please verify your <pre>key=</pre> parameter.</body></html>"
)


class State:
    def __init__(self):
        self.lock = threading.Lock()
        self.mode = "ok"
        self.filtered = True
        self.delays = {}
        self.throttle = 0
        self.counts = {"search": 0, "preview": 0, "forbidden": 0, "foreign": 0, "keyOutsideApi": 0}

    def count(self, kind):
        with self.lock:
            self.counts[kind] += 1


STATE = State()
_IMAGES = {}


def redact(text):
    return re.sub(r"(^|[?&])key=[^&]*", r"\1key=REDACTED", text).replace(KEY, "REDACTED")


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def version_string(self):
        return "nginx"

    def address_string(self):
        return "unix"

    def log_message(self, fmt, *args):
        pass

    def log_request(self, code="-", size="-"):
        host = self.headers.get("Host", "") if getattr(self, "headers", None) else ""
        print("steam-fake: %s %s%s %s" % (getattr(self, "command", "-"), host, redact(getattr(self, "path", "")), code), flush=True)

    def reply(self, code, body, kind="application/json; charset=UTF-8", length=None):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data) if length is None else length))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        url = urlsplit(self.path)
        try:
            self.route(url.path, url.query)
        except (BrokenPipeError, ConnectionResetError):
            self.close_connection = True

    def route(self, path, raw):
        if path.startswith("/_fake/"):
            return self.control(path[len("/_fake/") :], parse_qs(raw))
        host = self.headers.get("Host", "")
        self.watch(host, path, raw)
        with STATE.lock:
            mode = STATE.mode
        if mode == "redirect":
            self.send_response(302)
            self.send_header("Location", ELSEWHERE + path)
            self.send_header("Content-Length", "0")
            return self.end_headers()
        if mode == "error":
            return self.reply(500, b"<html><body><h1>500 Internal Server Error</h1></body></html>", "text/html")
        if host == API_HOST and path == API_PATH:
            return self.search(parse_qs(raw))
        if host in IMAGE_HOSTS and path in PREVIEWS:
            return self.preview(path, mode)
        self.reply(404, b"<html><head><title>Not Found</title></head><body><h1>Not Found</h1></body></html>", "text/html")

    def watch(self, host, path, raw):
        """Counts a request off Steam's hosts and paths, or the key off the API's query."""
        on_api = host == API_HOST and path == API_PATH
        if not on_api and not (host in IMAGE_HOSTS and path.startswith("/ugc/")):
            STATE.count("foreign")
        rest = unquote(path) + " " + " ".join("%s: %s" % kv for kv in self.headers.items())
        rest += " " + unquote(re.sub(r"(^|&)key=[^&]*", "", raw) if on_api else raw)
        if KEY in rest or not on_api and re.search(r"(^|&)key=", raw):
            STATE.count("keyOutsideApi")

    def search(self, params):
        STATE.count("search")
        if params.get("key", [""])[0] != KEY:
            STATE.count("forbidden")
            return self.reply(403, FORBIDDEN, "text/html")
        qtype = params.get("query_type", ["0"])[0]
        page = params.get("page", ["1"])[0]
        with STATE.lock:
            delay = STATE.delays.get(qtype, 0)
            throttled = STATE.throttle and page.isdigit() and int(page) >= STATE.throttle
            filtered = STATE.filtered
        time.sleep(delay)
        if throttled:
            return self.reply(429, b"<html><body><h1>Too Many Requests</h1></body></html>", "text/html")
        self.reply(200, {"response": query(params, filtered)})

    def preview(self, path, mode):
        STATE.count("preview")
        with STATE.lock:
            late = STATE.delays.get("preview", 0)
            if path not in _IMAGES:
                _IMAGES[path] = draw(*PREVIEWS[path])
            data, kind = _IMAGES[path]
        time.sleep(late / 10)
        if mode == "html":
            return self.reply(200, HTML, "text/html; charset=utf-8")
        if mode == "lie":
            return self.reply(200, HTML, "image/jpeg")
        if mode == "giant":
            return self.reply(200, giant(data), kind)
        if mode != "huge":
            return self.reply(200, data, kind)
        self.close_connection = True
        self.reply(200, data, kind, HUGE)
        block = bytes(64 * 1024)
        left = HUGE - len(data)
        while left > 0:
            self.wfile.write(block[: min(left, len(block))])
            left -= len(block)

    def control(self, what, params):
        def arg(name):
            return params.get(name, [""])[0]

        with STATE.lock:
            if what == "mode" and arg("set") in MODES:
                STATE.mode = arg("set")
            elif what == "filter" and arg("set") in ("on", "off"):
                STATE.filtered = arg("set") == "on"
            elif what == "delay" and arg("seconds").isdigit() and (arg("sort") in SORTS or arg("sort").isdigit() or arg("sort") == "preview"):
                sort = SORTS.get(arg("sort"), arg("sort"))
                STATE.delays[sort] = int(arg("seconds"))
                if not STATE.delays[sort]:
                    del STATE.delays[sort]
            elif what == "throttle":
                STATE.throttle = int(arg("page")) if arg("page").isdigit() else 0
            elif what != "stats":
                return self.reply(400, {"error": "modes: " + ", ".join(MODES)})
            state = {**STATE.counts, "mode": STATE.mode, "filter": STATE.filtered, "delays": STATE.delays, "throttle": STATE.throttle}
        self.reply(200, state)


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def serve(path):
    if os.path.exists(path):
        os.unlink(path)
    with Server(path, Handler) as server:
        os.chmod(path, 0o666)
        print("steam-fake: serving on " + path, flush=True)
        server.serve_forever()


def ctl(path, args):
    if args[:1] in (["mode"], ["filter"]) and len(args) == 2:
        target = "/_fake/%s?set=%s" % (args[0], args[1])
    elif args[:1] == ["delay"] and len(args) == 3:
        target = "/_fake/delay?sort=%s&seconds=%s" % (args[1], args[2])
    elif args[:1] == ["throttle"] and len(args) == 2:
        target = "/_fake/throttle?page=" + args[1]
    elif args == ["stats"]:
        target = "/_fake/stats"
    else:
        sys.exit("usage: api.py ctl SOCKET mode NAME | filter off|on | delay SORT SECONDS | throttle PAGE|off | stats")
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(path)
        s.sendall(b"GET %s HTTP/1.1\r\nHost: fake\r\nConnection: close\r\n\r\n" % target.encode())
        answer = b"".join(iter(lambda: s.recv(4096), b""))
    head, _, body = answer.partition(b"\r\n\r\n")
    if b" 200 " not in head.split(b"\r\n", 1)[0]:
        sys.exit("steam-fake: " + body.decode().strip())
    print(body.decode().strip())


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "serve":
        serve(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "ctl":
        ctl(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)
