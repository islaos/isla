# Tests isla-launch with a fake hyprctl and systemd-run: start, focus, restore, and the entry match.
"""isla-launch: starts an app, or focuses the window it already has."""

import json
import os
import pathlib
import subprocess
import tempfile
import time
import unittest

LAUNCH = os.environ["ISLA_LAUNCH_BIN"]
FAKE = """#!/bin/sh
echo "{name} $*" >>"{log}"
case "$*" in
  "clients -j") cat "{root}/clients.json" ;;
  "activeworkspace -j") echo '{{"id": 4}}' ;;
esac
"""
ENTRY = "[Desktop Entry]\nExec=firefox --name firefox %U\nStartupWMClass=Navigator\n[Desktop Action new]\nExec=firefox --new\n"


def window(name, address, workspace="1", order=0):
    where = {"name": workspace}
    return {"class": name, "initialClass": name, "address": address, "workspace": where, "focusHistoryID": order}


class LaunchTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = pathlib.Path(tmp.name)
        self.log = self.root / "log"
        (self.root / "applications").mkdir()
        (self.root / "applications/firefox.desktop").write_text(ENTRY)
        for name in ("hyprctl", "systemd-run"):
            fake = self.root / name
            fake.write_text(FAKE.format(name=name, log=self.log, root=self.root))
            fake.chmod(0o755)

    def launch(self, command, windows=()):
        (self.root / "clients.json").write_text(json.dumps(list(windows)))
        env = {
            "PATH": f"{self.root}:{os.environ['PATH']}",
            "HOME": str(self.root),
            "XDG_DATA_HOME": str(self.root),
            "XDG_DATA_DIRS": str(self.root / "none"),
        }
        subprocess.run([LAUNCH, *command], env=env, check=True)
        return self.wait_calls()

    def wait_calls(self):
        """What ran, past the window query; the start is detached, so it is waited for."""
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline:
            calls = [c for c in self.log.read_text().splitlines() if not c.endswith(" -j")] if self.log.exists() else []
            if calls:
                return calls
            time.sleep(0.02)
        return []

    def test_starts_an_app_with_no_window(self):
        calls = self.launch(["firefox", "--name", "firefox"], [window("foot", "0x1")])
        self.assertEqual(calls, ["systemd-run --user --scope --collect --quiet -- firefox --name firefox"])

    def test_starts_a_command_no_entry_names(self):
        self.assertIn("-- btop", self.launch(["btop"])[0])

    def test_an_action_always_starts(self):
        self.assertIn("-- firefox --new", self.launch(["firefox", "--new"], [window("firefox", "0x1")])[0])

    def test_focuses_the_latest_window(self):
        windows = [window("Firefox", "0x1", order=3), window("navigator", "0x2", order=1)]
        calls = self.launch(["firefox", "--name", "firefox"], windows)
        self.assertEqual(calls, ['hyprctl dispatch hl.dsp.focus({ window = "address:0x2" })'])

    def test_brings_a_minimized_window_back(self):
        calls = self.launch(["firefox", "--name", "firefox"], [window("firefox", "0x1", "special:minimized-DP-2")])
        self.assertIn('workspace = "4"', calls[0])
        self.assertIn("hl.dsp.focus", calls[1])

    def entry(self, name, text):
        (self.root / "applications" / name).write_text("[Desktop Entry]\n" + text)

    def test_an_id_with_spaces_keeps_its_class(self):
        self.entry("Visual Studio Code.desktop", "Exec=code %F\nStartupWMClass=code-url\n")
        self.assertIn("0x3", self.launch(["code"], [window("code-url", "0x3")])[0])

    def test_quoted_arguments_match(self):
        self.entry("app.desktop", 'Exec="/opt/My App/app" --class "Foo" %U\n')
        self.assertIn("0x4", self.launch(["/opt/My App/app", "--class", "Foo"], [window("app", "0x4")])[0])

    def test_a_dangling_entry_is_skipped(self):
        apps = self.root / "applications"
        for name in ("aaa.desktop", "zzz.desktop"):
            (apps / name).symlink_to(self.root / "gone")
        self.assertIn("0x5", self.launch(["firefox", "--name", "firefox"], [window("firefox", "0x5")])[0])

    def test_a_linked_applications_folder_is_read(self):
        (self.root / "applications").rename(self.root / "real")
        (self.root / "applications").symlink_to(self.root / "real")
        self.assertIn("0x6", self.launch(["firefox", "--name", "firefox"], [window("firefox", "0x6")])[0])


if __name__ == "__main__":
    unittest.main()
