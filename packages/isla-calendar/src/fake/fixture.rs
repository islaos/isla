//! The fake mode's fixture (`ISLA_CALENDAR_FIXTURE`, built from the mock's
//! data.js): accounts, calendars and events whose `startMin`/`endMin` count
//! minutes from the fixture's base day at 00:00 local, moved to
//! `ISLA_CALENDAR_BASE` (YYYY-MM-DD) or today.

use anyhow::{Context, Result};
use chrono::{Days, NaiveDate, NaiveDateTime, NaiveTime};
use serde_json::{Map, Value};

use crate::ics::time::local_ms;
use crate::model::{Account, Calendar, Event};

pub struct Fixture {
    pub base: NaiveDate,
    pub accounts: Vec<Account>,
    pub calendars: Vec<Calendar>,
    pub events: Vec<Event>,
    pub invite: Option<Event>,
    /// Starts with the network down (a restart test): no sync succeeds.
    pub offline: bool,
}

/// Reads the fixture at `path` and places it at `base`.
pub fn load(path: &str, base: NaiveDate) -> Result<Fixture> {
    let text = std::fs::read_to_string(path).with_context(|| format!("reading {path}"))?;
    let mut root: Map<String, Value> = serde_json::from_str(&text).context("fixture is not a JSON object")?;
    let mut take = |key: &str| root.remove(key).unwrap_or(Value::Null);
    let accounts = take("accounts")
        .as_array()
        .cloned()
        .unwrap_or_default()
        .into_iter()
        .map(|mut a| {
            // A fixture may start an account in another state (a restart
            // test); `ok` otherwise.
            if a["state"].is_null() {
                a["state"] = "ok".into();
            }
            serde_json::from_value(a).context("fixture account")
        })
        .collect::<Result<_>>()?;
    let calendars = serde_json::from_value(take("calendars")).context("fixture calendars")?;
    let events = take("events")
        .as_array()
        .cloned()
        .unwrap_or_default()
        .into_iter()
        .map(|e| event(e, base))
        .collect::<Result<_>>()?;
    let invite = match take("invite") {
        Value::Null => None,
        e => Some(event(e, base)?),
    };
    let offline = take("offline").as_bool().unwrap_or(false);
    Ok(Fixture { base, accounts, calendars, events, invite, offline })
}

/// `ISLA_CALENDAR_BASE` or today (local).
pub fn base_day() -> NaiveDate {
    std::env::var("ISLA_CALENDAR_BASE")
        .ok()
        .and_then(|v| NaiveDate::parse_from_str(v.trim(), "%Y-%m-%d").ok())
        .unwrap_or_else(|| chrono::Local::now().date_naive())
}

/// One fixture event: `startMin`/`endMin` become `start`/`end`.
fn event(mut value: Value, base: NaiveDate) -> Result<Event> {
    let obj = value.as_object_mut().context("fixture event is not an object")?;
    for (from, to) in [("startMin", "start"), ("endMin", "end")] {
        let minutes =
            obj.remove(from).and_then(|v| v.as_i64()).with_context(|| format!("event without {from}"))?;
        obj.insert(to.into(), at_minute(base, minutes).into());
    }
    serde_json::from_value(value).context("fixture event")
}

/// Unix ms of `base` 00:00 local plus `minutes`, by local day and time of
/// day so DST changes keep the wall time.
pub fn at_minute(base: NaiveDate, minutes: i64) -> i64 {
    let (days, minute) = (minutes.div_euclid(1440), minutes.rem_euclid(1440));
    let day = if days >= 0 {
        base.checked_add_days(Days::new(days.unsigned_abs()))
    } else {
        base.checked_sub_days(Days::new(days.unsigned_abs()))
    };
    let time = NaiveTime::from_num_seconds_from_midnight_opt((minute * 60) as u32, 0).unwrap_or_default();
    local_ms(NaiveDateTime::new(day.unwrap_or(base), time))
}
