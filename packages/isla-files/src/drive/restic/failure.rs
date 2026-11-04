//! Why a restic command failed, from what it said on stderr (its JSON
//! `error` and `exit_error` lines, plain lines, and the lines of the
//! rclone it runs) and its exit code: a wrong password, a repository
//! another restic locked, else as for rclone.

use serde_json::Value;

use super::super::rclone::{Failure, LogLine, classify};

pub const WRONG_PASSWORD: &str = "The packed backup's password does not open its repository";

/// restic's exit codes (restic 0.17 and later).
const EXIT_PARTIAL: i32 = 3;
const EXIT_NO_REPOSITORY: i32 = 10;
const EXIT_LOCKED: i32 = 11;
const EXIT_WRONG_PASSWORD: i32 = 12;

/// The error lines of a command.
#[derive(Default, Debug)]
pub struct Said {
    texts: Vec<String>,
    /// The `exit_error` message, its first line.
    exit: String,
    /// The first file a backup could not read (`error` lines).
    first_item: String,
    /// The last plain error line.
    last_plain: String,
}

impl Said {
    /// Notes one stderr line.
    pub fn note(&mut self, line: &str) {
        let line = line.trim();
        if line.is_empty() {
            return;
        }
        if let Ok(value) = serde_json::from_str::<Value>(line)
            && let Some(kind) = value["message_type"].as_str()
        {
            let text = match kind {
                "error" => value["error"]["message"].as_str(),
                "exit_error" => value["message"].as_str(),
                _ => None,
            };
            let Some(text) = text.map(str::trim).filter(|t| !t.is_empty()) else { return };
            let slot = if kind == "error" { &mut self.first_item } else { &mut self.exit };
            if slot.is_empty() || kind == "exit_error" {
                *slot = text.lines().next().unwrap_or_default().to_owned();
            }
            self.texts.push(text.to_owned());
            return;
        }
        let parsed = LogLine::parse(line);
        if parsed.is_error() {
            parsed.msg.clone_into(&mut self.last_plain);
            self.texts.push(parsed.msg);
        }
    }

    fn says(&self, needle: &str) -> bool {
        self.texts.iter().any(|text| text.to_lowercase().contains(needle))
    }

    /// Whether restic said the repository does not exist.
    pub fn missing_repository(&self, code: Option<i32>) -> bool {
        code == Some(EXIT_NO_REPOSITORY) || self.says("repository does not exist")
    }

    /// The failure of a command that exited with `code`; `otherwise` when
    /// nothing says why.
    pub fn failure(&self, code: Option<i32>, otherwise: &str) -> Failure {
        if code == Some(EXIT_WRONG_PASSWORD) || self.says("wrong password or no key found") {
            return Failure::Error(WRONG_PASSWORD.into());
        }
        if code == Some(EXIT_LOCKED) || self.says("repository is already locked") {
            return Failure::Locked;
        }
        let partial = code == Some(EXIT_PARTIAL) && !self.first_item.is_empty();
        let message = if partial { &self.first_item } else { &self.exit };
        let message =
            [message, &self.last_plain].into_iter().find(|m| !m.is_empty()).map_or(otherwise, |m| m);
        classify(&self.texts, message.strip_prefix("Fatal: ").unwrap_or(message))
    }
}
