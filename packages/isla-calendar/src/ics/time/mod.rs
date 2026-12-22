//! iCalendar times: DATE-TIME with TZID, UTC (`Z`) or floating (local),
//! DATE (all day at local midnight), DURATION, and the wall-time to Unix ms
//! conversion that survives DST gaps and overlaps.

use chrono::{Duration, LocalResult, NaiveDate, NaiveDateTime, TimeZone};
use chrono_tz::Tz;

use super::lines::Prop;

mod duration;
pub use duration::duration;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Zone {
    Utc,
    Tz(Tz),
    /// No zone: the machine's local time.
    Floating,
}

/// One DTSTART / DTEND / RECURRENCE-ID / EXDATE value.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct When {
    pub naive: NaiveDateTime,
    pub zone: Zone,
    /// VALUE=DATE: an all-day date (naive at 00:00, zone floating).
    pub date: bool,
}

impl When {
    pub fn ms(&self) -> i64 {
        self.zone.ms(self.naive)
    }
}

impl Zone {
    /// Unix ms of a wall time in this zone.
    pub fn ms(&self, naive: NaiveDateTime) -> i64 {
        match self {
            Zone::Utc => naive.and_utc().timestamp_millis(),
            Zone::Tz(tz) => zoned_ms(tz, naive),
            Zone::Floating => local_ms(naive),
        }
    }
}

/// Unix ms of a local wall time (chrono `Local`), DST safe: the earlier of
/// two in an overlap, one hour later in a gap.
pub fn local_ms(naive: NaiveDateTime) -> i64 {
    zoned_ms(&chrono::Local, naive)
}

fn zoned_ms<Z: TimeZone>(zone: &Z, naive: NaiveDateTime) -> i64 {
    match zone.from_local_datetime(&naive) {
        LocalResult::Single(t) | LocalResult::Ambiguous(t, _) => t.timestamp_millis(),
        LocalResult::None => match zone.from_local_datetime(&(naive + Duration::hours(1))) {
            LocalResult::Single(t) | LocalResult::Ambiguous(t, _) => t.timestamp_millis(),
            LocalResult::None => naive.and_utc().timestamp_millis(),
        },
    }
}

/// Every value of a time property (EXDATE may list several, comma separated).
pub fn whens(prop: &Prop) -> Vec<When> {
    let date = prop.param("VALUE").is_some_and(|v| v.eq_ignore_ascii_case("DATE"));
    let zone =
        prop.param("TZID").map(|id| id.trim_start_matches('/').parse().map_or(Zone::Floating, Zone::Tz));
    prop.value.split(',').filter_map(|value| parse_value(value.trim(), date, zone)).collect()
}

/// The first value of a time property.
pub fn when(prop: &Prop) -> Option<When> {
    whens(prop).into_iter().next()
}

fn parse_value(value: &str, date: bool, zone: Option<Zone>) -> Option<When> {
    if date || value.len() == 8 {
        let day = NaiveDate::parse_from_str(value, "%Y%m%d").ok()?;
        return Some(When { naive: day.and_hms_opt(0, 0, 0)?, zone: Zone::Floating, date: true });
    }
    let (body, utc) = match value.strip_suffix('Z') {
        Some(body) => (body, true),
        None => (value, false),
    };
    let naive = NaiveDateTime::parse_from_str(body, "%Y%m%dT%H%M%S").ok()?;
    let zone = if utc { Zone::Utc } else { zone.unwrap_or(Zone::Floating) };
    Some(When { naive, zone, date: false })
}
