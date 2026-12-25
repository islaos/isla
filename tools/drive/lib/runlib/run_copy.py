# The fake rclone's transfers for run.py: the timed copy, the upload limit and --max-transfer cuts, and moving a replaced file into the backup dir.
import os
import shutil
import time

import plan
import state
from log import UPLOAD_LIMIT, UPLOAD_URL

TICK = 0.1
LIMIT_AT = 0.4  # share of the bytes sent before the upload limit hits
CUT = "max transfer limit reached as set by --max-transfer"


class CopyMixin:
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
            self.log.error(
                f"Received upload limit error: {UPLOAD_LIMIT}",
                obj=f"Google drive root '{state.split(self.dst_spec)[1]}'",
            )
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
