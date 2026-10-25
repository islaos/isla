//! One event as the island's derived lists need it: the fields
//! `shape.js` turned the wire Event into (title, response, long, focus,
//! meetUrl), keyed by account, calendar and id.

use serde::Deserialize;
use serde_json::Value;

/// A timed event this long is a block of the day or the week, not
/// something to attend (docs/calendar-provider.md, `long`).
const LONG_MS: i64 = 8 * 3_600_000;

#[derive(Clone, Debug, PartialEq)]
pub struct Item {
    /// `account \n calendar \n id`: the island finds its shaped event by it.
    pub key: String,
    pub id: String,
    pub account: String,
    pub calendar: String,
    pub series: String,
    pub title: String,
    pub start: i64,
    pub end: i64,
    pub all_day: bool,
    pub long: bool,
    pub focus: bool,
    pub declined: bool,
    /// Has a conference link (`meetUrl !== ""`).
    pub meet: bool,
    pub cancelled: bool,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Wire {
    id: String,
    #[serde(default)]
    calendar: String,
    #[serde(default)]
    account: String,
    #[serde(default)]
    recurring_event_id: Option<String>,
    #[serde(default)]
    title: String,
    start: i64,
    end: i64,
    #[serde(default)]
    all_day: bool,
    #[serde(default)]
    status: String,
    #[serde(default)]
    event_type: String,
    #[serde(default)]
    meet: Option<WireMeet>,
    #[serde(default)]
    my_response: String,
}

#[derive(Deserialize)]
struct WireMeet {
    #[serde(default)]
    uri: String,
}

impl Item {
    /// A PROTOCOL.md Event; None when it lacks an id or its times.
    pub fn from_value(value: &Value) -> Option<Item> {
        let w = Wire::deserialize(value).ok()?;
        Some(Item {
            key: key(&w.account, &w.calendar, &w.id),
            title: if w.title.is_empty() { "(No title)".into() } else { w.title },
            long: !w.all_day && w.end - w.start >= LONG_MS,
            focus: w.event_type == "focusTime",
            declined: w.my_response == "declined",
            meet: w.meet.is_some_and(|m| !m.uri.is_empty()),
            cancelled: w.status == "cancelled",
            series: w.recurring_event_id.unwrap_or_default(),
            id: w.id,
            account: w.account,
            calendar: w.calendar,
            start: w.start,
            end: w.end,
            all_day: w.all_day,
        })
    }

    /// Takes part in overlaps: timed, not long, not focus, not declined.
    pub fn blocks(&self) -> bool {
        !self.all_day && !self.long && !self.focus && !self.declined
    }

    /// Can be "now" or "next": timed, not long, not declined.
    pub fn attends(&self) -> bool {
        !self.all_day && !self.long && !self.declined
    }
}

pub fn key(account: &str, calendar: &str, id: &str) -> String {
    format!("{account}\n{calendar}\n{id}")
}
