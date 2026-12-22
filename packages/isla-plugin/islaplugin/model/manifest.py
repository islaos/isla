# plugin.json: read it and say why it is invalid.
import re
from pathlib import Path

from . import contributes, paths, strict

API_VERSION = 1
ID = re.compile(r"^[a-z0-9]+([.-][a-z0-9]+)*$")
VERSION = re.compile(r"^\d+\.\d+\.\d+([-+][0-9A-Za-z.-]+)?$")
TEXT = ("description", "author", "license")
KEYS = {"$schema", "id", "name", "version", "apiVersion", "permissions",
        "contributes", "helper", *TEXT}


def is_id(value):
    return isinstance(value, str) and len(value) <= 64 and bool(ID.fullmatch(value))


def _line(value, limit):
    return isinstance(value, str) and len(value) <= limit and value.isprintable()


def _helper_problem(argv, root):
    if not isinstance(argv, list) or not argv:
        return "helper must be a non empty list of arguments"
    if not all(isinstance(a, str) and a and "\0" not in a for a in argv):
        return "helper arguments must be non empty strings"
    program = argv[0]
    if "/" in program:
        if not paths.is_safe_relative(program) or not Path(root, program).is_file():
            return f"helper: {program} is not a file in the plugin folder"
    return None


def _permissions_problem(permissions):
    if isinstance(permissions, list) and all(_line(p, 80) for p in permissions):
        return None
    return "permissions must be a list of short lines"


def _field_problems(data):
    found = [f"unknown key {k!r}" for k in sorted(set(data) - KEYS)]
    checks = [
        (data.get("apiVersion") == API_VERSION, f"apiVersion {data.get('apiVersion')!r} is not {API_VERSION}"),
        (is_id(data.get("id")), f"bad id {data.get('id')!r}"),
        (_line(data.get("name"), 60) and data.get("name"), "name must be one short line"),
        (VERSION.fullmatch(str(data.get("version", ""))), "version must look like 1.2.3"),
    ]
    checks += [(_line(data.get(k, ""), 300), f"{k} must be one line") for k in TEXT]
    return found + [message for ok, message in checks if not ok]


def problems(data, root):
    """Why the parsed manifest of the plugin in `root` is invalid."""
    if not isinstance(data, dict):
        return ["plugin.json must hold an object"]
    helper = _helper_problem(data["helper"], root) if "helper" in data else None
    others = [_permissions_problem(data.get("permissions", [])), helper]
    found = _field_problems(data) + [p for p in others if p]
    return found + contributes.problems(data.get("contributes", {}), root)


def load(root):
    """(manifest or {}, problems) of the plugin folder `root`."""
    file = Path(root, "plugin.json")
    try:
        if not paths.inside(root, file) or file.stat().st_size > 65536:
            return {}, ["plugin.json is too big or leaves the folder"]
        data = strict.loads(file.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return {}, ["plugin.json is missing"]
    except (OSError, ValueError) as error:
        return {}, [f"plugin.json cannot be read: {error}"]
    return (data if isinstance(data, dict) else {}), problems(data, root)
