# The baseline: known violations may stay, but only ever shrink.
import json
import os

BASELINE = "quality-baseline.json"


def load(root):
    path = os.path.join(root, BASELINE)
    if not os.path.exists(path):
        return None
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(root, baseline):
    clean = {rule: dict(sorted(v.items())) for rule, v in sorted(baseline.items()) if v}
    with open(os.path.join(root, BASELINE), "w", encoding="utf-8") as f:
        json.dump(clean, f, indent=2, sort_keys=True)
        f.write("\n")


def compare(baseline, current):
    """(kind, rule, key, now, before) for every difference, kind being
    `new` or `worse` (blocking) or `better` (the baseline must shrink).
    Only the rules in `current` (the ones that ran) are compared."""
    out = []
    for rule, now in sorted(current.items()):
        before = baseline.get(rule, {})
        for key in sorted(set(now) | set(before)):
            n, b = now.get(key, 0), before.get(key, 0)
            if key not in before:
                out.append(("new", rule, key, n, None))
            elif n > b:
                out.append(("worse", rule, key, n, b))
            elif n < b:
                out.append(("better", rule, key, n, b))
    return out


def shrink(baseline, current):
    """The baseline lowered to `current`; refuses anything new or worse."""
    blocking = [d for d in compare(baseline, current) if d[0] != "better"]
    if blocking:
        return None, blocking
    merged = dict(baseline)
    for rule, now in current.items():
        merged[rule] = {k: v for k, v in now.items() if k in baseline.get(rule, {})}
    return merged, []
