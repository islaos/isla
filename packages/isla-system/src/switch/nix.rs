//! One line written to the switch socket: the switch script's markers or
//! nix's internal-json log (`--option json-log-path`), parsed to what the
//! run needs.

use serde_json::Value;

/// nix's activity types and result types (`ActivityType`, `ResultType`).
pub const COPY_PATHS: u64 = 103;
pub const BUILDS: u64 = 104;
const PROGRESS: u64 = 105;
/// The error text kept, in characters.
const MAX_ERROR: usize = 600;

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

/// nix's error for the island: no ANSI escapes, no leading `error: `,
/// each line trimmed, empty lines dropped; a build failure's "Output
/// paths:" list and its "For full logs, run:" hint dropped; store paths
/// read as their names (`/nix/store/<hash>-` gone). The head (before
/// "Last N log lines:") is cut at 600 characters; of the log tail (25
/// lines by default) only its last line stays, whole up to 600, after the
/// "Last N log lines:" line, since that is where a build says what broke.
pub fn clean_error(msg: &str) -> String {
    let plain = strip_ansi(msg);
    let plain = plain.trim_start();
    let plain = plain.strip_prefix("error:").unwrap_or(plain);
    let (head, tail) = split(plain);
    let mut text: String = head.join("\n").chars().take(MAX_ERROR).collect();
    if let Some((label, last)) = tail.filter(|(_, last)| !last.is_empty()) {
        text.push('\n');
        text.push_str(&label);
        text.push('\n');
        text.extend(last.chars().take(MAX_ERROR));
    }
    text
}

/// The kept lines before the log tail, and the tail's label with its
/// last line ("" when it has none).
fn split(plain: &str) -> (Vec<String>, Option<(String, String)>) {
    let mut head = Vec::new();
    let mut tail: Option<(String, String)> = None;
    let mut skipping = false;
    for line in plain.lines().map(str::trim).filter(|line| !line.is_empty()) {
        if line == "Output paths:" || line == "For full logs, run:" {
            skipping = true;
            continue;
        }
        if skipping && is_path_line(line) {
            continue;
        }
        skipping = false;
        if line.starts_with("Last ") && line.ends_with(" log lines:") {
            tail = Some((line.to_string(), String::new()));
        } else if let Some((_, last)) = tail.as_mut() {
            if line.starts_with("> ") {
                *last = without_hashes(line);
            }
        } else {
            head.push(without_hashes(line));
        }
    }
    (head, tail)
}

/// A store path or the log command nix lists after "Output paths:" and
/// "For full logs, run:".
fn is_path_line(line: &str) -> bool {
    line.starts_with("/nix/store/") || line.starts_with("nix log ") || line.starts_with("nix-store ")
}

/// `/nix/store/<32 base32 chars>-name` reads `name`.
fn without_hashes(line: &str) -> String {
    const STORE: &str = "/nix/store/";
    let mut out = String::with_capacity(line.len());
    let mut rest = line;
    while let Some(at) = rest.find(STORE) {
        out.push_str(&rest[..at]);
        let tail = &rest[at + STORE.len()..];
        let hashed = tail.len() > 32
            && tail.as_bytes()[32] == b'-'
            && tail.as_bytes()[..32].iter().all(|b| b.is_ascii_digit() || b.is_ascii_lowercase());
        if hashed {
            rest = &tail[33..];
        } else {
            out.push_str(STORE);
            rest = tail;
        }
    }
    out.push_str(rest);
    out
}

/// Removes CSI sequences (`ESC [ ... final`) and any other `ESC x` pair.
fn strip_ansi(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    let mut chars = text.chars();
    while let Some(c) = chars.next() {
        if c != '\u{1b}' {
            out.push(c);
            continue;
        }
        if chars.next() == Some('[') {
            for c in chars.by_ref() {
                if ('@'..='~').contains(&c) {
                    break;
                }
            }
        }
    }
    out
}
