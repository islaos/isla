# Talking to the sandbox for rows.py: its command, the state the island reports, and the screenshots taken.
import json
import os
import subprocess

SANDBOX = os.environ["ISLA_SANDBOX"]
BIN = os.environ.get("ISLA_SANDBOX_BIN", "isla-sandbox")
LOCK_MARK = os.path.join(SANDBOX, "guide-lock-mark")
SCREEN = "DP-2"


def sb(*args):
    out = subprocess.run([BIN, "-s", SANDBOX, *args], capture_output=True, text=True, timeout=30)
    return out.stdout.strip()


def ipc(target, fn, *args):
    return sb("qs", "ipc", "call", target, fn, *args)


def as_json(text, empty):
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        return empty


def state():
    return as_json(ipc("isladevguide", "state"), {})


def shots():
    folder = os.path.join(SANDBOX, "pictures", "Screenshots")
    return len(os.listdir(folder)) if os.path.isdir(folder) else 0
