# The commands that write the baseline: create it, shrink it, or adopt a newly listed language.
import sys

from core import ratchet
from core.repo import Repo


def report(failures: list[str]) -> None:
    for line in failures:
        print(line, file=sys.stderr)


def init_baseline(repo: Repo, current: ratchet.Violations) -> int:
    path = repo.path_of("baseline")
    if path.exists():
        print(f"{path.name} already exists; --init-baseline only creates it", file=sys.stderr)
        return 1
    ratchet.save(path, current)
    print(f"wrote {path.name} with {sum(map(len, current.values()))} entries")
    return 0


def update_baseline(repo: Repo, current: ratchet.Violations, baseline) -> int:
    """Shrink the rules the baseline knows; seed the ones it has never seen, so adding a
    rule to the config baselines its existing debt once instead of failing forever."""
    known = {rule: entries for rule, entries in current.items() if rule in baseline}
    seeded = {rule: entries for rule, entries in current.items() if rule not in baseline}
    worse = ratchet.regressions(known, baseline)
    if worse:
        report(["--update-baseline never adds or raises entries; fix these first:", *worse])
        return 1
    ratchet.save(repo.path_of("baseline"), ratchet.shrink(known, baseline) | seeded)
    for rule, entries in sorted(seeded.items()):
        print(f"seeded new rule `{rule}` with {len(entries)} entries")
    print("baseline updated")
    return 0


def adopt_language(repo: Repo, current: ratchet.Violations, baseline, language: str) -> int:
    paths = {path for path, lang in repo.sources.items() if lang == language}
    try:
        ratchet.save(repo.path_of("baseline"), ratchet.adopt(current, baseline, paths))
    except ValueError as err:
        report([f"--adopt {language}: {err}"])
        return 1
    print(f"adopted `{language}`: {len(paths)} files")
    return 0
