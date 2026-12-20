//! A request's thread: runs the flow, answers its end, and holds the
//! island's turn while a failed card waits to be dismissed.

use std::sync::mpsc;
use std::time::{Duration, Instant};

use serde_json::json;

use crate::polkit::flow::{self, Outcome, Request};
use crate::polkit::helper;
use crate::polkit::queue::{self, Input};
use crate::proto;

/// A request that failed before any password keeps its card, and the
/// turn, until the island dismisses it (Close, Esc), polkitd goes away, or
/// this long passes: the next request queues behind it.
const DISMISS: Duration = Duration::from_secs(120);

/// Runs `request` on a thread of its own, answers its end, then holds the
/// island's turn while a failed card waits to be dismissed.
pub(super) async fn run(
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
