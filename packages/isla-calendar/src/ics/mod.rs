//! ICS (iCalendar) parsing for the view-only fallback (calendar-final SPEC
//! 8.5): VEVENT, RRULE, EXDATE, RECURRENCE-ID, X-GOOGLE-CONFERENCE.

mod days;
mod event;
mod expand;
mod lines;
mod meet;
mod people;
pub mod rule;
mod text;
pub mod time;

#[cfg(test)]
mod tests;

use std::collections::{HashMap, HashSet};

use chrono::NaiveDateTime;

use crate::model::Event;
use event::Vevent;
pub use meet::{meet_from_text, valid_url};
pub use text::describe;
use time::When;

/// The instances of `text`'s events overlapping `[from, to)` (Unix ms),
/// sorted by start, every one `readOnly`. `calendar` is the calendar id;
/// for the primary calendar that is the account email, matched against the
/// attendees for `myResponse`.
pub fn parse(text: &str, account: &str, calendar: &str, from: i64, to: i64) -> anyhow::Result<Vec<Event>> {
    let vevents: Vec<Vevent> =
        lines::vevents(text)?.iter().filter_map(|props| Vevent::read(props, account, calendar)).collect();
    let mut overridden: HashMap<&str, HashSet<i64>> = HashMap::new();
    let mut rules: HashMap<&str, &[String]> = HashMap::new();
    for v in &vevents {
        match &v.recurrence_id {
            Some(rid) => {
                overridden.entry(&v.uid).or_default().insert(rid.ms());
            }
            None if !v.rrules.is_empty() => {
                rules.insert(&v.uid, &v.rrules);
            }
            None => {}
        }
    }
    let mut out = Vec::new();
    for v in vevents.iter().filter(|v| !v.cancelled) {
        match &v.recurrence_id {
            Some(rid) => {
                let series = rules.get(v.uid.as_str()).copied().unwrap_or_default();
                out.push(instance(v, v.start.naive, Some(rid), series));
            }
            None if v.rrules.is_empty() => out.push(instance(v, v.start.naive, None, &[])),
            None => {
                let skip = overridden.get(v.uid.as_str());
                for at in occurrences(v, to) {
                    let original = When { naive: at, ..v.start };
                    if !skip.is_some_and(|s| s.contains(&original.ms())) {
                        out.push(instance(v, at, Some(&original), &v.rrules));
                    }
                }
            }
        }
    }
    out.retain(|e| e.start < to && (e.end > from || (e.end == e.start && e.start >= from)));
    out.sort_by(|a, b| (a.start, !a.all_day, &a.id).cmp(&(b.start, !b.all_day, &b.id)));
    Ok(out)
}

/// The series' starts before `to`, EXDATEs left out.
fn occurrences(v: &Vevent, to: i64) -> Vec<NaiveDateTime> {
    let zone = v.start.zone;
    let to_ms = move |naive: NaiveDateTime| zone.ms(naive);
    let mut starts: Vec<NaiveDateTime> = v
        .rrules
        .iter()
        .filter_map(|line| rule::parse(line))
        .flat_map(|rule| rule::expand(&rule, v.start.naive, &to_ms, to))
        .collect();
    starts.sort();
    starts.dedup();
    starts.retain(|at| {
        let ms = zone.ms(*at);
        !v.exdates.iter().any(|ex| ex.ms() == ms || (ex.date && ex.naive.date() == at.date()))
    });
    starts
}

/// One instance: `at` its start (wall time), `original` the start it has
/// in the series (RECURRENCE-ID), `series` the series' rules.
fn instance(v: &Vevent, at: NaiveDateTime, original: Option<&When>, series: &[String]) -> Event {
    let zone = v.start.zone;
    let key = original.map_or(v.start.ms(), When::ms);
    let stamp = match original.unwrap_or(&v.start) {
        w if w.date => w.naive.format("%Y%m%d").to_string(),
        _ => chrono::DateTime::from_timestamp_millis(key)
            .unwrap_or_default()
            .format("%Y%m%dT%H%M%SZ")
            .to_string(),
    };
    Event {
        id: format!("{}_{stamp}", v.uid),
        recurring_event_id: original.map(|_| v.uid.clone()),
        start: zone.ms(at),
        end: zone.ms(v.end_of(at)),
        recurrence: series.to_vec(),
        recurrence_text: if series.is_empty() {
            String::new()
        } else {
            describe(series, Some(v.start.naive.date()))
        },
        ..v.template.clone()
    }
}
