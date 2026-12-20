//! The fake `move`: an event (its whole series) goes to another writable
//! calendar of the same account; its id stays.

use super::reads::Reply;
use super::state::State;
use super::writes::saved;
use crate::model::Event;
use crate::proto::Req;

/// Whether `e` belongs to the series `series` (the master's id) of `account`.
fn in_series(e: &Event, account: &str, series: &str) -> bool {
    e.account == account && (e.id == series || e.recurring_event_id.as_deref() == Some(series))
}

/// Points every event of the series at `destination`.
fn move_series(s: &mut State, account: &str, series: &str, destination: &str) {
    let in_series = s.events.iter_mut().filter(|e| in_series(e, account, series));
    for e in in_series {
        e.calendar = destination.to_string();
    }
}

/// The master id of the series `id` belongs to (its own when it is no instance).
fn series_of(s: &State, account: &str, id: &str) -> anyhow::Result<String> {
    let event = s.event(account, id)?;
    Ok(event.recurring_event_id.clone().unwrap_or_else(|| id.to_string()))
}

/// The fields of a move: account, source calendar, event and destination calendar.
fn move_args(req: &Req) -> anyhow::Result<[String; 4]> {
    Ok([req.str("account")?, req.str("calendar")?, req.str("event")?, req.str("destination")?])
}

/// Both calendars of a move must be writable.
fn check_move(s: &State, account: &str, from: &str, to: &str) -> anyhow::Result<()> {
    s.writable(account, from)?;
    s.writable(account, to)?;
    Ok(())
}

pub fn move_event(s: &mut State, req: &Req) -> Reply {
    let [account, calendar, id, destination] = move_args(req)?;
    check_move(s, &account, &calendar, &destination)?;
    let series = series_of(s, &account, &id)?;
    move_series(s, &account, &series, &destination);
    let event = s.event(&account, &id)?.clone();
    saved(s, &account, event)
}
