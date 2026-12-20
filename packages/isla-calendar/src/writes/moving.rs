//! `move`: an event (a series from any of its instances) goes to another
//! calendar of the same account with `events.move`; its id stays.

use anyhow::Result;
use serde_json::Value;

use super::{answer, noted, target};
use crate::google::calls::{self, get_event};
use crate::proto::{Failure, Req};
use crate::sync::api;

pub fn move_event(req: &Req) -> Result<Value> {
    let (account, calendar, _) = target(req)?;
    let event = req.str("event")?;
    let destination = req.str("destination")?;
    if destination == calendar {
        return Err(Failure::new("invalid", "the event is already on that calendar").into());
    }
    let current = noted(&account, get_event(api(), &account, &calendar, &event))?;
    let id = current["recurringEventId"].as_str().map_or(event, str::to_owned);
    let moved = noted(&account, calls::move_event(api(), &account, &calendar, &id, &destination))?;
    answer(&account, &destination, &moved)
}
