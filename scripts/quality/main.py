#!/usr/bin/env python3
# Quality gate entrypoint: runs every rule and linter, then applies the baseline ratchet.
import argparse
import sys

import linters
import metrics
import ratchet
import repo as repo_model
import structure

STRUCTURE_RULES = ["file-size", "function-size", "complexity", "loose-files", "naming", "header"]

RULE_HELP = {
    "file-size": "code lines per source file, limit `code_lines`",
    "function-size": "code lines per function, limit `function_lines`",
    "complexity": "cyclomatic complexity per function, limit `complexity`",
    "loose-files": "non-hidden files directly in one directory, limit `loose_files`",
    "naming": "kebab-case (QML PascalCase; Rust, Go, Python snake_case)",
    "header": "source file must open with a one-line comment saying what it does",
}


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(prog="quality", description="Quality gates with a ratchet.")
    parser.add_argument("--fast", action="store_true", help="skip the config's slow_linters (pre-commit)")
    parser.add_argument("--write-index", action="store_true", help="regenerate the agent index")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--update-baseline", action="store_true", help="shrink the baseline (never grows)")
    mode.add_argument("--init-baseline", action="store_true", help="create the baseline from scratch")
    return parser.parse_args(argv)


def linter_names(repo: repo_model.Repo, fast: bool) -> list[str]:
    slow = set(repo.config.get("slow_linters", []))
    return [n for n in repo.config.get("linters", []) if not (fast and n in slow)]


def collect(repo: repo_model.Repo, fast: bool) -> tuple[ratchet.Violations, dict]:
    found = structure.headers(repo)
    size, ccn = metrics.functions(repo)
    current = {
        "file-size": metrics.oversized_files(repo),
        "function-size": size,
        "complexity": ccn,
        "loose-files": structure.loose_files(repo),
        "naming": structure.naming(repo),
        "header": structure.missing_headers(found),
    }
    current |= linters.run(repo, linter_names(repo, fast))
    return current, found


def check_index(repo: repo_model.Repo, found: dict, write: bool) -> list[str]:
    path = repo.path_of("index")
    wanted = structure.render_index(found)
    if write:
        path.write_text(wanted, encoding="utf-8")
        print(f"wrote {path.relative_to(repo.root)}")
        return []
    if not path.is_file() or path.read_text(encoding="utf-8") != wanted:
        name = path.relative_to(repo.root)
        return [f"index: {name} is stale; run `nix run .#quality -- --write-index`"]
    return []


def init_baseline(repo: repo_model.Repo, current: ratchet.Violations) -> int:
    path = repo.path_of("baseline")
    if path.exists():
        print(f"{path.name} already exists; --init-baseline only creates it", file=sys.stderr)
        return 1
    ratchet.save(path, current)
    print(f"wrote {path.name} with {sum(map(len, current.values()))} entries")
    return 0


def update_baseline(repo: repo_model.Repo, current: ratchet.Violations, baseline) -> int:
    worse = ratchet.regressions(current, baseline)
    if worse:
        report(["--update-baseline never adds or raises entries; fix these first:", *worse])
        return 1
    ratchet.save(repo.path_of("baseline"), ratchet.shrink(current, baseline))
    print("baseline updated")
    return 0


def report(failures: list[str]) -> None:
    for line in failures:
        print(line, file=sys.stderr)


def summary(current: ratchet.Violations) -> None:
    for rule, entries in sorted(current.items()):
        hint = RULE_HELP.get(rule, "linter findings per file")
        print(f"  {rule}: {len(entries)} baselined ({hint})")


def main(argv: list[str]) -> int:
    opts = parse_args(argv)
    try:
        repo = repo_model.load()
        current, found = collect(repo, opts.fast)
    except (repo_model.ConfigError, linters.LinterError) as err:
        print(f"quality: {err}", file=sys.stderr)
        return 2
    failures = check_index(repo, found, opts.write_index)
    if opts.init_baseline or opts.update_baseline:
        report(failures)
        baseline = ratchet.load(repo.path_of("baseline"))
        if opts.init_baseline:
            return init_baseline(repo, current) or int(bool(failures))
        return update_baseline(repo, current, baseline) or int(bool(failures))
    known = set(STRUCTURE_RULES) | set(repo.config.get("linters", []))
    baseline = ratchet.load(repo.path_of("baseline"))
    failures += ratchet.regressions(current, baseline)
    failures += ratchet.improvements(current, baseline)
    failures += ratchet.stray_rules(baseline, known)
    if failures:
        report(["quality: FAILED", *failures])
        return 1
    print("quality: ok")
    summary(current)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
