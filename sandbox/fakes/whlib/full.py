# The fake Wallhaven's full image answers: ok, slow, html, lie, error and 60 MB of zeros.

import time

from wallhaven_art import image
from whlib.state import HTML, HUGE, STATE


class FullMixin:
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
