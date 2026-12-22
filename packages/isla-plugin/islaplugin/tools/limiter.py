# Line framing with a size and a rate limit, for a helper's output.
MAX_LINE = 65536
RATE = 200
BURST = 2000


class Flood(Exception):
    """The helper wrote a line too long or too many lines."""


class Limiter:
    """Splits bytes into lines; a token bucket of `burst` lines refills at
    `rate` per second."""

    def __init__(self, now, rate=RATE, burst=BURST, max_line=MAX_LINE):
        self.rate, self.burst, self.max_line = rate, burst, max_line
        self.tokens, self.stamp = burst, now
        self.pending = b""

    def _spend(self, count, now):
        refill = (now - self.stamp) * self.rate
        self.tokens = min(self.burst, self.tokens + refill) - count
        self.stamp = now
        if self.tokens < 0:
            # Dropped lines owe nothing, or a burst would mute a log for ages.
            self.tokens = 0
            raise Flood(f"wrote more than {self.rate} lines a second")

    def feed(self, chunk, now):
        """The whole lines `chunk` completes, newline included."""
        *lines, self.pending = (self.pending + chunk).split(b"\n")
        if len(self.pending) > self.max_line or any(len(x) > self.max_line for x in lines):
            raise Flood(f"wrote a line over {self.max_line} bytes")
        self._spend(len(lines), now)
        return b"".join(x + b"\n" for x in lines)
