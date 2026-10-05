//! Picks waiting for the island: the pending table, the island's
//! `pickAnswer`, and the portal Request object an app closes to give up.

use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::{LazyLock, Mutex};

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};
use zbus::interface;

use crate::fs::sys::lock;
use crate::proto::Req;

/// Picks waiting for the island, by id.
static PICKS: LazyLock<Mutex<HashMap<u64, async_channel::Sender<Answer>>>> = LazyLock::new(Default::default);

pub(super) enum Answer {
    /// Paths in the island's order (empty never happens: that is a cancel)
    /// and the filter it ended on (-1 for none).
    Chosen(Vec<PathBuf>, i64),
    Cancelled,
    /// The app closed the request.
    Closed,
}

/// Registers pick `id`; its answer arrives on the returned channel.
pub(super) fn register(id: u64) -> async_channel::Receiver<Answer> {
    let (sender, receiver) = async_channel::bounded(1);
    lock(&PICKS).insert(id, sender);
    receiver
}

/// Drops pick `id` once its method call ends.
pub(super) fn forget(id: u64) {
    lock(&PICKS).remove(&id);
}

/// `pickAnswer`: hands the island's choice to the waiting method call.
pub(super) fn answer(req: &Req) -> Result<Value> {
    let id = req.u64("pick", 0);
    let sender = lock(&PICKS).remove(&id).ok_or_else(|| anyhow!("no pick {id}"))?;
    let filter = req.get("filter").and_then(Value::as_i64).unwrap_or(-1);
    let chosen = match req.get("paths") {
        None => Answer::Cancelled,
        Some(_) => {
            let paths: Vec<PathBuf> = req.strs("paths")?.into_iter().map(PathBuf::from).collect();
            if paths.is_empty() || paths.iter().any(|p| !p.is_absolute()) {
                bail!("a pick answers with absolute paths");
            }
            Answer::Chosen(paths, filter)
        }
    };
    // The method call may have ended meanwhile (its app gave up).
    let _ = sender.try_send(chosen);
    Ok(json!({}))
}

/// The request object the portal frontend closes when the app gives up.
pub(super) struct Request {
    pub(super) pick: u64,
}

#[interface(name = "org.freedesktop.impl.portal.Request")]
impl Request {
    fn close(&self) {
        if let Some(sender) = lock(&PICKS).remove(&self.pick) {
            let _ = sender.try_send(Answer::Closed);
            crate::proto::event("pickClosed", json!({ "pick": self.pick }));
        }
    }
}
