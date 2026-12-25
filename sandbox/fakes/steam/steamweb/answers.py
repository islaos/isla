# The fake Steam API's preview answers and control endpoints, mixed into its handler.

import time

from art import draw, giant
from steamdata.items import PREVIEWS
from steamweb.state import HTML, HUGE, IMAGES, MODES, SORTS, STATE


class AnswerMixin:
    def preview(self, path, mode):
        STATE.count("preview")
        with STATE.lock:
            late = STATE.delays.get("preview", 0)
            if path not in IMAGES:
                IMAGES[path] = draw(*PREVIEWS[path])
            data, kind = IMAGES[path]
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
            elif (
                what == "delay"
                and arg("seconds").isdigit()
                and (arg("sort") in SORTS or arg("sort").isdigit() or arg("sort") == "preview")
            ):
                sort = SORTS.get(arg("sort"), arg("sort"))
                STATE.delays[sort] = int(arg("seconds"))
                if not STATE.delays[sort]:
                    del STATE.delays[sort]
            elif what == "throttle":
                STATE.throttle = int(arg("page")) if arg("page").isdigit() else 0
            elif what != "stats":
                return self.reply(400, {"error": "modes: " + ", ".join(MODES)})
            state = {
                **STATE.counts,
                "mode": STATE.mode,
                "filter": STATE.filtered,
                "delays": STATE.delays,
                "throttle": STATE.throttle,
            }
        self.reply(200, state)
