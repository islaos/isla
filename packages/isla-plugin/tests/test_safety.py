# What must survive bad input and bad luck: read only sources, a broken state file, failed renames and two writers.
import os
import subprocess
import sys
from pathlib import Path
from unittest import mock

from islaplugin.store import dirs, install, state

from .support import Sandboxed, output

ROOT = Path(__file__).resolve().parents[1]


class SafetyTest(Sandboxed):
    def read_only(self):
        source = self.plugin()
        (source / "lib").mkdir()
        (source / "lib" / "x.js").write_text("")
        for path in (source / "lib", source):
            path.chmod(0o555)
            self.addCleanup(path.chmod, 0o755)
        return source

    def test_a_read_only_source_installs_and_removes(self):
        install.install(str(self.read_only()))
        install.remove("demo")
        self.assertEqual(list(dirs.user_plugins().iterdir()), [])

    def test_a_read_only_installed_folder_is_removed_whole(self):
        source = self.plugin("config/isla/plugins/demo")
        (source / "lib").mkdir()
        (source / "lib" / "x.js").write_text("")
        (source / "lib").chmod(0o555)
        install.remove("demo")
        self.assertEqual(list(dirs.user_plugins().iterdir()), [])

    def test_a_corrupt_state_file_is_not_overwritten(self):
        install.install(str(self.plugin()))
        for text in ('{"enabled": ["a"', "[]", '{"enabled": "demo"}'):
            dirs.state_file().write_text(text)
            code, said = output("enable", "demo")
            self.assertEqual((code, dirs.state_file().read_text()), (1, text))
            self.assertIn("cannot read", said)

    def test_a_failed_rename_leaves_it_off_and_absent(self):
        with state.edit() as saved:
            saved["enabled"] = ["demo"]
        source = self.plugin()
        failing = mock.patch("islaplugin.store.install.os.rename", side_effect=OSError("no"))
        with failing, self.assertRaises(OSError):
            install.install(str(source))
        self.assertEqual((state.read()["enabled"], list(dirs.user_plugins().iterdir())), ([], []))

    def test_it_is_off_on_disk_before_it_appears(self):
        with state.edit() as saved:
            saved["enabled"], saved["settings"] = ["demo"], {"demo": {"n": 1}}
        self.plugin("data/isla/plugins/demo")
        seen, rename = [], os.rename

        def spy(*paths):
            seen.append(state.read())
            rename(*paths)

        with mock.patch("islaplugin.store.install.os.rename", side_effect=spy):
            install.install(str(self.plugin()))
        self.assertEqual((seen[0]["enabled"], seen[0]["settings"]), ([], {}))

    def test_two_calls_at_once_lose_nothing(self):
        names = [f"p{n}" for n in range(8)]
        for name in names:
            self.plugin(f"config/isla/plugins/{name}", id=name)
        env = dict(os.environ, PYTHONPATH=str(ROOT))
        running = [
            subprocess.Popen(
                [sys.executable, "-B", "-m", "islaplugin", "enable", n], env=env, cwd=ROOT, stdout=subprocess.DEVNULL
            )
            for n in names
        ]
        self.assertEqual([p.wait(timeout=60) for p in running], [0] * len(names))
        self.assertEqual(state.read()["enabled"], names)

    def test_install_from_a_git_repository(self):
        source = self.plugin()
        git = [
            "git",
            "-C",
            str(source),
            "-c",
            "user.name=t",
            "-c",
            "user.email=t@example.invalid",
            "-c",
            "commit.gpgsign=false",
            "-c",
            "core.hooksPath=/dev/null",
        ]
        for args in (["init", "--quiet"], ["add", "."], ["commit", "--quiet", "-m", "x"]):
            subprocess.run([*git, *args], check=True)
        install.install(f"file://{source}")
        folder = dirs.user_plugins() / "demo"
        self.assertEqual(sorted(p.name for p in folder.iterdir()), ["plugin.json"])
