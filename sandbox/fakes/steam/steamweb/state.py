# The fake Steam API's constants, its shared state (mode, filter, delays, throttle, counts) and the key redaction.

import re
import threading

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
IMAGES = {}


def redact(text):
    return re.sub(r"(^|[?&])key=[^&]*", r"\1key=REDACTED", text).replace(KEY, "REDACTED")
