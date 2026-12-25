# Ratchet: compare current violations with quality-baseline.json, which may only shrink.
import json
from pathlib import Path

Violations = dict[str, dict[str, int]]

UPDATE_HINT = "run `nix run .#quality -- --update-baseline`"


def load(path: Path) -> Violations:
    if not path.is_file():
        return {}
    return parse(path.read_text(encoding="utf-8"))


def _reject(constant: str):
    raise ValueError(f"{constant} is not a number")


def _unique(pairs):
    if len(dict(pairs)) != len(pairs):
        raise ValueError("a key appears twice")
    return dict(pairs)


def parse(text: str) -> Violations:
    """The baseline, or ValueError: a NaN count would pass every comparison."""
    data = json.loads(text, parse_constant=_reject, object_pairs_hook=_unique)
    entries = data.values() if isinstance(data, dict) else [None]
    if not all(isinstance(rule, dict) for rule in entries):
        raise ValueError("the baseline must map each rule to its entries")
    if not all(type(count) is int and count >= 0 for rule in entries for count in rule.values()):
        raise ValueError("every baseline count must be a non-negative integer")
    return data


def save(path: Path, baseline: Violations) -> None:
    ordered = {rule: dict(sorted(entries.items())) for rule, entries in sorted(baseline.items())}
    path.write_text(json.dumps(ordered, indent=2) + "\n", encoding="utf-8")


def regressions(current: Violations, baseline: Violations) -> list[str]:
    """New violations and baselined values that got worse."""
    out = []
    for rule, entries in sorted(current.items()):
        known = baseline.get(rule, {})
        for key, value in sorted(entries.items()):
            if key not in known:
                out.append(f"{rule}: {key} = {value} (new violation)")
            elif value > known[key]:
                out.append(f"{rule}: {key} worsened {known[key]} -> {value}")
    return out


def improvements(current: Violations, baseline: Violations) -> list[str]:
    """Baselined entries that are fixed or better, so the baseline must shrink."""
    out = []
    for rule in sorted(current):
        now = current[rule]
        for key, old in sorted(baseline.get(rule, {}).items()):
            value = now.get(key, 0)
            if value < old:
                state = "fixed" if value == 0 else f"{old} -> {value}"
                out.append(f"{rule}: {key} improved ({state}); {UPDATE_HINT}")
    return out


def stray_rules(baseline: Violations, known_rules: set[str]) -> list[str]:
    return [
        f"baseline rule `{rule}` is not checked here; remove it from the baseline"
        for rule in sorted(set(baseline) - known_rules)
        if baseline[rule]
    ]


def adopt(current: Violations, baseline: Violations, paths: set[str]) -> Violations:
    """The baseline plus every violation of `paths`, the files of a language it has never
    seen: its debt goes in once, and ValueError if any of them is already there."""

    def of_paths(rules: Violations) -> Violations:
        return {
            rule: {key: value for key, value in entries.items() if key.split(":", 1)[0] in paths}
            for rule, entries in rules.items()
        }

    if any(of_paths(baseline).values()):
        raise ValueError("the baseline already holds files of that language")
    debt = {rule: entries for rule, entries in of_paths(current).items() if entries}
    return {rule: baseline.get(rule, {}) | debt.get(rule, {}) for rule in baseline | debt}


def shrink(current: Violations, baseline: Violations) -> Violations:
    """Lower or drop baselined entries for the rules that ran; never add or raise."""
    updated = {rule: dict(entries) for rule, entries in baseline.items()}
    for rule, now in current.items():
        kept = {}
        for key, old in baseline.get(rule, {}).items():
            if now.get(key, 0) > 0:
                kept[key] = min(old, now[key])
        updated[rule] = kept
    return updated
