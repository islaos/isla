# The fake rclone's copy, copyto and sync: dry runs, timed transfers with rclone's stats lines, --backup-dir, --max-delete, --max-transfer and the failure switches.
import os
import pathlib
import re
import shutil
import signal
import time

import plan
import state
from log import FILES_URL, UPLOAD_LIMIT, UPLOAD_URL, Log, blocked, byte_unit, suffix

TICK = 0.1
LIMIT_AT = 0.4  # share of the bytes sent before the upload limit hits
CUT = "max transfer limit reached as set by --max-transfer"
UNITS = {"b": 0, "k": 1, "m": 2, "g": 3, "t": 4, "p": 5}


class Stopped(Exception):
    pass


def duration(text: str) -> float:
    units = {"ms": 0.001, "s": 1, "m": 60, "h": 3600}
    for unit in ("ms", "s", "m", "h"):
        if text.endswith(unit) and text[: -len(unit)].replace(".", "", 1).isdigit():
            return float(text[: -len(unit)]) * units[unit]
    return float(text) if text.replace(".", "", 1).isdigit() else 60


def size_flag(text) -> int | None:
    """Bytes of an rclone size (64Mi, 100k, 1G, 512 in KiB as rclone reads it), None for off or -1."""
    match = re.fullmatch(r"(\d+(?:\.\d+)?)([bkmgtp]?)i?b?", str(text).strip().lower())
    if text in (None, "off", "-1") or not match:
        return None
    return int(float(match[1]) * 1024 ** UNITS[match[2] or "k"])


class Transfer:
    def __init__(self, log: Log, cmd: str, args: list, flags: dict):
        self.log, self.cmd, self.flags = log, cmd, flags
        self.src_spec, self.dst_spec = args[0], args[1]
        self.src = self.endpoint(args[0], FILES_URL)
        self.dst = self.endpoint(args[1], FILES_URL)
        backup = flags.get("--backup-dir")
        self.backup = self.endpoint(backup, FILES_URL) if backup else None
        self.remote = state.split(args[1])[0]
        self.max_delete = int(flags.get("--max-delete", -1))
        self.max_transfer = size_flag(flags.get("--max-transfer"))
        if str(flags.get("--cutoff-mode", "hard")).lower() != "hard":
            log.fatal(cmd, "the fake knows only --cutoff-mode hard")
        self.stats_every = duration(str(flags.get("--stats", "1m")))
        self.stats_level = str(flags.get("--stats-log-level", "info")).lower()
        self.bytes = self.done = self.transfers = self.deletes = self.checks = 0
        self.started = time.monotonic()

    def endpoint(self, spec: str, url: str) -> pathlib.Path:
        remote, rel = state.split(spec)
        if remote is not None:
            if remote not in state.remotes():
                self.log.no_remote(remote)
            self.fail_if_blocked(remote, url, f"Google drive root '{rel}'", "error reading destination directory: ")
        return state.resolve(remote, rel)

    def fail_if_blocked(self, remote, url: str, obj: str, prefix: str) -> None:
        err = remote and blocked(remote, url)
        if err:
            self.log.error(prefix + err, obj=obj)
            self.log.fatal(self.cmd, err)

    def run(self) -> None:
        if not self.src.exists():
            self.log.fatal(self.cmd, "directory not found", 3)
        self.plan = plan.make(self.src, self.dst, self.cmd)
        self.checks = self.plan.unchanged + sum(c.replace for c in self.plan.copies)
        self.total = sum(c.size for c in self.plan.copies)
        if "--dry-run" in self.flags:
            return self.dry_run()
        self.plan.dst.mkdir(parents=True, exist_ok=True)
        for sig in (signal.SIGINT, signal.SIGTERM):
            signal.signal(sig, self.on_signal)
        try:
            self.copy_all()
            self.delete_all()
        except Stopped as stop:
            self.log.notice(f"Signal received: {stop}")
            self.stats([])
            raise SystemExit(128 + (signal.SIGINT if str(stop) == "interrupt" else signal.SIGTERM))
        if self.cmd == "sync" and self.src.is_dir():
            plan.prune(self.plan.dst, self.src)
        self.stats([])

    def on_signal(self, signum, _frame):
        raise Stopped("interrupt" if signum == signal.SIGINT else "terminated")

    def dry_run(self) -> None:
        for c in self.plan.copies:
            self.log.notice(f"Skipped copy as --dry-run is set (size {suffix(c.size)})", obj=c.rel, skipped="copy", size=c.size)
            self.transfers += 1
            self.bytes += c.size
        action = "move into backup dir" if self.backup else "delete"
        for rel, size in self.plan.deletes:
            self.count_delete(rel)
            self.log.notice(f"Skipped {action} as --dry-run is set (size {suffix(size)})", obj=rel, skipped=action, size=size)
        self.stats([])

    def copy_all(self) -> None:
        queue = list(self.plan.copies)
        active, last = [], time.monotonic()
        # Downloads (a preview's copyto into a local folder) are instant; uploads take the set run length.
        seconds = float(state.settings().get("seconds", 30)) if self.remote else 0
        speed = self.total / seconds if seconds > 0 else float("inf")
        transfers = int(self.flags.get("--transfers", 4))
        while queue or active:
            while queue and len(active) < transfers:
                active.append([queue.pop(0), 0, 0.0])
            if seconds > 0:
                time.sleep(TICK)
            self.advance(active, speed * TICK / len(active))
            for item in [i for i in active if i[1] >= i[0].size]:
                active.remove(item)
                self.finish(item[0])
            self.check_switches(active)
            if self.stats_every > 0 and time.monotonic() - last >= self.stats_every:
                last = time.monotonic()
                self.stats(active)

    def check_switches(self, active: list) -> None:
        obj = active[0][0].rel if active else ""
        self.fail_if_blocked(self.remote, UPLOAD_URL, obj, "Failed to copy: ")
        hit = self.bytes >= LIMIT_AT * self.total
        if self.remote and hit and self.plan.copies and state.switch_on("uploadLimit", self.remote):
            self.log.error(f"Received upload limit error: {UPLOAD_LIMIT}", obj=f"Google drive root '{state.split(self.dst_spec)[1]}'")
            self.log.error(f"Failed to copy: {UPLOAD_LIMIT}", obj=obj)
            self.stats(active)
            self.log.fatal(self.cmd, UPLOAD_LIMIT, 7)

    def advance(self, active: list, share: float) -> None:
        """One tick: `share` more bytes of each file in flight, cut past --max-transfer."""
        for item in active:
            item[2] = min(share, item[0].size - item[1]) / TICK
            item[1] = min(item[0].size, item[1] + share)
        self.bytes = self.done + sum(i[1] for i in active)
        if self.max_transfer is not None and self.bytes > self.max_transfer:
            self.cut(active)

    def cut(self, active: list) -> None:
        """rclone's hard cutoff: the files in flight are dropped, and it exits 8."""
        for item in active:
            rel = item[0].rel
            self.log.notice(f"Removing partially written file on error: {CUT}", obj=f"{rel}.{os.getpid():08x}.partial")
            self.log.error(f"Failed to copy: {CUT}", obj=rel)
        self.log.error("Fatal error received - not attempting retries", source="cmd/cmd.go:1")
        self.log.notice(f"Failed to {self.cmd}: {CUT}", source="cmd/cmd.go:1")
        raise SystemExit(8)

    def finish(self, c: plan.Copy) -> None:
        dst = self.plan.dst / c.rel
        if c.replace and self.backup:
            self.to_backup(c.rel)
        state.put_file(dst, c.size, c.mtime, c.src)
        self.transfers += 1
        self.done += c.size
        self.log.info("Copied (replaced existing)" if c.replace else "Copied (new)", obj=c.rel, size=c.size)

    def to_backup(self, rel: str) -> None:
        target = self.backup / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(self.plan.dst / rel, target)
        self.log.info("Moved into backup dir", obj=rel)

    def count_delete(self, rel: str) -> None:
        self.checks += 1
        self.deletes += 1
        if 0 <= self.max_delete < self.deletes:
            self.deletes -= 1
            self.log.error("Couldn't delete: --max-delete threshold reached", obj=rel)
            self.stats([])
            self.log.fatal(self.cmd, "--max-delete threshold reached", 7)

    def delete_all(self) -> None:
        for rel, _ in self.plan.deletes:
            self.count_delete(rel)
            if self.backup:
                self.to_backup(rel)
            else:
                os.unlink(self.plan.dst / rel)
                self.log.info("Deleted", obj=rel)

    def stats(self, active: list) -> None:
        elapsed = time.monotonic() - self.started
        rate = self.bytes / elapsed if elapsed > 0 else 0
        eta = int((self.total - self.bytes) / rate) if rate > 0 and self.total > self.bytes else None
        stats = {
            "bytes": int(self.bytes), "checks": self.checks, "deletedDirs": 0, "deletes": self.deletes,
            "elapsedTime": round(elapsed, 3), "errors": 0, "eta": eta, "fatalError": False, "renames": 0,
            "retryError": False, "serverSideCopies": 0, "serverSideCopyBytes": 0, "serverSideMoveBytes": 0,
            "serverSideMoves": 0, "speed": rate, "totalBytes": self.total, "totalChecks": self.checks,
            "totalTransfers": len(self.plan.copies), "transferTime": round(elapsed, 3), "transfers": self.transfers,
        }
        if active:
            stats["transferring"] = [self.transferring(i) for i in active]
        pct = int(100 * self.bytes / self.total) if self.total else 0
        msg = (
            f"\nTransferred:   \t{byte_unit(self.bytes)} / {byte_unit(self.total)}, {pct}%, {byte_unit(rate)}/s, ETA {'-' if eta is None else f'{eta}s'}\n"
            f"Checks:        \t{self.checks} / {self.checks}\nDeleted:       \t{self.deletes}\n"
            f"Transferred:   \t{self.transfers} / {len(self.plan.copies)}\nElapsed time:  \t{elapsed:.1f}s\n"
        )
        self.log.emit(self.stats_level, msg, source="accounting/stats.go:1", stats=stats)

    def transferring(self, item: list) -> dict:
        c, sent, speed = item
        return {
            "bytes": int(sent), "dstFs": self.dst_spec, "eta": int((c.size - sent) / speed) if speed > 0 else None,
            "group": "global_stats", "name": c.rel, "percentage": int(100 * sent / c.size) if c.size else 100,
            "size": c.size, "speed": speed, "speedAvg": speed, "srcFs": self.src_spec,
        }


def transfer(log: Log, cmd: str, args: list, flags: dict) -> None:
    if len(args) != 2:
        log.fatal(cmd, f"command {cmd} needs 2 arguments maximum: you provided {len(args)} non flag arguments: {args}")
    Transfer(log, cmd, args, flags).run()
