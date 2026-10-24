//! The requests polkitd has open: each one's inputs (the helper's lines,
//! the island's answers, cancellations) by request id and cookie, and the
//! turn that lets one request at a time reach the island while the rest
//! wait in arrival order.

use std::sync::mpsc::Sender;
use std::sync::{LazyLock, Mutex, MutexGuard, PoisonError};

use zeroize::Zeroizing;

use super::helper::lines::Line;

/// What a request's flow waits on.
pub enum Input {
    /// A line from the helper of session `.0` (older sessions' lines are
    /// stale and dropped).
    Line(u64, Line),
    /// The island's response to the helper's prompt (the password).
    Answer(Zeroizing<String>),
    /// The island picked another user to authenticate as.
    Identity(u32),
    /// The island cancelled (Cancel, Esc, the scrim, the island going away).
    Cancel,
    /// polkitd cancelled (`CancelAuthentication`).
    Withdraw,
}

struct Open {
    id: u64,
    cookie: String,
    inputs: Sender<Input>,
    /// Wakes a request still waiting for its turn when it ends.
    gone: async_channel::Sender<()>,
    /// The helper asks and no answer went yet.
    asked: bool,
}

#[derive(Default)]
pub struct Table {
    next: u64,
    open: Vec<Open>,
}

static TABLE: LazyLock<Mutex<Table>> = LazyLock::new(Default::default);

pub fn table() -> MutexGuard<'static, Table> {
    TABLE.lock().unwrap_or_else(PoisonError::into_inner)
}

impl Table {
    /// Opens a request for `cookie`: its id, from 1, and what wakes it
    /// while it waits for its turn if it ends meanwhile.
    pub fn open(&mut self, cookie: &str, inputs: Sender<Input>) -> (u64, async_channel::Receiver<()>) {
        self.next += 1;
        let (gone, wake) = async_channel::bounded(1);
        self.open.push(Open { id: self.next, cookie: cookie.to_owned(), inputs, gone, asked: false });
        (self.next, wake)
    }

    pub fn close(&mut self, id: u64) {
        self.open.retain(|o| o.id != id);
    }

    /// Sends `input` to request `id`; false when there is none.
    pub fn send(&self, id: u64, input: Input) -> bool {
        self.open.iter().find(|o| o.id == id).is_some_and(|o| o.inputs.send(input).is_ok())
    }

    /// The helper of request `id` asks (true) or stopped asking (false).
    pub fn set_asked(&mut self, id: u64, asked: bool) {
        if let Some(o) = self.open.iter_mut().find(|o| o.id == id) {
            o.asked = asked;
        }
    }

    /// An answer for request `id`: None when there is no such request,
    /// false when its helper is not asking; true takes the prompt, so a
    /// second answer to the same one is refused.
    pub fn take_asked(&mut self, id: u64) -> Option<bool> {
        let open = self.open.iter_mut().find(|o| o.id == id)?;
        Some(std::mem::replace(&mut open.asked, false))
    }

    /// polkitd's `CancelAuthentication(cookie)`: the request ends, queued
    /// or on the island.
    pub fn withdraw(&self, cookie: &str) -> bool {
        let found = self.open.iter().filter(|o| o.cookie == cookie);
        found.fold(false, |any, o| {
            let _ = o.gone.try_send(());
            o.inputs.send(Input::Withdraw).is_ok() || any
        })
    }

    pub fn cancel_all(&self) {
        self.end_all(|| Input::Cancel);
    }

    /// polkitd went away: every request, queued or shown, is withdrawn.
    pub fn withdraw_all(&self) {
        self.end_all(|| Input::Withdraw);
    }

    fn end_all(&self, input: impl Fn() -> Input) {
        for o in &self.open {
            let _ = o.gone.try_send(());
            let _ = o.inputs.send(input());
        }
    }
}

/// One request on the island at a time: a token passed along a channel,
/// whose waiters are woken in the order they came.
struct Turn {
    give: async_channel::Sender<()>,
    take: async_channel::Receiver<()>,
}

static TURN: LazyLock<Turn> = LazyLock::new(|| {
    let (give, take) = async_channel::bounded(1);
    give.try_send(()).expect("a fresh channel has room for the token");
    Turn { give, take }
});

/// The turn, held until dropped.
pub struct Held;

impl Drop for Held {
    fn drop(&mut self) {
        let _ = TURN.give.try_send(());
    }
}

/// Waits for the turn.
pub async fn take() -> Held {
    // The sender lives in the static, so the channel never closes.
    let _ = TURN.take.recv().await;
    Held
}

#[cfg(test)]
mod tests {
    use std::sync::mpsc::channel;

    use super::*;

    #[test]
    fn a_withdrawal_reaches_only_its_cookie() {
        let mut table = Table::default();
        let (a, a_in) = channel();
        let (b, b_in) = channel();
        let (first, first_gone) = table.open("cookie-a", a);
        let (second, second_gone) = table.open("cookie-b", b);
        assert_ne!(first, second);
        assert!(table.withdraw("cookie-b"));
        assert!(matches!(b_in.try_recv(), Ok(Input::Withdraw)));
        assert!(second_gone.try_recv().is_ok(), "a queued request wakes");
        assert!(a_in.try_recv().is_err());
        assert!(first_gone.try_recv().is_err());
        assert!(!table.withdraw("unknown"));
    }

    #[test]
    fn a_closed_request_takes_nothing() {
        let mut table = Table::default();
        let (tx, _rx) = channel();
        let (id, _gone) = table.open("c", tx);
        table.close(id);
        assert!(!table.send(id, Input::Cancel));
    }
}
