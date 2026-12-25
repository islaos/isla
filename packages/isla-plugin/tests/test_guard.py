# The guard around a real helper process: what gets through, and how a flood and a crash end.
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def guard(script):
    # The shell's end of stdin stays open, as it does while the plugin runs.
    read, write = os.pipe()
    try:
        with tempfile.TemporaryDirectory() as folder:
            argv = [sys.executable, "-B", "-m", "islaplugin", "helper", folder, sys.executable, "-c", script]
            return subprocess.run(
                argv,
                cwd=ROOT,
                stdin=read,
                capture_output=True,
                env=dict(os.environ, PYTHONPATH=str(ROOT)),
                text=True,
                timeout=20,
            )
    finally:
        os.close(read)
        os.close(write)


class GuardTest(unittest.TestCase):
    def test_the_helper_does_not_inherit_the_wrappers_path(self):
        done = guard("import os; print(os.environ.get('PYTHONPATH'))")
        self.assertEqual(done.stdout.strip(), "None")

    def test_a_crash_is_an_error_exit(self):
        self.assertEqual(guard("raise SystemExit(5)").returncode, 1)

    def test_a_flood_is_cut_and_reported(self):
        done = guard("while True: print('{}')")
        last = json.loads(done.stdout.splitlines()[-1])
        self.assertEqual((done.returncode, last["event"]), (3, "failed"))
        self.assertLess(len(done.stdout), 100_000)

    def test_an_endless_line_is_cut(self):
        done = guard("while True: print('a' * 4096, end='')")
        self.assertEqual(done.returncode, 3)

    def test_noise_on_stderr_is_dropped_and_the_helper_stays(self):
        script = "import sys\nfor i in range(9999): print('x', file=sys.stderr)\nprint('{}')"
        done = guard(script)
        self.assertLess(len(done.stderr), 2000)
