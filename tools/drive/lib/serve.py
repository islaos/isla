# The fake rclone's read-only streaming: `serve http` (byte ranges, 404 outside the base URL, from --baseurl or RCLONE_BASEURL) and `cat --count`.
import http.server
import os
import sys
import threading
import time

import state
from log import FILES_URL, Log, blocked
from serve_handler import CHUNK, Handler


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
