# The fake Wallhaven's constants and its shared state (mode, delays, throttle, request counts).

import re
import threading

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
