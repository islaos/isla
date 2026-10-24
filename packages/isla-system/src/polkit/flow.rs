//! One request on the island, on a thread of its own: the `polkitRequest`
//! event, then helper sessions one after another until polkit's helper
//! says SUCCESS, the island or polkitd cancels, or the helper fails before
//! any response. A wrong password ends a session (`polkitFailed`) and the
//! next one starts for the same user, as libpolkit-agent-1's agents do; a
//! different user starts one for that user. Default deny: every end but
//! SUCCESS is an error for polkitd.

use std::collections::HashMap;
use std::sync::mpsc::{Receiver, RecvTimeoutError, Sender};
use std::time::Duration;

use serde_json::{Value, json};

use super::helper::lines::Line;
use super::helper::{Session, Source};
use super::queue::Input;
use super::subject::process;
use super::{queue, subject, words};
use crate::proto;

/// The longest the helper may keep the agent waiting for its next line
/// (PAM's own delay after a wrong password is about 2 s).
const HELPER_TIMEOUT: Duration = Duration::from_secs(60);

pub struct Request {
    pub id: u64,
    pub action: String,
    pub message: String,
    pub icon: String,
    pub cookie: String,
    pub details: HashMap<String, String>,
    pub users: Vec<u32>,
}

#[derive(Debug, PartialEq, Eq)]
pub enum Outcome {
    Allowed,
    /// The island cancelled, or went away.
    Cancelled,
    /// polkitd cancelled.
    Withdrawn,
    /// The helper could not run, broke before any response, or stalled.
    Failed(&'static str),
}

impl Outcome {
    pub fn name(&self) -> &'static str {
        match self {
            Outcome::Allowed => "allowed",
            Outcome::Cancelled => "cancelled",
            Outcome::Withdrawn => "withdrawn",
            Outcome::Failed(_) => "failed",
        }
    }
}

/// The `polkitRequest` event. Of polkitd's details only the subject's pid
/// is used, and the program comes from the kernel (process.rs).
fn announce(request: &Request, first: u32) {
    let who = process::read(&request.details);
    let ancestry: Vec<Value> = who
        .ancestry
        .iter()
        .map(|a| json!({ "pid": a.pid, "name": words::plain(&a.name, 96), "exe": words::plain(&a.exe, 512) }))
        .collect();
    proto::event(
        "polkitRequest",
        json!({
            "request": request.id,
            "action": words::plain(&request.action, 256),
            "message": words::plain(&request.message, 300),
            "icon": words::plain(&request.icon, 128),
            "name": words::plain(&who.name, 96),
            "wants": words::what(&request.message),
            "program": words::plain(words::store_path(&who.program), 512),
            "pid": who.pid,
            "ancestry": ancestry,
            "identities": subject::describe(&request.users),
            "identity": first,
        }),
    );
}

/// Runs request `request` to its end. `inputs` is its channel, `feed` the
/// sender the helper's reader threads write to.
pub fn run(request: &Request, source: &Source, inputs: &Receiver<Input>, feed: &Sender<Input>) -> Outcome {
    let Some(mut uid) = subject::first(&request.users) else { return Outcome::Failed("no user") };
    announce(request, uid);
    let mut number = 0;
    loop {
        number += 1;
        let Some((user, _)) = subject::user_name(uid) else { return Outcome::Failed("unknown user") };
        let session = match Session::open(source, &user, &request.cookie, number, feed.clone()) {
            Ok(session) => session,
            Err(error) => {
                eprintln!("isla-system: polkit: starting the helper: {error}");
                return Outcome::Failed("helper");
            }
        };
        let step = converse(request, session, number, inputs);
        // Whatever ended the conversation, its prompt is gone.
        queue::table().set_asked(request.id, false);
        match step {
            Step::Done(outcome) => return outcome,
            Step::Again => {}
            Step::As(other) => uid = other,
        }
    }
}

#[derive(Debug, PartialEq, Eq)]
pub(super) enum Step {
    Done(Outcome),
    /// A wrong response: a fresh session for the same user.
    Again,
    /// The island picked another user.
    As(u32),
}

/// One helper session. Dropping `session` ends the helper.
pub(super) fn converse(
    request: &Request,
    mut session: Session,
    number: u64,
    inputs: &Receiver<Input>,
) -> Step {
    let id = request.id;
    let mut asked = false;
    let mut answered = false;
    loop {
        // While the user types, no limit; while the helper works, one.
        let input = if asked {
            inputs.recv().map_err(|_| RecvTimeoutError::Disconnected)
        } else {
            inputs.recv_timeout(HELPER_TIMEOUT)
        };
        let input = match input {
            Ok(input) => input,
            Err(RecvTimeoutError::Timeout) => {
                eprintln!("isla-system: polkit: the helper stalled");
                return Step::Done(Outcome::Failed("timeout"));
            }
            Err(RecvTimeoutError::Disconnected) => return Step::Done(Outcome::Cancelled),
        };
        match input {
            Input::Line(n, _) if n != number => {}
            Input::Line(_, line) => match heard(id, line, answered) {
                Heard::Asked => asked = true,
                Heard::Told => {}
                Heard::End(step) => return step,
            },
            Input::Answer(response) if asked => {
                if session.respond(&response).is_err() {
                    return Step::Done(Outcome::Failed("helper"));
                }
                asked = false;
                answered = true;
            }
            Input::Answer(_) => {}
            Input::Identity(uid) if request.users.contains(&uid) => return Step::As(uid),
            Input::Identity(_) => {}
            Input::Cancel => return Step::Done(Outcome::Cancelled),
            Input::Withdraw => return Step::Done(Outcome::Withdrawn),
        }
    }
}

enum Heard {
    Asked,
    Told,
    End(Step),
}

/// What a helper line does to the conversation, with its event.
fn heard(id: u64, line: Line, answered: bool) -> Heard {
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
