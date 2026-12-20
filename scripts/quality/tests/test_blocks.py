# Tests of the function finders: QML blocks, shell functions and lizard's parameters and nesting.
import unittest

from rules import metrics
from rules.qml_blocks import qml_blocks
from rules.shell_blocks import shell_blocks

QML = """
Item {
    function plain(a, b) {
        if (a) { return b }
        return "}"
    }
    onClicked: {
        console.log("}")
    }
    onMoved: (x, y) => {
        return x
    }
}
"""

SHELL = """\
#!/usr/bin/env bash
greet() {
  # a comment
  if [ -n "$1" ] && [ -n "$2" ]; then
    cat <<EOF
if while for
EOF
  fi
  case "$1" in
    a) echo a ;;
    b) echo b ;;
  esac
}
function tiny { echo hi; }
echo done
"""


class QmlTests(unittest.TestCase):
    def test_finds_functions_and_handlers_ignoring_braces_in_strings(self):
        found = [(name, params) for name, params, _ in qml_blocks(QML)]
        self.assertEqual(found, [("plain", "a, b"), ("onClicked", ""), ("onMoved", "x, y")])

    def test_measures_parameters(self):
        funcs = {f.name: f for f in metrics.qml_functions(QML)}
        self.assertEqual(funcs["plain"].params, 2)
        self.assertEqual(funcs["onMoved"].params, 2)


class ShellTests(unittest.TestCase):
    def test_measures_lines_and_branches_without_heredoc_text(self):
        found = {name: (nloc, ccn) for name, _, nloc, ccn in shell_blocks(SHELL)}
        self.assertEqual(found["greet"], (9, 5))
        self.assertEqual(found["tiny"], (1, 1))

    def test_command_calls_are_not_functions(self):
        self.assertEqual(list(shell_blocks("if foo; then\n  bar\nfi\n")), [])


class LizardTests(unittest.TestCase):
    def test_jsx_component_takes_one_props_object(self):
        funcs = list(metrics.lizard_funcs("A.jsx", "const A = ({a, b, c}) => <b>{a}</b>\n"))
        self.assertEqual(funcs[0].params, 3)
        self.assertEqual(metrics.component(funcs[0]).params, 1)

    def test_nesting_depth_counts_blocks(self):
        code = "function f(a){ if(a){ if(a){ if(a){ x() } } } }\n"
        self.assertEqual(list(metrics.lizard_funcs("f.js", code))[0].depth, 3)


if __name__ == "__main__":
    unittest.main()
