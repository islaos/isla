# The fake Steam API's HTTP handler: routing, the search and request counting.

import json
import re
import time
from http.server import BaseHTTPRequestHandler
from urllib.parse import parse_qs, unquote, urlsplit

from catalogue import query
from steamdata.items import PREVIEWS
from steamweb.answers import AnswerMixin
from steamweb.state import API_HOST, API_PATH, ELSEWHERE, FORBIDDEN, IMAGE_HOSTS, KEY, STATE, redact


class Handler(AnswerMixin, BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def version_string(self):
        return "nginx"

    def address_string(self):
        return "unix"

    def log_message(self, fmt, *args):
        pass

    def log_request(self, code="-", size="-"):
        host = self.headers.get("Host", "") if getattr(self, "headers", None) else ""
        print(
            "steam-fake: %s %s%s %s" % (getattr(self, "command", "-"), host, redact(getattr(self, "path", "")), code),
            flush=True,
        )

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
        self.reply(
            404, b"<html><head><title>Not Found</title></head><body><h1>Not Found</h1></body></html>", "text/html"
        )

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
