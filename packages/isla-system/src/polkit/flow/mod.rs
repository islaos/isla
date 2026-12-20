//! One request on the island, on a thread of its own: the `polkitRequest`
//! event, then helper sessions one after another until polkit's helper
//! says SUCCESS, the island or polkitd cancels, or the helper fails before
//! any response. A wrong password ends a session (`polkitFailed`) and the
//! next one starts for the same user, as libpolkit-agent-1's agents do; a
//! different user starts one for that user. Default deny: every end but
//! SUCCESS is an error for polkitd.

mod announce;
mod converse;
mod heard;

use std::collections::HashMap;
use std::sync::mpsc::{Receiver, Sender};

use super::helper::{Session, Source};
use super::queue::Input;
use super::{queue, subject};

use announce::announce;
pub(super) use converse::{Step, converse};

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
