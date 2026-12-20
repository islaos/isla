//! Fake series creation: a first event expanded by its rules into instances, plus stable ids and times.

use chrono::DateTime;

use crate::ics::{describe, rule, time::local_ms};
use crate::model::Event;

/// Inserts `first` as a single event, or with `rules` as a series expanded
/// until `limit` (local wall times); returns the first instance.
pub fn insert_series(events: &mut Vec<Event>, first: Event, rules: &[String], limit: i64) -> Event {
    let parsed: Vec<_> = rules.iter().filter_map(|l| rule::parse(l)).collect();
    let Some(start) =
        DateTime::from_timestamp_millis(first.start).map(|t| t.with_timezone(&chrono::Local).naive_local())
    else {
        return first;
    };
    if parsed.is_empty() {
        let single =
            Event { recurring_event_id: None, recurrence: vec![], recurrence_text: String::new(), ..first };
        events.push(single.clone());
        return single;
    }
    let length = first.end - first.start;
    let mut starts: Vec<_> = parsed.iter().flat_map(|r| rule::expand(r, start, &local_ms, limit)).collect();
    starts.sort();
    starts.dedup();
    let text = describe(rules, Some(start.date()));
    let instances: Vec<Event> = starts
        .into_iter()
        .map(|at| {
            let ms = local_ms(at);
            let id = format!("{}_{}", first.id, stamp(ms));
            let recurring_event_id = Some(first.id.clone());
            let (recurrence, recurrence_text) = (rules.to_vec(), text.clone());
            Event {
                id,
                recurring_event_id,
                start: ms,
                end: ms + length,
                recurrence,
                recurrence_text,
                ..first.clone()
            }
        })
        .collect();
    let head = instances.first().cloned().unwrap_or(first);
    events.extend(instances);
    head
}

/// `20261006T130000Z`.
pub fn stamp(ms: i64) -> String {
    DateTime::from_timestamp_millis(ms).unwrap_or_default().format("%Y%m%dT%H%M%SZ").to_string()
}

pub fn local_day(ms: i64) -> Option<chrono::NaiveDate> {
    DateTime::from_timestamp_millis(ms).map(|t| t.with_timezone(&chrono::Local).date_naive())
}

/// A made-up but stable Meet code (`abc-defg-hij`) for `seed`.
pub fn meet_code(seed: &str) -> String {
    let mut h: u64 = 0xcbf2_9ce4_8422_2325;
    for b in seed.bytes() {
        h = (h ^ u64::from(b)).wrapping_mul(0x0100_0000_01b3);
    }
    let mut code = String::new();
    for i in 0..10 {
        if i == 3 || i == 7 {
            code.push('-');
        }
        code.push(char::from(b'a' + (h % 26) as u8));
        h = (h / 26) ^ h.rotate_left(17);
    }
    code
}
