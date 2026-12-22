# The declarative settings schema: its rules, and the value of each setting.
import re
import sys

KEY = re.compile(r"^[a-zA-Z][a-zA-Z0-9]{0,39}$")
TYPES = ("boolean", "string", "number", "choice")
# What the listing carries of a spec, so nothing unchecked reaches the shell.
PUBLIC = ("key", "type", "label", "description", "default", "min", "max", "step", "choices")


def _is_number(value):
    """A number a double holds: NaN, Infinity and huge integers are not."""
    if not isinstance(value, (int, float)) or isinstance(value, bool):
        return False
    return -sys.float_info.max <= value <= sys.float_info.max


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


def _shape_problem(spec):
    if not all(_is_number(spec[k]) for k in ("min", "max", "step") if k in spec):
        return "min, max and step must be finite numbers"
    if not isinstance(spec.get("description", ""), str):
        return "the description must be a string"
    return None


def problems(specs):
    """Why a `contributes.settings` list is invalid, one line each."""
    if not isinstance(specs, list):
        return ["contributes.settings must be a list"]
    found, seen = [], set()
    for spec in specs:
        key = spec.get("key") if isinstance(spec, dict) else None
        if not isinstance(key, str) or not KEY.fullmatch(key) or key in seen:
            found.append(f"settings: bad or repeated key {key!r}")
            continue
        seen.add(key)
        shape = _shape_problem(spec)
        if shape:
            found.append(f"setting {key}: {shape}")
        elif spec.get("type") not in TYPES or not isinstance(spec.get("label"), str):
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


def _public(spec):
    shown = {k: spec[k] for k in PUBLIC if k in spec}
    if spec["type"] == "choice":
        shown["choices"] = [{"value": c["value"], "label": c["label"]} for c in spec["choices"]]
    else:
        shown.pop("choices", None)
    return shown


def values(specs, saved):
    """Each spec with its `value`: the saved one if still valid."""
    saved = saved if isinstance(saved, dict) else {}
    result = []
    for spec in specs:
        value = saved.get(spec["key"])
        if not accepts(spec, value):
            value = spec["default"]
        result.append(dict(_public(spec), value=value))
    return result
