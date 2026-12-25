# Tests of naming, the root's loose-file exemption, duplicate detection and the text check pattern rules rely on.
import tempfile
import unittest
from pathlib import Path

from core import languages
from core import repo as repo_model
from rules import duplicates, layout, metrics, naming
from rules.comments import split_comments


class NamingTests(unittest.TestCase):
    def test_jsx_accepts_components_and_kebab_modules(self):
        for name in ("Pill.jsx", "Pill.stories.jsx", "page-registry.jsx"):
            self.assertTrue(naming.file_name_ok(name, "jsx"), name)

    def test_jsx_rejects_camel_case(self):
        self.assertFalse(naming.file_name_ok("pageRegistry.jsx", "jsx"))

    def test_jsx_files_are_a_language(self):
        self.assertEqual(languages.EXTENSIONS[".jsx"], "jsx")
        self.assertIn("jsx", naming.COMMENT_MARKERS)


class LooseFilesTests(unittest.TestCase):
    def test_an_exemption_on_the_root_covers_the_root_alone(self):
        files = [f"{d}{i}.js" for d in ("", "a/", "a/b/") for i in range(3)]
        root_only = repo_model.Exemption(".", ["loose-files"], "tools look there")
        repo = repo_model.Repo(Path("."), {}, files, {}, {"loose_files": 2}, [root_only])
        self.assertEqual(layout.loose_files(repo), {"a": 3, "a/b": 3})


def make_repo(root: Path, files: dict[str, str], window: int) -> repo_model.Repo:
    for name, text in files.items():
        (root / name).write_text(text, encoding="utf-8")
    sources = dict.fromkeys(files, "js")
    return repo_model.Repo(root, {}, sorted(files), sources, {"duplicate_window": window}, [])


def lines(prefix: str, count: int) -> str:
    return "".join(f"const {prefix}{i} = compute({prefix}{i}, {i});\n" for i in range(count))


class NativeLanguageTests(unittest.TestCase):
    def test_cpp_methods_and_shader_functions_are_measured(self):
        body = "(int a, int b)\n{\n    if (a > b)\n        return a;\n    return b;\n}\n"
        with tempfile.TemporaryDirectory() as tmp:
            repo = make_repo(
                Path(tmp), {"a.cpp": "int Box::widest" + body, "a.frag": "#version 440\nint widest" + body}, 5
            )
            method = list(metrics.file_functions(repo, "a.cpp", "cpp"))
            shader = list(metrics.file_functions(repo, "a.frag", "glsl"))
        self.assertEqual([(f.name, f.ccn, f.params) for f in method], [("Box::widest", 2, 2)])
        self.assertEqual([(f.name, f.ccn, f.params) for f in shader], [("widest", 2, 2)])

    def test_block_comments_are_not_code(self):
        for lang in ("cpp", "glsl"):
            code = [line for line, _ in split_comments("int a; /* one\ntwo */ int b; // three", lang)]
            self.assertEqual([part.strip() for part in code], ["int a;", "int b;"], lang)


class DuplicateTests(unittest.TestCase):
    def found(self, files: dict[str, str], window: int = 5) -> dict[str, int]:
        with tempfile.TemporaryDirectory() as tmp:
            return duplicates.duplicated_lines(make_repo(Path(tmp), files, window))

    def test_same_block_in_two_files_is_counted_in_both(self):
        block = lines("alpha", 6)
        found = self.found({"a.js": "// a\n" + block, "b.js": "// b\n" + block + "let z = 1;\n"})
        self.assertEqual(found, {"a.js": 6, "b.js": 6})

    def test_different_code_is_not_duplicated(self):
        self.assertEqual(self.found({"a.js": lines("alpha", 6), "b.js": lines("beta", 6)}), {})

    def test_repeating_one_line_is_not_a_block(self):
        same = "doSomething(value);\n" * 10
        self.assertEqual(self.found({"a.js": same, "b.js": same}), {})

    def test_off_without_a_window(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = make_repo(Path(tmp), {"a.js": lines("a", 6), "b.js": lines("a", 6)}, 0)
            self.assertEqual(duplicates.duplicated_lines(repo), {})


if __name__ == "__main__":
    unittest.main()
