//! What one helper line does to the conversation, with its event.

use serde_json::json;

use super::Outcome;
use super::converse::Step;
use crate::polkit::helper::lines::Line;
use crate::polkit::{queue, words};
use crate::proto;

pub(super) enum Heard {
    Asked,
    Told,
    End(Step),
}

/// What a helper line does to the conversation, with its event.
pub(super) fn heard(id: u64, line: Line, answered: bool) -> Heard {
    match line {
        Line::Prompt { text, echo } => {
            // Asking before the island hears it, so its answer is taken.
            queue::table().set_asked(id, true);
            proto::event(
                "polkitPrompt",
                json!({ "request": id, "prompt": words::plain(&text, 512), "echo": echo }),
            );
            Heard::Asked
        }
        Line::Error(text) | Line::Info(text) if text.trim().is_empty() => Heard::Told,
        Line::Error(text) => {
            proto::event(
                "polkitMessage",
                json!({ "request": id, "text": words::plain(&text, 512), "error": true }),
            );
            Heard::Told
        }
        Line::Info(text) => {
            proto::event(
                "polkitMessage",
                json!({ "request": id, "text": words::plain(&text, 512), "error": false }),
            );
            Heard::Told
        }
        Line::Success => Heard::End(Step::Done(Outcome::Allowed)),
        Line::Failure | Line::Broken if answered => {
            proto::event("polkitFailed", json!({ "request": id }));
            Heard::End(Step::Again)
        }
        Line::Failure | Line::Broken => Heard::End(Step::Done(Outcome::Failed("helper"))),
    }
}
