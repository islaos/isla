#!/usr/bin/env python3
# Quality gate entrypoint: runs every rule and linter, then applies the baseline ratchet.
import argparse
import sys

from core import baseline as baselines
from core import ratchet
from core import repo as repo_model
from linters import adapters as linters
from rules import duplicates, index, layout, metrics, naming, patterns
from rules.catalog import RULE_HELP, STRUCTURE_RULES


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(prog="quality", description="Quality gates with a ratchet.")
    parser.add_argument("--fast", action="store_true", help="skip the config's slow_linters (pre-commit)")
    parser.add_argument("--write-index", action="store_true", help="regenerate the agent index")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--update-baseline", action="store_true", help="shrink the baseline (never grows)")
    mode.add_argument("--init-baseline", action="store_true", help="create the baseline from scratch")
    mode.add_argument("--adopt", metavar="LANGUAGE", help="baseline the debt of a newly listed language, once")
    return parser.parse_args(argv)


def linter_names(repo: repo_model.Repo, fast: bool) -> list[str]:
    slow = set(repo.config.get("slow_linters", []))
    return [n for n in repo.config.get("linters", []) if not (fast and n in slow)]


def collect(repo: repo_model.Repo, fast: bool) -> tuple[ratchet.Violations, dict, dict]:
    found = naming.headers(repo)
    purposes = layout.readmes(repo)
    current = {
        "file-size": metrics.oversized_files(repo),
        "duplicates": duplicates.duplicated_lines(repo),
        "loose-files": layout.loose_files(repo),
        "subdirs": layout.subdirs(repo),
        "naming": naming.naming(repo),
        "header": naming.missing_headers(found),
        "folder-readme": layout.missing_readmes(purposes),
    }
    current |= metrics.functions(repo)
    current |= patterns.run(repo, set(STRUCTURE_RULES) | set(repo.config.get("linters", [])))
    current |= linters.run(repo, linter_names(repo, fast))
    return current, found, purposes


def summary(current: ratchet.Violations, help_for: dict[str, str]) -> None:
    for rule, entries in sorted(current.items()):
        hint = help_for.get(rule, "linter findings per file")
        print(f"  {rule}: {len(entries)} baselined ({hint})")


def write_baseline(repo: repo_model.Repo, opts: argparse.Namespace, current: ratchet.Violations, baseline) -> int:
    if opts.init_baseline:
        return baselines.init_baseline(repo, current)
    if opts.adopt:
        return baselines.adopt_language(repo, current, baseline, opts.adopt)
    return baselines.update_baseline(repo, current, baseline)


def main(argv: list[str]) -> int:
    opts = parse_args(argv)
    try:
        repo = repo_model.load()
        current, found, purposes = collect(repo, opts.fast)
    except (repo_model.ConfigError, linters.LinterError) as err:
        print(f"quality: {err}", file=sys.stderr)
        return 2
    failures = index.check(repo, found, purposes, opts.write_index)
    baseline = ratchet.load(repo.path_of("baseline"))
    if opts.init_baseline or opts.update_baseline or opts.adopt:
        baselines.report(failures)
        return write_baseline(repo, opts, current, baseline) or int(bool(failures))
    known = set(STRUCTURE_RULES) | set(repo.config.get("linters", [])) | set(patterns.help_lines(repo))
    failures += ratchet.regressions(current, baseline)
    failures += ratchet.improvements(current, baseline)
    failures += ratchet.stray_rules(baseline, known)
    if failures:
        baselines.report(["quality: FAILED", *failures])
        return 1
    print("quality: ok")
    summary(current, RULE_HELP | patterns.help_lines(repo))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
