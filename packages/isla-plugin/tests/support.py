# A throwaway XDG tree and plugin folders for the tests.
import contextlib
import io
import json
import os
import tempfile
import unittest
from pathlib import Path

from islaplugin import cli

MANIFEST = {"id": "demo", "name": "Demo", "version": "1.0.0", "apiVersion": 1}


def output(*argv):
    """(exit code, everything printed) of one CLI call."""
    out = io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
        code = cli.main(list(argv))
    return code, out.getvalue()


class Sandboxed(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        saved = dict(os.environ)
        self.addCleanup(lambda: (os.environ.clear(), os.environ.update(saved)))
        for name in ("CONFIG", "STATE", "DATA"):
            os.environ[f"XDG_{name}_HOME"] = str(self.root / name.lower())

    def plugin(self, folder="src/demo", files=(), **changes):
        path = self.root / folder
        path.mkdir(parents=True)
        for name, text in files:
            (path / name).write_text(text, encoding="utf-8")
        data = dict(MANIFEST, **changes)
        (path / "plugin.json").write_text(json.dumps(data), encoding="utf-8")
        return path
