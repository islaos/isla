# install, discovery, the switch and remove.
import os

from islaplugin import cli
from islaplugin.store import dirs, discover, install, state

from .support import Sandboxed


class StoreTest(Sandboxed):
    def test_install_leaves_it_disabled(self):
        install.install(str(self.plugin()))
        entry = discover.get("demo")
        self.assertEqual((entry["enabled"], entry["error"], entry["source"]), (False, "", "user"))

    def test_install_refuses_links_out_and_twice(self):
        source = self.plugin()
        os.symlink("/etc/passwd", source / "secret")
        with self.assertRaisesRegex(ValueError, "leave the folder"):
            install.install(str(source))
        (source / "secret").unlink()
        install.install(str(source))
        with self.assertRaisesRegex(ValueError, "already installed"):
            install.install(str(source))
        self.assertEqual([p.name for p in dirs.user_plugins().iterdir()], ["demo"])

    def test_enable_disable_remove(self):
        install.install(str(self.plugin()))
        self.assertEqual(cli.main(["enable", "demo"]), 0)
        self.assertEqual(state.read()["enabled"], ["demo"])
        self.assertEqual(cli.main(["remove", "demo"]), 0)
        self.assertEqual((state.read()["enabled"], discover.scan()), ([], []))

    def test_only_a_new_enable_is_a_new_load(self):
        install.install(str(self.plugin()))
        cli.main(["enable", "demo"])
        first = discover.get("demo")["since"]
        cli.main(["enable", "demo"])
        self.assertEqual(discover.get("demo")["since"], first)
        cli.main(["disable", "demo"])
        cli.main(["enable", "demo"])
        self.assertGreater(discover.get("demo")["since"], first)

    def test_remove_never_leaves_the_folder(self):
        outside = self.plugin("outside")
        dirs.user_plugins().mkdir(parents=True)
        os.symlink(outside, dirs.user_plugins() / "demo")
        install.remove("demo")
        self.assertTrue((outside / "plugin.json").exists())
        for name in ("..", "../outside", "/tmp"):
            with self.assertRaises(ValueError):
                install.remove(name)

    def test_user_wins_over_nix(self):
        self.plugin("data/isla/plugins/demo", version="1.0.0")
        self.plugin("config/isla/plugins/demo", version="2.0.0")
        entry = discover.get("demo")
        self.assertEqual((entry["version"], entry["source"]), ("2.0.0", "user"))
        self.assertIn("overrides", entry["warning"])

    def test_broken_and_missing_are_listed(self):
        self.plugin("config/isla/plugins/other")
        with state.edit() as saved:
            saved["enabled"] = ["gone"]
        errors = {e["id"]: e["error"] for e in discover.scan()}
        self.assertIn("folder is", errors["other"])
        self.assertIn("gone", errors["gone"])
        self.assertEqual(cli.main(["enable", "other"]), 1)

    def test_settings(self):
        spec = {"key": "n", "type": "number", "label": "N", "default": 1, "max": 5}
        self.plugin("config/isla/plugins/demo", contributes={"settings": [spec]})
        self.assertEqual(cli.main(["set", "demo", "n", "4"]), 0)
        self.assertEqual(discover.get("demo")["settings"][0]["value"], 4)
        self.assertEqual(cli.main(["set", "demo", "n", "9"]), 1)
        self.assertEqual(cli.main(["set", "demo", "x", "1"]), 1)

    def test_the_listing_carries_only_known_spec_keys(self):
        spec = {
            "key": "c",
            "type": "choice",
            "label": "C",
            "default": "a",
            "junk": 1,
            "choices": [{"value": "a", "label": "A", "more": 2}],
        }
        install.install(str(self.plugin(contributes={"settings": [spec]})))
        shown = discover.get("demo")["settings"][0]
        self.assertNotIn("junk", shown)
        self.assertEqual(shown["choices"], [{"value": "a", "label": "A"}])

    def test_a_state_with_nan_enables_nothing(self):
        dirs.state_file().parent.mkdir(parents=True)
        dirs.state_file().write_text('{"enabled": ["demo"], "settings": {"demo": {"n": NaN}}}')
        self.assertEqual(state.read()["enabled"], [])
