# The fake rclone's read-only streaming: `serve http` (byte ranges, 404 outside the base URL, from --baseurl or RCLONE_BASEURL) and `cat --count`.
import html
import http.server
import mimetypes
import os
import sys
import threading
import time
import urllib.parse

import state
from log import FILES_URL, Log, blocked

CHUNK = 64 * 1024


def open_remote(log: Log, what: str, spec: str):
    """(remote, filesystem path) of `spec`, or the fatal error rclone gives at start."""
    remote, rel = state.split(spec)
    if remote is None:
        log.fatal(what, "the fake only serves or cats a remote")
    if remote not in state.remotes():
        log.no_remote(remote)
    err = blocked(remote, FILES_URL)
    if err:
        log.error(f"couldn't find root directory ID: {err}", obj="Google drive root ''")
        log.fatal(f'create file system for "{remote}:"', f"couldn't find root directory ID: {err}")
    return remote, state.resolve(remote, rel)


def cat(log: Log, args: list, flags: dict) -> None:
    if len(args) != 1:
        log.fatal("cat", f"command cat needs 1 arguments maximum: you provided {len(args)} non flag arguments: {args}")
    _, path = open_remote(log, "cat", args[0])
    if not path.exists():
        log.fatal("cat", "directory not found", 3)
    files = [path] if path.is_file() else sorted(p for p in path.rglob("*") if p.is_file())
    left = int(flags.get("--count", -1))
    offset = int(flags.get("--offset", 0))
    out = sys.stdout.buffer
    for f in files:
        with open(f, "rb") as src:
            src.seek(offset)
            while left != 0:
                block = src.read(CHUNK if left < 0 else min(CHUNK, left))
                if not block:
                    break
                out.write(block)
                left -= len(block) if left > 0 else 0
    out.flush()


def byte_range(header: str, size: int):
    """(first, last) of a `bytes=a-b` header, None for the whole file, or "bad" past the end."""
    if not header or not header.startswith("bytes=") or "," in header:
        return None
    first, _, last = header[6:].strip().partition("-")
    try:
        if first == "":
            n = int(last)
            return (max(size - n, 0), size - 1) if n > 0 and size > 0 else "bad"
        a = int(first)
        b = min(int(last), size - 1) if last else size - 1
    except ValueError:
        return None
    return (a, b) if a <= b and a < size else "bad"


class Handler(http.server.BaseHTTPRequestHandler):
    server_version = "rclone/v1.68.2"
    sys_version = ""
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass

    def do_HEAD(self):
        self.answer(body=False)

    def do_GET(self):
        self.answer(body=True)

    def fail(self, code: int, text: str) -> None:
        data = (text + "\n").encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(data)

    def target(self):
        base = self.server.baseurl
        raw = urllib.parse.urlsplit(self.path).path
        if raw != base.rstrip("/") and not raw.startswith(base):
            return None
        parts = [urllib.parse.unquote(p) for p in raw[len(base):].split("/") if p]
        if any(p in (".", "..") for p in parts):
            return None
        return self.server.root.joinpath(*parts)

    def answer(self, body: bool) -> None:
        path = self.target()
        if path is None or not path.exists():
            return self.fail(404, "404 page not found")
        err = blocked(self.server.remote, FILES_URL)
        if err:
            return self.fail(500, f"Failed to open file: {err}")
        if path.is_dir():
            return self.listing(path, body)
        self.file(path, body)

    def listing(self, path, body: bool) -> None:
        names = sorted(p.name + ("/" if p.is_dir() else "") for p in path.iterdir() if not p.name.endswith(".partial"))
        links = "".join(f'<a href="{urllib.parse.quote(n)}">{html.escape(n)}</a>\n' for n in names)
        data = f"<!DOCTYPE html>\n<html><body>\n{links}</body></html>\n".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if body:
            self.wfile.write(data)

    def file(self, path, body: bool) -> None:
        st = path.stat()
        size = st.st_size
        span = byte_range(self.headers.get("Range", ""), size)
        if span == "bad":
            self.send_response(416)
            self.send_header("Content-Range", f"bytes */{size}")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        first, last = span or (0, size - 1)
        self.send_response(206 if span else 200)
        self.send_header("Content-Type", mimetypes.guess_type(path.name)[0] or "application/octet-stream")
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Last-Modified", self.date_time_string(st.st_mtime))
        self.send_header("Content-Length", str(max(last - first + 1, 0)))
        if span:
            self.send_header("Content-Range", f"bytes {first}-{last}/{size}")
        self.end_headers()
        if body:
            self.stream(path, first, last - first + 1)

    def stream(self, path, first: int, left: int) -> None:
        try:
            with open(path, "rb") as f:
                f.seek(first)
                while left > 0:
                    block = f.read(min(CHUNK, left))
                    if not block:
                        break
                    self.wfile.write(block)
                    left -= len(block)
        except (BrokenPipeError, ConnectionResetError):
            pass


def serve(log: Log, args: list, flags: dict) -> None:
    if args[:1] != ["http"] or len(args) != 2:
        log.fatal("serve", f"the fake serves only http REMOTE:, not {args}")
    root = open_remote(log, "serve http", args[1])[1]
    host, _, port = str(flags.get("--addr", "127.0.0.1:8080")).rpartition(":")
    # rclone reads its flags from RCLONE_<FLAG> too; the core passes the token so, out of `ps`.
    baseurl = "/" + str(flags.get("--baseurl", os.environ.get("RCLONE_BASEURL", ""))).strip("/")
    server = http.server.ThreadingHTTPServer((host or "127.0.0.1", int(port)), Handler)
    server.daemon_threads = True
    server.remote, server.root = state.split(args[1])[0], root
    server.baseurl = baseurl.rstrip("/") + "/"
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://{host or '127.0.0.1'}:{server.server_address[1]}{server.baseurl}"
    log.notice(f"HTTP Server started on [{url}]", obj="Google drive root ''")
    while True:
        time.sleep(3600)
