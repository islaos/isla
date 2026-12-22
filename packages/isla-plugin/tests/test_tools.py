# check, new and the helper's limits.
from islaplugin.tools import check, limiter, scaffold

from .support import Sandboxed


class ToolsTest(Sandboxed):
    def test_only_the_facade_is_importable(self):
        good = 'import QtQuick\nimport qs.plugin\nimport "parts"\n// import qs.pill\n'
        self.assertEqual(check.bad_imports(good), [])
        bad = 'import qs.services.state\nimport qs.plugin; import qs.pill\nimport "../../x.js" as X\n'
        self.assertEqual(check.bad_imports(bad), ["qs.services.state", "qs.pill", "../../x.js"])

    def test_scaffold_passes_check(self):
        folder = scaffold.new("my-first", str(self.root))
        self.assertEqual(check.check(folder), [])
        with self.assertRaises(ValueError):
            scaffold.new("../x", str(self.root))

    def test_limiter_frames_lines(self):
        limit = limiter.Limiter(0)
        self.assertEqual(limit.feed(b"a\nb", 0), b"a\n")
        self.assertEqual(limit.feed(b"c\n", 0), b"bc\n")

    def test_limiter_stops_floods(self):
        with self.assertRaisesRegex(limiter.Flood, "over"):
            limiter.Limiter(0, max_line=4).feed(b"12345", 0)
        with self.assertRaisesRegex(limiter.Flood, "a second"):
            limiter.Limiter(0, rate=1, burst=2).feed(b"\n\n\n", 0)
        steady = limiter.Limiter(0, rate=10, burst=2)
        for second in range(5):
            steady.feed(b"\n\n", second)
