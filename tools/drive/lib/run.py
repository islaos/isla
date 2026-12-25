# The fake rclone's copy, copyto and sync: dry runs, timed transfers with rclone's stats lines, --backup-dir, --max-delete, --max-transfer and the failure switches.
import os
import pathlib
import signal
import time

import plan
import state
from log import FILES_URL, Log, blocked, suffix
from runlib.run_copy import CopyMixin
from runlib.run_flags import duration, size_flag
from runlib.run_stats import StatsMixin


class Stopped(Exception):
    pass


class Transfer(CopyMixin, StatsMixin):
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
            raise SystemExit(128 + (signal.SIGINT if str(stop) == "interrupt" else signal.SIGTERM)) from stop
        if self.cmd == "sync" and self.src.is_dir():
            plan.prune(self.plan.dst, self.src)
        self.stats([])

    def on_signal(self, signum, _frame):
        raise Stopped("interrupt" if signum == signal.SIGINT else "terminated")

    def dry_run(self) -> None:
        for c in self.plan.copies:
            self.log.notice(
                f"Skipped copy as --dry-run is set (size {suffix(c.size)})", obj=c.rel, skipped="copy", size=c.size
            )
            self.transfers += 1
            self.bytes += c.size
        action = "move into backup dir" if self.backup else "delete"
        for rel, size in self.plan.deletes:
            self.count_delete(rel)
            self.log.notice(
                f"Skipped {action} as --dry-run is set (size {suffix(size)})", obj=rel, skipped=action, size=size
            )
        self.stats([])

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


def transfer(log: Log, cmd: str, args: list, flags: dict) -> None:
    if len(args) != 2:
        log.fatal(cmd, f"command {cmd} needs 2 arguments maximum: you provided {len(args)} non flag arguments: {args}")
    Transfer(log, cmd, args, flags).run()
