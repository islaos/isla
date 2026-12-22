#!/usr/bin/env python3
# The `policy` check: the PR title, and no gate loosened without the label.
"""Usage: policy.py, with GH_TOKEN, GITHUB_API_URL, GITHUB_REPOSITORY and NUMBER set.

CI runs the base branch's copy. The pull request is only data read from the
API: nothing from its head is checked out or run. Without the `gate-change`
label, a change to the rules, a lower or removed coverage floor and a new or
raised baseline entry fail; with it they are listed. Unreadable data and a base
other than the default branch always fail.
"""

import sys

import pull
from gates import grown_baseline, lowered_floors, parse_baseline, parse_floors, touched_rules
from pr_title import problems

LABEL = "gate-change"


def loosenings(data):
    """Every way the pull request loosens a gate, labelled or not."""
    base = parse_floors(data["base"][0]), parse_baseline(data["base"][1])
    head = parse_floors(data["head"][0]), parse_baseline(data["head"][1])
    loose = [f"{path} changed" for path in touched_rules(data["files"])]
    return loose + lowered_floors(base[0], head[0]) + grown_baseline(base[1], head[1])


def verdict(data):
    """(why it fails, what the label excuses); `data` is what pull.gather returns."""
    pr, target = data["pull"], data["pull"]["base"]
    found = [f"The PR title {why}" for why in problems(pr["title"])]
    if target["ref"] != target["repo"]["default_branch"]:
        found.append(f"the base is {target['ref']}, not the default branch")
    loose = loosenings(data)
    if LABEL in {label["name"] for label in pr["labels"]}:
        return found, loose
    return found + [f"{why} (needs the {LABEL} label)" for why in loose], []


def line(prefix, message):
    """One log line: the message holds pull request data, so no `::` may start a line."""
    text = "".join(c if c.isprintable() else repr(c)[1:-1] for c in message)
    # The runner also reads the older `##[command]`, anywhere in a line.
    return f"{prefix}: " + text.replace("##[", "# #[")


def main():
    try:
        found, excused = verdict(pull.from_environment())
    except (ValueError, KeyError, OSError) as broken:
        found, excused = [f"policy could not judge the pull request: {broken}"], []
    for why in excused:
        print(line(f"excused by {LABEL}", why))
    print("\n".join(line("policy", why) for why in found[:50]) or "policy: ok")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
