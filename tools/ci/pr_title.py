#!/usr/bin/env python3
# Checks a pull request title against the commit title rule (the `title` job).
"""Fails a pull request title that breaks the commit title rule: `type(scope): description`, 50 characters at most, lowercase, no period.

The title comes from the PR_TITLE environment variable, never from an argument
a shell would have to expand.
"""

import os
import re
import sys

LIMIT = 50
SHAPE = re.compile(r"[a-z]+\([a-z0-9._/-]+\)!?: \S.*")


def problems(title):
    """Every way the title breaks the rule."""
    checks = [
        (not SHAPE.fullmatch(title), "is not `type(scope): description`"),
        (len(title) > LIMIT, f"is {len(title)} characters, the limit is {LIMIT}"),
        (title != title.lower(), "has uppercase letters"),
        (title.endswith("."), "ends with a period"),
    ]
    return [why for broken, why in checks if broken]


def main():
    found = problems(os.environ.get("PR_TITLE", ""))
    for why in found:
        print(f"The PR title {why}")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
