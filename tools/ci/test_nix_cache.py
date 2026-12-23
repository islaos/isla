# Tests nix-cache.sh with a fake nix: read by all, written only in rw, with only what was built here.
"""nix-cache.sh: when it reads the cache, when it writes to it, and what."""

import json
import os
import pathlib
import subprocess
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).with_name("runner") / "nix-cache.sh"
BUILT, SIGNED = "/nix/store/aaa-isla", "/nix/store/bbb-bash"
STORE = {
    BUILT: {"references": [BUILT, SIGNED], "signatures": [], "ca": None},
    SIGNED: {"references": [], "signatures": ["cache.nixos.org-1:x"], "ca": None},
    "/nix/store/ccc-isla.drv": {"references": [], "signatures": [], "ca": None},
    "/nix/store/ddd-src.tar": {"references": [], "signatures": [], "ca": "fixed:x"},
}
FAKE_NIX = """#!/bin/sh
if [ "$1" = path-info ]; then cat "{root}/store.json"; exit; fi
{{ echo "$@"; cat; echo; ls "{root}/nix"; }} >>"{root}/calls"
exit {code}
"""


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
        nix.write_text(FAKE_NIX.format(root=self.root, code=nix_exit))
        (self.root / "store.json").write_text(json.dumps(STORE))
        nix.chmod(0o755)
        path = f"{nix.parent}:{os.environ['PATH']}"
        base = {"PATH": path, "GITHUB_ENV": str(self.github_env), "RUNNER_TEMP": str(self.root / "temp")}
        return subprocess.run(["bash", SCRIPT, action], env=base | env, capture_output=True, text=True)

    def test_without_a_cache_disk_it_uses_the_restored_folder(self):
        restored = self.root / "temp" / "nix-cache"
        restored.mkdir(parents=True)
        (restored / "nix-cache-info").touch()
        self.run_script("use")
        self.assertIn(f"file://{restored}?trusted=1", self.github_env.read_text())
        self.run_script("save")
        self.assertFalse(self.calls.exists())
        self.run_script("save", NIX_CACHE_MODE="rw")
        self.assertIn(f"--to file://{restored}?", self.calls.read_text())

    def test_the_owners_runner_without_a_disk_saves_nothing(self):
        self.run_script("save", NIX_CACHE_MODE="rw", RUNNER_ENVIRONMENT="self-hosted")
        self.assertFalse(self.calls.exists())

    def test_only_what_was_built_here_is_saved(self):
        self.run_script("save", VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="rw")
        _, paths, *listing = self.calls.read_text().splitlines()
        self.assertEqual((paths, listing), (BUILT, ["bbb.narinfo"]))
        self.assertEqual(list(self.store.iterdir()), [])

    def test_a_path_already_saved_is_skipped(self):
        (self.store / "aaa.narinfo").touch()
        self.run_script("save", VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="rw")
        self.assertFalse(self.calls.exists())

    def test_an_empty_cache_is_not_a_substituter(self):
        self.assertEqual(self.run_script("use", VMX_CACHE_DIR=str(self.root)).returncode, 0)
        self.assertFalse(self.github_env.exists())

    def test_use_keeps_the_config_already_set(self):
        (self.store / "nix-cache-info").touch()
        self.run_script("use", VMX_CACHE_DIR=str(self.root), NIX_CONFIG="cores = 3")
        line = f"extra-substituters = file://{self.store}?trusted=1&priority=10"
        want = f"NIX_CONFIG<<NIX_CACHE_END\ncores = 3\n{line}\nfallback = true\nNIX_CACHE_END\n"
        self.assertEqual(self.github_env.read_text(), want)

    def test_only_a_writable_cache_is_saved(self):
        self.run_script("save", VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="ro")
        self.assertFalse(self.calls.exists())
        self.run_script("save", VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="rw")
        self.assertIn(f"--to file://{self.store}?", self.calls.read_text())

    def test_a_failed_save_does_not_fail_the_job(self):
        done = self.run_script("save", nix_exit=1, VMX_CACHE_DIR=str(self.root), VMX_CACHE_MODE="rw")
        self.assertEqual(done.returncode, 0)
        self.assertIn("::warning::", done.stdout)


if __name__ == "__main__":
    unittest.main()
