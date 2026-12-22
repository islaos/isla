# What a plugin or a user may type: escapes, dashes, newlines, over long paths; and rescan.
import os

from islaplugin import cli
from islaplugin.model import manifest, settings
from islaplugin.store import dirs, discover, state

from .support import Sandboxed, output

OSC = "\x1b]52;c;aGk=\x07"


class InputTest(Sandboxed):
    def test_terminal_escapes_are_never_printed_raw(self):
        entry = {"id": "a", "file": f"{OSC}/A.qml"}
        source = self.plugin("config/isla/plugins/demo", contributes={"glances": [entry]})
        (source / f"{OSC}.qml").write_text(f"import qs.{OSC}\n")
        os.symlink("/etc", source / f"{OSC}link")
        for argv in (["list"], ["check", str(source)], ["enable", "demo"], ["install", str(source)]):
            said = output(*argv)[1]
            self.assertNotIn("\x1b", said, argv)
            self.assertIn("x1b]52", said, argv)

    def test_a_value_may_start_with_a_dash(self):
        spec = {"key": "s", "type": "string", "label": "S", "default": ""}
        self.plugin("config/isla/plugins/demo", contributes={"settings": [spec]})
        self.assertEqual(cli.main(["set", "--", "demo", "s", "-x"]), 0)
        self.assertEqual(discover.get("demo")["settings"][0]["value"], "-x")

    def test_a_trailing_newline_is_not_part_of_a_name(self):
        self.assertFalse(manifest.is_id("demo\n"))
        source = self.plugin(version="1.0.0\n", contributes={"ipc": [{"id": "a\n", "file": "A.qml\n"}]})
        self.assertEqual(len(manifest.load(source)[1]), 2)
        self.assertTrue(settings.problems([{"key": "k\n", "type": "boolean", "label": "K", "default": True}]))

    def test_a_path_too_long_breaks_its_plugin_only(self):
        long = "a" * 5000
        self.plugin("config/isla/plugins/demo", helper=[f"./{long}"])
        self.plugin("config/isla/plugins/fine", id="fine",
                    contributes={"ipc": [{"id": "a", "file": f"{long}/A.qml"}]})
        self.plugin("config/isla/plugins/good", id="good")
        errors = {e["id"]: e["error"] for e in discover.scan()}
        self.assertTrue(errors["demo"] and errors["fine"])
        self.assertEqual(errors["good"], "")
        self.assertEqual(cli.main(["enable", "good"]), 0)

    def test_rescan_bumps_the_revision_only_when_there_is_state(self):
        self.assertEqual(cli.main(["rescan"]), 0)
        self.assertFalse(dirs.state_file().exists())
        with state.edit():
            pass
        cli.main(["rescan"])
        self.assertEqual(state.read()["rev"], 2)
