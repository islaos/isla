//! restic's `--json` lines on stdout (`status` while a backup runs, its
//! `summary` at the end) and the progress they give, in the shape of
//! PROTOCOL.md's Status `stats`.

use std::path::Path;

use serde::Deserialize;
use serde_json::Value;

use super::super::rclone::{Stats, Transfer};

/// What a backup (or its dry run) did, from its `summary` line.
#[derive(Deserialize, Default, Clone, Debug, PartialEq)]
#[serde(default)]
pub struct Summary {
    pub files_new: u64,
    pub files_changed: u64,
    pub files_unmodified: u64,
    pub data_added: u64,
}

/// One stdout line.
#[derive(Debug, Clone, PartialEq)]
pub enum Out {
    Status(Value),
    Summary(Summary),
    Other,
}

impl Out {
    pub fn parse(line: &str) -> Out {
        let Ok(value) = serde_json::from_str::<Value>(line.trim()) else { return Out::Other };
        match value["message_type"].as_str() {
            Some("status") => Out::Status(value),
            Some("summary") => serde_json::from_value(value).map_or(Out::Other, Out::Summary),
            _ => Out::Other,
        }
    }
}

fn num(value: &Value) -> u64 {
    value.as_u64().or_else(|| value.as_f64().map(|f| f.max(0.0).round() as u64)).unwrap_or(0)
}

/// The stats of a `status` line of a backup of `source`, `elapsed`
/// seconds after it began (restic's own `seconds_elapsed` when it says):
/// the files being read, named from `source`, with no sizes.
pub fn stats(status: &Value, source: &str, elapsed: f64) -> Stats {
    let elapsed = status["seconds_elapsed"].as_f64().filter(|s| *s > 0.0).unwrap_or(elapsed);
    let bytes = num(&status["bytes_done"]);
    let speed = if elapsed > 0.0 { (bytes as f64 / elapsed).round() as u64 } else { 0 };
    let current = status["current_files"].as_array().map(Vec::as_slice).unwrap_or_default();
    Stats {
        bytes,
        total_bytes: num(&status["total_bytes"]),
        files: num(&status["files_done"]),
        total_files: num(&status["total_files"]),
        speed,
        eta: num(&status["seconds_remaining"]),
        transferring: current
            .iter()
            .filter_map(Value::as_str)
            .map(|file| Transfer { name: relative(file, source), ..Transfer::default() })
            .collect(),
        deletes: 0,
    }
}

/// `file` from inside `source`, as rclone names what it moves.
fn relative(file: &str, source: &str) -> String {
    Path::new(file)
        .strip_prefix(source)
        .ok()
        .map(|rest| rest.to_string_lossy().into_owned())
        .filter(|rest| !rest.is_empty())
        .unwrap_or_else(|| file.to_owned())
}
