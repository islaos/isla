# Checks a pull request title against the commit title rule (part of policy.py).
"""Fails a pull request title that breaks the commit title rule: `type(scope): description`, 50 characters at most, lowercase, no period.
"""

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
