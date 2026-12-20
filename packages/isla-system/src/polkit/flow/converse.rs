//! One helper session: the input loop that turns the island's and the
//! helper's inputs into a `Step`.

use std::sync::mpsc::{Receiver, RecvTimeoutError};
use std::time::Duration;

use super::heard::{Heard, heard};
use super::{Outcome, Request};
use crate::polkit::helper::Session;
use crate::polkit::queue::Input;

/// The longest the helper may keep the agent waiting for its next line
/// (PAM's own delay after a wrong password is about 2 s).
const HELPER_TIMEOUT: Duration = Duration::from_secs(60);

#[derive(Debug, PartialEq, Eq)]
pub(in crate::polkit) enum Step {
    Done(Outcome),
    /// A wrong response: a fresh session for the same user.
    Again,
    /// The island picked another user.
    As(u32),
}

/// One helper session. Dropping `session` ends the helper.
pub(in crate::polkit) fn converse(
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
