# The declarative settings schema: its rules, and the value of each setting.
import re

KEY = re.compile(r"^[a-zA-Z][a-zA-Z0-9]{0,39}$")
TYPES = ("boolean", "string", "number", "choice")


def _is_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def accepts(spec, value):
    """True when `value` is valid for the setting `spec`."""
    kind = spec.get("type")
    if kind == "boolean":
        return isinstance(value, bool)
    if kind == "string":
        return isinstance(value, str) and len(value) <= 500
    if kind == "choice":
        return value in [c.get("value") for c in spec.get("choices", [])]
    if not _is_number(value):
        return False
    return spec.get("min", value) <= value <= spec.get("max", value)


def _choices_ok(choices):
    if not isinstance(choices, list) or not choices:
        return False
    return all(
        isinstance(c, dict)
        and isinstance(c.get("value"), str)
        and isinstance(c.get("label"), str)
        for c in choices
    )


def problems(specs):
    """Why a `contributes.settings` list is invalid, one line each."""
    if not isinstance(specs, list):
        return ["contributes.settings must be a list"]
    found, seen = [], set()
    for spec in specs:
        key = spec.get("key") if isinstance(spec, dict) else None
        if not isinstance(key, str) or not KEY.match(key) or key in seen:
            found.append(f"settings: bad or repeated key {key!r}")
            continue
        seen.add(key)
        if spec.get("type") not in TYPES or not isinstance(spec.get("label"), str):
            found.append(f"setting {key}: needs a label and a type of {TYPES}")
        elif spec["type"] == "choice" and not _choices_ok(spec.get("choices")):
            found.append(f"setting {key}: choices need a value and a label")
        elif not accepts(spec, spec.get("default")):
            found.append(f"setting {key}: the default does not fit the type")
    return found


def parse(spec, text):
    """A command line value for `spec`; ValueError when it does not fit."""
    value = text
    if spec["type"] == "boolean":
        value = {"true": True, "on": True, "false": False, "off": False}.get(text)
    elif spec["type"] == "number":
        value = float(text)
        value = int(value) if value.is_integer() else value
    if not accepts(spec, value):
        raise ValueError(f"{text!r} is not a valid {spec['type']} for {spec['key']}")
    return value


def values(specs, saved):
    """Each spec with its `value`: the saved one if still valid."""
    result = []
    for spec in specs:
        value = saved.get(spec["key"])
        if not accepts(spec, value):
            value = spec["default"]
        result.append(dict(spec, value=value))
    return result
