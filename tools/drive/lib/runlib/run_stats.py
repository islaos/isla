# The fake rclone's stats lines for run.py: the counters as rclone's JSON log and its text block.
import time

from log import byte_unit


class StatsMixin:
    def stats(self, active: list) -> None:
        elapsed = time.monotonic() - self.started
        rate = self.bytes / elapsed if elapsed > 0 else 0
        eta = int((self.total - self.bytes) / rate) if rate > 0 and self.total > self.bytes else None
        stats = {
            "bytes": int(self.bytes),
            "checks": self.checks,
            "deletedDirs": 0,
            "deletes": self.deletes,
            "elapsedTime": round(elapsed, 3),
            "errors": 0,
            "eta": eta,
            "fatalError": False,
            "renames": 0,
            "retryError": False,
            "serverSideCopies": 0,
            "serverSideCopyBytes": 0,
            "serverSideMoveBytes": 0,
            "serverSideMoves": 0,
            "speed": rate,
            "totalBytes": self.total,
            "totalChecks": self.checks,
            "totalTransfers": len(self.plan.copies),
            "transferTime": round(elapsed, 3),
            "transfers": self.transfers,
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
            "bytes": int(sent),
            "dstFs": self.dst_spec,
            "eta": int((c.size - sent) / speed) if speed > 0 else None,
            "group": "global_stats",
            "name": c.rel,
            "percentage": int(100 * sent / c.size) if c.size else 100,
            "size": c.size,
            "speed": speed,
            "speedAvg": speed,
            "srcFs": self.src_spec,
        }
