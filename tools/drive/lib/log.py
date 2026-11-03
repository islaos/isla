# The fake rclone's log on stderr, as rclone writes it: text lines, or JSON objects with --use-json-log, and its error texts.
import datetime
import json
import sys

import state

FILES_URL = "https://www.googleapis.com/drive/v3/files?alt=json&fields=files%28id%2Cname%2Csize%2CmimeType%2CmodifiedTime%29&prettyPrint=false"
ABOUT_URL = "https://www.googleapis.com/drive/v3/about?alt=json&fields=storageQuota&prettyPrint=false"
UPLOAD_URL = "https://www.googleapis.com/upload/drive/v3/files?alt=json&uploadType=resumable"
UPLOAD_LIMIT = "googleapi: Error 403: User rate limit exceeded., userRateLimitExceeded"
DENIED = "failed to get token: oauth2: \"access_denied\" \"The user denied access\""
LEVELS = {"debug": 0, "info": 1, "notice": 2, "error": 3, "critical": 4}


def blocked(remote: str, url: str):
    """The error a call to `url` gets from `remote`'s switches, or None. Offline wins: no token refresh gets through."""
    if state.switch_on("offline", remote):
        host = url.split("/")[2]
        return f'Get "{url}": dial tcp: lookup {host}: no such host'
    if state.switch_on("signedOut", remote):
        return (
            f'Get "{url}": couldn\'t fetch token: invalid_grant: maybe token expired? - try refreshing with '
            f'"rclone config reconnect {remote}:"'
        )
    return None


def suffix(n: float) -> str:
    """rclone's SizeSuffix: 1.799Mi."""
    for unit in ("", "Ki", "Mi", "Gi", "Ti"):
        if abs(n) < 1024 or unit == "Ti":
            text = f"{n:.3f}".rstrip("0").rstrip(".")
            return text + unit
        n /= 1024
    return str(n)


def byte_unit(n: float) -> str:
    text = suffix(n)
    return (text[:-2] + " " + text[-2:] + "B") if text[-1] == "i" else text + " B"


class Log:
    def __init__(self, flags: dict):
        self.json = "--use-json-log" in flags
        level = str(flags.get("--log-level", "")).lower()
        verbose = any(k in flags for k in ("-v", "-vv", "--verbose")) or level in ("info", "debug")
        self.min = LEVELS["info" if verbose else "notice"]

    def emit(self, level: str, msg: str, obj: str | None = None, source: str = "operations/operations.go:1", **fields):
        if LEVELS[level] < self.min:
            return
        now = datetime.datetime.now().astimezone()
        if self.json:
            line = {"time": now.isoformat(timespec="microseconds"), "level": level, "msg": msg, "source": source}
            if obj is not None:
                line.update(object=obj, objectType="*drive.Object")
            line.update(fields)
            sys.stderr.write(json.dumps(line, ensure_ascii=False) + "\n")
        else:
            head = now.strftime("%Y/%m/%d %H:%M:%S") + f" {level.upper():<6}: "
            sys.stderr.write(head + (f"{obj}: " if obj is not None else "") + msg + "\n")
        sys.stderr.flush()

    def notice(self, msg: str, obj: str | None = None, **fields):
        self.emit("notice", msg, obj, **fields)

    def info(self, msg: str, obj: str | None = None, **fields):
        self.emit("info", msg, obj, **fields)

    def error(self, msg: str, obj: str | None = None, **fields):
        self.emit("error", msg, obj, **fields)

    def fatal(self, what: str, msg: str, code: int = 1):
        self.emit("critical", f"Failed to {what}: {msg}", source="cmd/cmd.go:1")
        raise SystemExit(code)

    def no_remote(self, remote: str):
        self.fatal(f'create file system for "{remote}:"', f'didn\'t find section in config file ("{remote}")')
