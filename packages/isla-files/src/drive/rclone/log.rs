//! rclone's log lines: `--use-json-log` objects (level, msg, stats, the
//! dry run's skipped objects) and plain text lines, and the stats in the
//! shape of PROTOCOL.md's Status `stats`.

use serde::{Deserialize, Serialize};
use serde_json::Value;

/// One file rclone is moving now.
#[derive(Serialize, Deserialize, Default, Clone, Debug, PartialEq)]
#[serde(default)]
pub struct Transfer {
    pub name: String,
    pub size: u64,
    pub bytes: u64,
    pub speed: u64,
}

/// Progress of a run: bytes and files done of the totals rclone knows so
/// far, bytes per second and seconds left (0 while unknown).
#[derive(Serialize, Deserialize, Default, Clone, Debug, PartialEq)]
#[serde(default, rename_all = "camelCase")]
pub struct Stats {
    pub bytes: u64,
    pub total_bytes: u64,
    pub files: u64,
    pub total_files: u64,
    pub speed: u64,
    pub eta: u64,
    pub transferring: Vec<Transfer>,
    /// Files removed from Drive (or moved to the older versions); not on
    /// the wire, it goes to the run's `result`.
    #[serde(skip)]
    pub deletes: u64,
}

fn num(value: &Value) -> u64 {
    value.as_u64().or_else(|| value.as_f64().map(|f| f.max(0.0).round() as u64)).unwrap_or(0)
}

impl Stats {
    /// The stats object of an rclone stats line.
    pub fn from_rclone(stats: &Value) -> Stats {
        let transferring = stats["transferring"].as_array().map(Vec::as_slice).unwrap_or_default();
        Stats {
            bytes: num(&stats["bytes"]),
            total_bytes: num(&stats["totalBytes"]),
            files: num(&stats["transfers"]),
            total_files: num(&stats["totalTransfers"]),
            speed: num(&stats["speed"]),
            eta: num(&stats["eta"]),
            transferring: transferring
                .iter()
                .map(|t| Transfer {
                    name: t["name"].as_str().unwrap_or_default().to_owned(),
                    size: num(&t["size"]),
                    bytes: num(&t["bytes"]),
                    speed: num(&t["speed"]),
                })
                .collect(),
            deletes: num(&stats["deletes"]),
        }
    }
}

/// One line rclone wrote to stderr.
#[derive(Debug, Clone)]
pub struct LogLine {
    /// `error`, `notice`, `info`...; "" for a line that is not JSON.
    pub level: String,
    pub msg: String,
    pub stats: Option<Stats>,
    pub raw: Value,
}

impl LogLine {
    pub fn parse(line: &str) -> LogLine {
        let raw: Value = serde_json::from_str(line.trim()).unwrap_or(Value::Null);
        if !raw.is_object() {
            let (level, msg) = plain(line);
            return LogLine { level, msg, stats: None, raw: Value::Null };
        }
        LogLine {
            level: raw["level"].as_str().unwrap_or_default().to_lowercase(),
            msg: raw["msg"].as_str().unwrap_or_default().trim().to_owned(),
            stats: raw.get("stats").filter(|s| s.is_object()).map(Stats::from_rclone),
            raw,
        }
    }

    /// Whether the line reports an error (plain lines without a level are
    /// rclone's last words, `Failed to copy: ...` or a usage error).
    pub fn is_error(&self) -> bool {
        matches!(self.level.as_str(), "error" | "critical" | "fatal" | "alert" | "emergency" | "")
            && !self.msg.is_empty()
    }

    /// What a dry run skipped: `copy`, `delete`, ... or "".
    pub fn skipped(&self) -> &str {
        if let Some(skipped) = self.raw["skipped"].as_str() {
            return skipped;
        }
        let msg = self.msg.as_str();
        if msg.starts_with("Skipped copy") || msg.starts_with("Not copying") {
            "copy"
        } else if msg.starts_with("Skipped delete") || msg.starts_with("Not deleting") {
            "delete"
        } else {
            ""
        }
    }

    /// The object a line is about.
    pub fn object(&self) -> &str {
        self.raw["object"].as_str().unwrap_or_default()
    }

    pub fn size(&self) -> u64 {
        num(&self.raw["size"])
    }
}

/// A text line's level and message, without rclone's date and time:
/// `2026/11/03 10:00:00 ERROR : foo: bar` is ("error", "foo: bar").
pub fn plain(line: &str) -> (String, String) {
    let mut rest = line.trim();
    let stamp = rest.len() >= 20
        && rest.as_bytes()[4] == b'/'
        && rest.as_bytes()[13] == b':'
        && rest.as_bytes()[19] == b' ';
    if stamp {
        rest = rest[20..].trim_start();
    }
    for level in ["CRITICAL", "ERROR", "NOTICE", "INFO", "DEBUG"] {
        if let Some(after) = rest.strip_prefix(level) {
            let after = after.trim_start();
            if let Some(msg) = after.strip_prefix(':') {
                return (level.to_lowercase(), msg.trim().to_owned());
            }
        }
    }
    (String::new(), rest.to_owned())
}
