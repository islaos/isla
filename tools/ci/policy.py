#!/usr/bin/env python3
# The `policy` check: the PR title, and no gate loosened without the label.
"""Usage: policy.py, with GH_TOKEN, GITHUB_API_URL, GITHUB_REPOSITORY and NUMBER set.

CI runs the base branch's copy. The pull request is only data read from the
API: nothing from its head is checked out or run. Without the `gate-change`
label, a change to the rules, a lower or removed coverage floor and a new or
raised baseline entry fail. Unreadable data always fails.
"""

import sys

import pull
from gates import grown_baseline, lowered_floors, parse_baseline, parse_floors, touched_rules
from pr_title import problems

LABEL = "gate-change"


def verdict(data):
    """Why the pull request fails; `data` is what pull.gather returns."""
    base = parse_floors(data["base"][0]), parse_baseline(data["base"][1])
    head = parse_floors(data["head"][0]), parse_baseline(data["head"][1])
    found = [f"The PR title {why}" for why in problems(data["pull"]["title"])]
    if LABEL not in {label["name"] for label in data["pull"]["labels"]}:
        loose = [f"{path} changed" for path in touched_rules(data["files"])]
        loose += lowered_floors(base[0], head[0]) + grown_baseline(base[1], head[1])
        found += [f"{why} (needs the {LABEL} label)" for why in loose]
    return found


def main():
    try:
        found = verdict(pull.from_environment())
    except (ValueError, KeyError, OSError) as broken:
        found = [f"policy could not judge the pull request: {broken}"]
    print("\n".join(found[:50]) or "policy: ok")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
