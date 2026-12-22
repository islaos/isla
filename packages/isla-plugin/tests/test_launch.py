# The installed command imports nothing from the folder it runs in.
import os
import subprocess
import unittest

from .support import Sandboxed

BIN = os.environ.get("ISLA_PLUGIN_BIN")
HOSTILE = "open({!r}, 'a').write('ran')\n"


@unittest.skipUnless(BIN, "needs the packaged command, as the flake check gives it")
class LaunchTest(Sandboxed):
    def test_a_hostile_folder_runs_nothing(self):
        folder = self.plugin()
        marker = self.root / "marker"
        (folder / "islaplugin").mkdir()
        for name in ("json.py", "islaplugin/__init__.py", "islaplugin/__main__.py"):
            (folder / name).write_text(HOSTILE.format(str(marker)))
        for args in (["check", "."], ["install", "."], ["list", "--json"]):
            subprocess.run([BIN, *args], cwd=folder, capture_output=True, timeout=30, check=False)
        self.assertFalse(marker.exists())
