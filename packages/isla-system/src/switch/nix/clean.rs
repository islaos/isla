//! nix's error text made fit for the island: no ANSI, no store hashes,
//! the log tail cut to its last line.

/// The error text kept, in characters.
const MAX_ERROR: usize = 600;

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
pub(super) fn strip_ansi(text: &str) -> String {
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
