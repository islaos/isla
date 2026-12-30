# isla-tabs-host: the native messaging host Chrome runs for the Isla Tabs extension, a pipe between it and the island's socket.
"""Relays JSON between the browser (stdio, length prefixed) and the island (a socket, one line each)."""

import contextlib
import json
import os
import socket
import struct
import sys
import threading
import time

RETRY_SECONDS = 2
MAX_MESSAGE = 1 << 20


def read_message(stream):
    """The browser's next message, or None once it is gone."""
    head = stream.read(4)
    if len(head) < 4:
        return None
    size = struct.unpack("=I", head)[0]
    body = stream.read(size) if size <= MAX_MESSAGE else b""
    return json.loads(body) if len(body) == size else None


def write_message(stream, message):
    body = json.dumps(message).encode()
    stream.write(struct.pack("=I", len(body)) + body)
    stream.flush()


class Island:
    """The island's end: reconnects while it is down, and tells it the tabs again when it is back."""

    def __init__(self, path, browser):
        self.path = path
        self.hello = {"type": "hello", "pid": browser}
        self.tabs = None
        self.link = None
        self.lock = threading.Lock()

    def send(self, message):
        with self.lock:
            if message.get("type") == "tabs":
                self.tabs = message
            self._write(message)

    def _write(self, message):
        if self.link is None:
            return
        try:
            self.link.sendall(json.dumps(message).encode() + b"\n")
        except OSError:
            self.link = None

    def relay(self, out):
        """One connection's life: hands the island's lines to the browser until it closes."""
        with socket.socket(socket.AF_UNIX) as link:
            link.connect(self.path)
            with self.lock:
                self.link = link
                self._write(self.hello)
                if self.tabs is not None:
                    self._write(self.tabs)
            for line in link.makefile("rb"):
                write_message(out, json.loads(line))

    def run(self, out):
        while True:
            with contextlib.suppress(OSError, ValueError):
                self.relay(out)
            with self.lock:
                self.link = None
            time.sleep(RETRY_SECONDS)


def main():
    runtime = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
    island = Island(os.path.join(runtime, "isla-tabs.sock"), os.getppid())
    threading.Thread(target=island.run, args=(sys.stdout.buffer,), daemon=True).start()
    while (message := read_message(sys.stdin.buffer)) is not None:
        island.send(message)


if __name__ == "__main__":
    main()
