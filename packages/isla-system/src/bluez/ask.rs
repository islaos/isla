//! One agent call on its way to the island and back: the request event,
//! the wait for the island's answer (30 s at most), and the withdrawal
//! when it ends any other way. Default deny: anything but an Accept is a
//! rejection for BlueZ.

use std::time::Instant;

use futures_lite::future;
use serde_json::{Value, json};
use zbus::zvariant::OwnedObjectPath;

use super::table::{Answer, Kind, Opened};
use super::{TIMEOUT, device, table};
use crate::proto;

/// What the table made of a new request.
pub(super) enum Opening {
    New(Opened),
    /// A display already on the island (BlueZ repeats them as keys are typed).
    Repeat,
    /// Never shown: the device is busy, flooding, or too many wait.
    Refused,
}

pub(super) fn open(kind: Kind, device: &OwnedObjectPath) -> Opening {
    match table().open(kind, device.as_str(), Instant::now()) {
        Ok(Some(opened)) => Opening::New(opened),
        Ok(None) => Opening::Repeat,
        Err(refusal) => {
            eprintln!("isla-system: refused a {} request: {}", kind.name(), refusal.name());
            Opening::Refused
        }
    }
}

/// What the card shows besides the device: the code for the kinds that
/// show one, the profile for AuthorizeService. Never logged.
#[derive(Default)]
pub(super) struct Shown {
    pub code: Option<String>,
    pub service: Option<&'static str>,
}

/// Tells the island about request `opened` and waits for its answer.
pub(super) async fn wait(
    conn: &zbus::Connection,
    kind: Kind,
    device: &OwnedObjectPath,
    shown: Shown,
    opened: Opened,
) -> Answer {
    let (id, receiver) = opened;
    let name = device::name(conn, device).await;
    let mut fields = json!({
        "request": id,
        "kind": kind.name(),
        "device": device.as_str(),
        "name": name,
        "started": table().island_pairing(device.as_str()),
        "timeout": TIMEOUT.as_secs(),
    });
    if let Some(code) = shown.code {
        fields["code"] = Value::String(code);
    }
    if let Some(service) = shown.service {
        fields["service"] = Value::String(service.into());
    }
    proto::event("request", fields);

    let answer = race(receiver, TIMEOUT).await;
    table().finish(id);
    if let Some(reason) = answer.reason() {
        proto::event("withdrawn", json!({ "request": id, "reason": reason }));
    }
    answer
}

/// The answer from `receiver`, `Timeout` after `limit`, `Closed` when the
/// sender is gone (the island answered nothing and left).
pub(super) async fn race(receiver: async_channel::Receiver<Answer>, limit: std::time::Duration) -> Answer {
    let answered = async { receiver.recv().await.unwrap_or(Answer::Closed) };
    let timeout = async {
        async_io::Timer::after(limit).await;
        Answer::Timeout
    };
    future::or(answered, timeout).await
}

/// Asks and waits, for the kinds BlueZ waits on.
pub(super) async fn ask(
    conn: &zbus::Connection,
    kind: Kind,
    device: &OwnedObjectPath,
    shown: Shown,
) -> Answer {
    match open(kind, device) {
        Opening::New(opened) => wait(conn, kind, device, shown, opened).await,
        Opening::Repeat | Opening::Refused => Answer::Decline,
    }
}

/// Shows a code to type on the device until the pairing ends. BlueZ is
/// answered at once (false: refused, the pairing should stop); the card
/// stays until BlueZ cancels, the pairing ends, or 30 s pass. Every end
/// but the pairing's own (`Ended`) cancels the pairing.
pub(super) fn display(conn: &zbus::Connection, kind: Kind, device: OwnedObjectPath, code: String) -> bool {
    let opened = match open(kind, &device) {
        Opening::New(opened) => opened,
        Opening::Repeat => return true,
        Opening::Refused => return false,
    };
    let task_conn = conn.clone();
    let task = async move {
        let shown = Shown { code: Some(code), service: None };
        let answer = wait(&task_conn, kind, &device, shown, opened).await;
        if answer != Answer::Ended {
            device::cancel_pairing(&task_conn, &device).await;
        }
    };
    conn.executor().spawn(task, "isla-system display").detach();
    true
}

#[cfg(test)]
mod tests {
    use std::time::Duration;

    use futures_lite::future::block_on;

    use super::*;

    #[test]
    fn nobody_answering_times_out() {
        let (_sender, receiver) = async_channel::bounded(1);
        assert_eq!(block_on(race(receiver, Duration::from_millis(30))), Answer::Timeout);
    }

    #[test]
    fn an_answer_before_the_limit_wins() {
        let (sender, receiver) = async_channel::bounded(1);
        sender.try_send(Answer::Decline).unwrap();
        assert_eq!(block_on(race(receiver, Duration::from_secs(5))), Answer::Decline);
    }

    #[test]
    fn a_dropped_request_is_closed_never_accepted() {
        let (sender, receiver) = async_channel::bounded::<Answer>(1);
        drop(sender);
        assert_eq!(block_on(race(receiver, Duration::from_secs(5))), Answer::Closed);
    }
}
