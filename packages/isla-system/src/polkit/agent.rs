//! `org.freedesktop.PolicyKit1.AuthenticationAgent`: polkitd's
//! `BeginAuthentication` waits its turn (one request on the island at a
//! time, the rest in arrival order), runs on a thread of its own
//! (flow.rs), and answers once the request ends; `CancelAuthentication`
//! ends it, queued or shown. Only polkitd itself may call either. A
//! request that failed before any password keeps the turn until its card
//! is dismissed.

use std::collections::HashMap;
use std::sync::mpsc;
use std::time::{Duration, Instant};

use futures_lite::future;
use serde_json::json;
use zbus::interface;
use zbus::message::Header;
use zbus::zvariant::OwnedValue;

use super::flow::{self, Outcome, Request};
use super::queue::Input;
use super::{helper, queue, register, subject};
use crate::proto;

#[derive(zbus::DBusError, Debug)]
#[zbus(prefix = "org.freedesktop.PolicyKit1.Error")]
pub enum AgentError {
    #[zbus(error)]
    ZBus(zbus::Error),
    Failed(String),
    Cancelled(String),
    NotAuthorized(String),
}

fn reply(outcome: &Outcome) -> Result<(), AgentError> {
    match outcome {
        Outcome::Allowed => Ok(()),
        Outcome::Cancelled => Err(AgentError::Cancelled("Cancelled by the user".into())),
        Outcome::Withdrawn => Err(AgentError::Cancelled("Cancelled".into())),
        Outcome::Failed(why) => Err(AgentError::Failed(format!("Authentication failed: {why}"))),
    }
}

fn guard(header: &Header<'_>) -> Result<(), AgentError> {
    if register::from_polkitd(header.sender().map(|s| s.as_str())) {
        Ok(())
    } else {
        Err(AgentError::NotAuthorized("Not polkitd".into()))
    }
}

/// A request that failed before any password keeps its card, and the
/// turn, until the island dismisses it (Close, Esc), polkitd goes away, or
/// this long passes: the next request queues behind it.
const DISMISS: Duration = Duration::from_secs(120);

/// Runs `request` on a thread of its own, answers its end, then holds the
/// island's turn while a failed card waits to be dismissed.
async fn run(
    request: Request,
    inputs: mpsc::Receiver<Input>,
    feed: mpsc::Sender<Input>,
    turn: queue::Held,
) -> Outcome {
    let (done, ended) = async_channel::bounded(1);
    std::thread::spawn(move || {
        let outcome = flow::run(&request, &helper::source(), &inputs, &feed);
        let failed = matches!(outcome, Outcome::Failed(_));
        let reason = if let Outcome::Failed(why) = outcome { why } else { "" };
        proto::event(
            "polkitEnd",
            json!({ "request": request.id, "result": outcome.name(), "reason": reason }),
        );
        let _ = done.try_send(outcome);
        if failed {
            dismissed(&inputs);
        }
        queue::table().close(request.id);
        drop(turn);
    });
    ended.recv().await.unwrap_or(Outcome::Failed("the request thread ended"))
}

/// Waits for the island to dismiss a failed card: its cancel, or the
/// request withdrawn; lines from the dead helper and answers are dropped.
fn dismissed(inputs: &mpsc::Receiver<Input>) {
    let until = Instant::now() + DISMISS;
    while let Some(left) = until.checked_duration_since(Instant::now()) {
        match inputs.recv_timeout(left) {
            Ok(Input::Cancel | Input::Withdraw) | Err(_) => return,
            Ok(_) => {}
        }
    }
}

pub struct Agent;

#[interface(name = "org.freedesktop.PolicyKit1.AuthenticationAgent")]
impl Agent {
    #[allow(clippy::too_many_arguments)]
    async fn begin_authentication(
        &self,
        #[zbus(header)] header: Header<'_>,
        action_id: String,
        message: String,
        icon_name: String,
        details: HashMap<String, String>,
        cookie: String,
        identities: Vec<(String, HashMap<String, OwnedValue>)>,
    ) -> Result<(), AgentError> {
        guard(&header)?;
        let users = subject::users(&identities);
        if users.is_empty() {
            return Err(AgentError::Failed("No user may authenticate".into()));
        }
        let (feed, inputs) = mpsc::channel();
        let (id, gone) = queue::table().open(&cookie, feed.clone());
        let waited = async { Some(queue::take().await) };
        let ended = async {
            let _ = gone.recv().await;
            None
        };
        match future::or(waited, ended).await {
            // Ended while it waited: the island never saw it.
            None => {
                queue::table().close(id);
                reply(&Outcome::Withdrawn)
            }
            Some(turn) => {
                let request =
                    Request { id, action: action_id, message, icon: icon_name, cookie, details, users };
                reply(&run(request, inputs, feed, turn).await)
            }
        }
    }

    async fn cancel_authentication(
        &self,
        #[zbus(header)] header: Header<'_>,
        cookie: String,
    ) -> Result<(), AgentError> {
        guard(&header)?;
        if queue::table().withdraw(&cookie) {
            Ok(())
        } else {
            Err(AgentError::Failed("No such request".into()))
        }
    }
}
