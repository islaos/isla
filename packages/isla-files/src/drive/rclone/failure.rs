//! Why an rclone command failed: its error text classified into the
//! reasons the island shows (signed out, offline, upload limit, too many
//! deletes, a copy past `--max-transfer`, a restic repository another
//! restic holds) or else rclone's own message.

use std::fmt;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Failure {
    SignedOut,
    Offline,
    UploadLimit,
    TooManyDeletes,
    TooBig,
    /// restic: "repository is already locked".
    Locked,
    Error(String),
}

impl Failure {
    /// The state file's `reason`.
    pub fn reason(&self) -> &'static str {
        match self {
            Failure::SignedOut => "signedOut",
            Failure::Offline => "offline",
            Failure::UploadLimit => "uploadLimit",
            Failure::TooManyDeletes => "tooManyDeletes",
            Failure::TooBig => "tooBig",
            Failure::Locked => "locked",
            Failure::Error(_) => "error",
        }
    }

    /// rclone's message for `Error`, else "".
    pub fn message(&self) -> &str {
        match self {
            Failure::Error(message) => message,
            _ => "",
        }
    }
}

/// The wire's error text: `drive:<reason>`, or rclone's message.
impl fmt::Display for Failure {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            Failure::Error(message) => f.write_str(message),
            other => write!(f, "drive:{}", other.reason()),
        }
    }
}

impl std::error::Error for Failure {}

/// Token errors that only a new sign in fixes.
const SIGNED_OUT: &[&str] = &[
    "invalid_grant",
    "unauthorized_client",
    "token has been expired",
    "token expired",
    "token has been revoked",
    "token revoked",
];
const OFFLINE: &[&str] = &[
    "dial tcp",
    "no such host",
    "network is unreachable",
    "i/o timeout",
    "connection refused",
    "tls handshake timeout",
];
const UPLOAD_LIMIT: &[&str] = &["uploadlimitexceeded", "upload limit"];
const TOO_MANY_DELETES: &[&str] = &["max-delete", "max delete"];
const TOO_BIG: &[&str] = &["max transfer limit reached"];

/// Classifies everything rclone said about a failure (`texts`); `message`
/// is the line to show when no reason matches. A token error that comes
/// from the network (no host) counts as offline.
pub fn classify(texts: &[String], message: &str) -> Failure {
    let all = texts.join("\n").to_lowercase();
    let has = |needles: &[&str]| needles.iter().any(|n| all.contains(n));
    if has(SIGNED_OUT) {
        Failure::SignedOut
    } else if has(UPLOAD_LIMIT) {
        Failure::UploadLimit
    } else if has(TOO_MANY_DELETES) {
        Failure::TooManyDeletes
    } else if has(TOO_BIG) {
        Failure::TooBig
    } else if has(OFFLINE) {
        Failure::Offline
    } else if all.contains("couldn't fetch token") || all.contains("empty token") {
        Failure::SignedOut
    } else if message.is_empty() {
        Failure::Error("rclone failed".into())
    } else {
        Failure::Error(message.to_owned())
    }
}
