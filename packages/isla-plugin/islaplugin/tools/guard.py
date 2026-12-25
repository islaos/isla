# The helper guard: runs a plugin's helper between the shell and its limits,
# so a flood or a runaway never reaches the island's process.
import contextlib
import ctypes
import json
import os
import select
import signal
import subprocess
import sys
import time

from .limiter import Flood, Limiter


def _die_with_parent():
    ctypes.CDLL(None).prctl(1, signal.SIGKILL)


def _spawn(folder, argv):
    program = os.path.join(folder, argv[0]) if "/" in argv[0] else argv[0]
    return subprocess.Popen(
        [program, *argv[1:]],
        cwd=folder,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        start_new_session=True,
        preexec_fn=_die_with_parent,
    )


def _kill(child):
    with contextlib.suppress(ProcessLookupError):
        os.killpg(child.pid, signal.SIGKILL)


def _move(source, child, limiters):
    """Forwards one chunk; False once the helper or the shell is done."""
    chunk = os.read(source, 65536)
    if source == 0:
        if chunk:
            child.stdin.write(chunk)
            child.stdin.flush()
        return bool(chunk)
    out = 1 if source == child.stdout.fileno() else 2
    try:
        os.write(out, limiters[out].feed(chunk, time.monotonic()))
    except Flood:
        if out == 1:
            raise
        # Its log is only dropped, the helper stays.
        limiters[2].pending = b""
    return bool(chunk)


def _pump(child):
    """Forwards until an end; True when it is the helper's."""
    limiters = {1: Limiter(time.monotonic()), 2: Limiter(time.monotonic(), rate=5, burst=50)}
    sources = [0, child.stdout.fileno(), child.stderr.fileno()]
    while child.stdout.fileno() in sources:
        for source in select.select(sources, [], [])[0]:
            if _move(source, child, limiters):
                continue
            if source != child.stderr.fileno():
                return source != 0
            sources.remove(source)
    return True


def _status(child):
    """1 for a helper that failed. Its output can end a moment before its
    exit can be read, so this waits for it."""
    try:
        return 0 if child.wait(timeout=1) == 0 else 1
    except subprocess.TimeoutExpired:
        return 0


def run(folder, argv):
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    child = _spawn(folder, argv)
    try:
        return _status(child) if _pump(child) else 0
    except Flood as flood:
        print(json.dumps({"event": "failed", "reason": f"the helper {flood}"}), flush=True)
        return 3
    except BrokenPipeError:
        return 1
    finally:
        _kill(child)
        child.wait()
