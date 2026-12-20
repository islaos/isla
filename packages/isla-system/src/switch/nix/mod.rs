//! One line written to the switch socket: the switch script's markers or
//! nix's internal-json log (`--option json-log-path`), parsed to what the
//! run needs.

mod clean;

use serde_json::Value;

pub use clean::clean_error;
use clean::strip_ansi;

/// nix's activity types and result types (`ActivityType`, `ResultType`).
pub const COPY_PATHS: u64 = 103;
pub const BUILDS: u64 = 104;
const PROGRESS: u64 = 105;

#[derive(Debug, PartialEq, Eq)]
pub enum Line {
    /// `{"isla":"switch","phase":"start"}`
    Start,
    /// `{"isla":"switch","phase":"end","status":N}`
    End(i64),
    /// An activity starts: its id and type.
    Activity {
        id: u64,
        kind: u64,
    },
    Stop {
        id: u64,
    },
    /// A progress result: fields[0] and fields[1].
    Progress {
        id: u64,
        done: u64,
        expected: u64,
    },
    /// A level 0 message, cleaned.
    Error(String),
    /// Any other nix action.
    Other,
}

/// None for what is not JSON or not one of the two writers' lines.
pub fn parse(line: &[u8]) -> Option<Line> {
    let line = line.strip_prefix(b"@nix ").unwrap_or(line);
    let value: Value = serde_json::from_slice(line).ok()?;
    if let Some(tag) = value.get("isla") {
        return marker(tag, &value);
    }
    action(&value)
}

/// One of nix's internal-json actions.
fn action(value: &Value) -> Option<Line> {
    let num = |key: &str| value.get(key).and_then(Value::as_u64);
    Some(match value.get("action")?.as_str()? {
        "start" => Line::Activity { id: num("id")?, kind: num("type")? },
        "stop" => Line::Stop { id: num("id")? },
        "result" if num("type") == Some(PROGRESS) => progress(value)?,
        "msg" if num("level") == Some(0) => error(value)?,
        _ => Line::Other,
    })
}

/// A progress result: its activity and fields[0] and fields[1].
fn progress(value: &Value) -> Option<Line> {
    let fields = value.get("fields")?.as_array()?;
    let (done, expected) = (fields.first()?.as_u64()?, fields.get(1)?.as_u64()?);
    Some(Line::Progress { id: value.get("id")?.as_u64()?, done, expected })
}

/// A level 0 message. Nix 2.34 puts up to three stack frames with code
/// excerpts before the real line in `msg`, and the bare error in
/// `raw_msg` (build failures have no `raw_msg` but the leaf's), so
/// `raw_msg` wins. "error (ignored): ..." lines (a failed json-log-path
/// connect, a cache miss) are no failure.
fn error(value: &Value) -> Option<Line> {
    let msg = value.get("msg")?.as_str()?;
    if strip_ansi(msg).trim_start().starts_with("error (ignored)") {
        return Some(Line::Other);
    }
    let text = value.get("raw_msg").and_then(Value::as_str).unwrap_or(msg);
    Some(Line::Error(clean_error(text)))
}

fn marker(tag: &Value, value: &Value) -> Option<Line> {
    if tag != "switch" {
        return None;
    }
    match value.get("phase")?.as_str()? {
        "start" => Some(Line::Start),
        "end" => Some(Line::End(value.get("status")?.as_i64()?)),
        _ => None,
    }
}
