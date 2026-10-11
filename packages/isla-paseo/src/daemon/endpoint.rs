//! Where the daemon listens and how to sign in: `$PASEO_HOME/paseo.pid`
//! (`listen`, `serverId`) and the per-run `local-credential`, which the
//! daemon honours only for the address its pid file names.

use std::path::{Path, PathBuf};

use anyhow::{Context, Result, anyhow};
use serde_json::Value;

#[derive(Clone, Debug, PartialEq)]
pub enum Listen {
    Tcp(String),
    Unix(PathBuf),
}

#[derive(Clone, Debug)]
pub struct Endpoint {
    pub listen: Listen,
    pub server_id: String,
    pub credential: Option<String>,
}

/// `PASEO_HOME`, else `~/.paseo`.
pub fn home() -> PathBuf {
    let raw = std::env::var("PASEO_HOME").unwrap_or_else(|_| "~/.paseo".into());
    match raw.strip_prefix("~/") {
        Some(rest) => PathBuf::from(std::env::var("HOME").unwrap_or_default()).join(rest),
        None => PathBuf::from(raw),
    }
}

/// A `listen` value: `host:port`, a bare port, `tcp://`, `unix://` or a path.
pub fn parse_listen(text: &str) -> Option<Listen> {
    let text = text.trim();
    if let Some(path) = text.strip_prefix("unix://") {
        return Some(Listen::Unix(path.into()));
    }
    if text.starts_with('/') {
        return Some(Listen::Unix(text.into()));
    }
    let text = text.strip_prefix("tcp://").unwrap_or(text);
    if text.is_empty() {
        return None;
    }
    if text.chars().all(|c| c.is_ascii_digit()) {
        return Some(Listen::Tcp(format!("127.0.0.1:{text}")));
    }
    Some(Listen::Tcp(text.to_owned()))
}

/// The credential file's token, when it has the daemon's shape.
fn credential(home: &Path) -> Option<String> {
    let token = std::fs::read_to_string(home.join("local-credential")).ok()?;
    let token = token.trim();
    let valid = token.len() == 43 && token.chars().all(|c| c.is_ascii_alphanumeric() || c == '_' || c == '-');
    valid.then(|| token.to_owned())
}

/// The running daemon's endpoint. `ISLA_PASEO_LISTEN` overrides the
/// address (and then sends no credential, which the daemon would refuse
/// for another address anyway).
pub fn discover() -> Result<Endpoint> {
    let home = home();
    let pid: Value = std::fs::read_to_string(home.join("paseo.pid"))
        .ok()
        .and_then(|text| serde_json::from_str(&text).ok())
        .unwrap_or(Value::Null);
    let server_id = pid
        .get("serverId")
        .and_then(Value::as_str)
        .map(str::to_owned)
        .or_else(|| std::fs::read_to_string(home.join("server-id")).ok().map(|s| s.trim().to_owned()))
        .unwrap_or_default();
    if let Ok(over) = std::env::var("ISLA_PASEO_LISTEN") {
        let listen = parse_listen(&over).ok_or_else(|| anyhow!("bad ISLA_PASEO_LISTEN `{over}`"))?;
        return Ok(Endpoint { listen, server_id, credential: None });
    }
    let listen =
        pid.get("listen").and_then(Value::as_str).context("the daemon is not running (no paseo.pid)")?;
    let listen = parse_listen(listen).ok_or_else(|| anyhow!("bad listen `{listen}` in paseo.pid"))?;
    Ok(Endpoint { listen, server_id, credential: credential(&home) })
}
