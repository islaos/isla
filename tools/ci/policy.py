#!/usr/bin/env python3
# The `policy` check: the PR title, and no gate loosened without the label.
"""Usage: policy.py PR_JSON BASE_REF, run at the root of the checkout.

PR_JSON is the pull request as the API returns it: its title and labels are
data read from a file, never text a shell expands. Against BASE_REF, a lower or
removed coverage floor and a new or raised quality baseline entry fail, unless
the pull request carries the `gate-change` label.
"""

import json
import subprocess
import sys
from pathlib import Path

from pr_title import problems

LABEL = "gate-change"
FLOORS = "tools/coverage/floors.json"
BASELINE = "quality-baseline.json"


def lowered_floors(base, head):
    """One message per floor that went down or away."""
    found = [f"coverage floor {name} removed" for name in sorted(base.keys() - head.keys())]
    shared = sorted(base.keys() & head.keys())
    return found + [f"coverage floor {n} lowered {base[n]} -> {head[n]}" for n in shared if head[n] < base[n]]


def grown_baseline(base, head):
    """One message per baseline entry that is new or has a higher count."""
    found = []
    for rule, entries in sorted(head.items()):
        old = base.get(rule, {})
        for key, count in sorted(entries.items()):
            if key not in old:
                found.append(f"baseline {rule}: new entry {key} ({count})")
            elif count > old[key]:
                found.append(f"baseline {rule}: {key} raised {old[key]} -> {count}")
    return found


def verdict(pull, base, head):
    """Why the pull request fails; `base` and `head` are (floors, baseline)."""
    found = [f"The PR title {why}" for why in problems(pull["title"])]
    if LABEL not in {label["name"] for label in pull["labels"]}:
        loose = lowered_floors(base[0], head[0]) + grown_baseline(base[1], head[1])
        found += [f"{why} (needs the {LABEL} label)" for why in loose]
    return found


def at_ref(ref, path):
    """The JSON file at `ref`, empty when it does not exist there."""
    listed = subprocess.run(["git", "ls-tree", "--name-only", ref, "--", path],
                            check=True, capture_output=True, text=True).stdout
    if not listed.strip():
        return {}
    shown = subprocess.run(["git", "show", f"{ref}:{path}"], check=True, capture_output=True, text=True)
    return json.loads(shown.stdout)


def in_tree(path):
    """The JSON file in the checkout, empty when it is gone."""
    file = Path(path)
    return json.loads(file.read_text()) if file.exists() else {}


def main(argv):
    pull = json.loads(Path(argv[0]).read_text())
    base = [at_ref(argv[1], path) for path in (FLOORS, BASELINE)]
    head = [in_tree(path) for path in (FLOORS, BASELINE)]
    found = verdict(pull, base, head)
    print("\n".join(found[:50]) or "policy: ok")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
