# The line limiter's accounting.
import unittest

from islaplugin.tools.limiter import Flood, Limiter


class LimiterTest(unittest.TestCase):
    def test_a_burst_over_the_limit_owes_nothing_after(self):
        limiter = Limiter(0, rate=5, burst=50)
        with self.assertRaises(Flood):
            limiter.feed(b"x\n" * 9999, 0)
        self.assertEqual(limiter.feed(b"y\n", 1), b"y\n")
