# Tests nix-cache.sh with a fake nix: off elsewhere, read by all, written only in rw.
"""nix-cache.sh: when it reads the cache disk and when it writes to it."""

import os
import pathlib
import subprocess
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).with_name("runner") / "nix-cache.sh"


class NixCacheTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = pathlib.Path(tmp.name)
        self.store = self.root / "nix"
        self.store.mkdir()
        self.github_env, self.calls = self.root / "env", self.root / "calls"

    def run_script(self, action, nix_exit=0, **env):
        nix = self.root / "bin" / "nix"
        nix.parent.mkdir(exist_ok=True)
        nix.write_text(f'#!/bin/sh\necho "$@" >>"{self.calls}"\nexit {nix_exit}\n')
        nix.chmod(0o755)
        path = f"{nix.parent}:{os.environ['PATH']}"
        base = {"PATH": path, "GITHUB_ENV": str(self.github_env)}
        return subprocess.run(["bash", SCRIPT, action], env=base | env, capture_output=True, text=True)

    def test_does_nothing_without_a_cache_disk(self):
        for action in ("use", "save"):
            self.assertEqual(self.run_script(action).returncode, 0)
        self.assertFalse(self.github_env.exists() or self.calls.exists())

    def test_an_empty_cache_is_not_a_substituter(self):
        self.assertEqual(self.run_script("use", VMX_CACHE_DIR=str(self.root)).returncode, 0)
        self.assertFalse(self.github_env.exists())

    def test_use_keeps_the_config_already_set(self):
        (self.store / "nix-cache-info").touch()
        self.run_script("use", VMX_CACHE_DIR=str(self.root), NIX_CONFIG="cores = 3")
        line = f"extra-substituters = file://{self.store}?trusted=1&priority=10"
        want = f"NIX_CONFIG<<NIX_CACHE_END\ncores = 3\n{line}\nNIX_CACHE_END\n"
        self.assertEqual(self.github_env.read_text(), want)

    def test_only_a_writable_cache_is_saved(self):
        self.run_script("save", VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="ro")
        self.assertFalse(self.calls.exists())
        self.run_script("save", VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="rw")
        self.assertIn(f"copy --all --to file://{self.store}?", self.calls.read_text())

    def test_a_failed_save_does_not_fail_the_job(self):
        done = self.run_script("save", nix_exit=1, VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="rw")
        self.assertEqual(done.returncode, 0)
        self.assertIn("::warning::", done.stdout)


if __name__ == "__main__":
    unittest.main()
