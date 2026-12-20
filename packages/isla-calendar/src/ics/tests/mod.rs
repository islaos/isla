//! Tests of the ICS parser, the recurrence texts and the address check.

mod meet;
mod read;
mod recurrence;
mod text;

use chrono::{NaiveDate, TimeZone, Utc};

use super::parse;
use super::time::local_ms;
use crate::model::Event;

const ME: &str = "voce@trabalho.example";

fn utc(y: i32, m: u32, d: u32, h: u32, min: u32) -> i64 {
    Utc.with_ymd_and_hms(y, m, d, h, min, 0).unwrap().timestamp_millis()
}

fn local(y: i32, m: u32, d: u32) -> i64 {
    local_ms(NaiveDate::from_ymd_opt(y, m, d).unwrap().and_hms_opt(0, 0, 0).unwrap())
}

/// A VCALENDAR around `body` (lines joined with CRLF), parsed over Oct to Dec 2026.
fn events(body: &[&str]) -> Vec<Event> {
    let text = ["BEGIN:VCALENDAR", "VERSION:2.0"]
        .iter()
        .chain(body)
        .chain(&["END:VCALENDAR"])
        .copied()
        .collect::<Vec<_>>();
    parse(&text.join("\r\n"), "acc", ME, utc(2026, 10, 1, 0, 0), utc(2027, 1, 1, 0, 0)).unwrap()
}
