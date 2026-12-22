//! Series assembly: each VEVENT, or each occurrence of its rules, as one
//! Event, with RECURRENCE-ID overrides taking the place of occurrences.

use std::collections::{HashMap, HashSet};

use chrono::NaiveDateTime;

use super::event::Vevent;
use super::time::When;
use super::{describe, rule};
use crate::model::Event;

/// What the calendar's VEVENTs say about each series, by UID.
#[derive(Default)]
struct Index<'a> {
    /// The starts (Unix ms) replaced by a RECURRENCE-ID event.
    overridden: HashMap<&'a str, HashSet<i64>>,
    /// The master event's rules.
    rules: HashMap<&'a str, &'a [String]>,
}

fn index(vevents: &[Vevent]) -> Index<'_> {
    let mut index = Index::default();
    for v in vevents {
        match &v.recurrence_id {
            Some(rid) => {
                index.overridden.entry(&v.uid).or_default().insert(rid.ms());
            }
            None if !v.rrules.is_empty() => {
                index.rules.insert(&v.uid, &v.rrules);
            }
            None => {}
        }
    }
    index
}

/// Every instance of the events not cancelled, series expanded up to `to`.
pub fn instances(vevents: &[Vevent], to: i64) -> Vec<Event> {
    let index = index(vevents);
    let mut out = Vec::new();
    for v in vevents.iter().filter(|v| !v.cancelled) {
        match &v.recurrence_id {
            Some(rid) => {
                let series = index.rules.get(v.uid.as_str()).copied().unwrap_or_default();
                out.push(instance(v, v.start.naive, Some(rid), series));
            }
            None if v.rrules.is_empty() => out.push(instance(v, v.start.naive, None, &[])),
            None => expanded(v, index.overridden.get(v.uid.as_str()), to, &mut out),
        }
    }
    out
}

/// The occurrences of the master `v`, the overridden starts left out.
fn expanded(v: &Vevent, skip: Option<&HashSet<i64>>, to: i64, out: &mut Vec<Event>) {
    for at in occurrences(v, to) {
        let original = When { naive: at, ..v.start };
        if !skip.is_some_and(|s| s.contains(&original.ms())) {
            out.push(instance(v, at, Some(&original), &v.rrules));
        }
    }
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
    let stamp = stamp(original.unwrap_or(&v.start));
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

/// The instance's suffix in its id: the date, or the UTC date and time.
fn stamp(start: &When) -> String {
    if start.date {
        return start.naive.format("%Y%m%d").to_string();
    }
    chrono::DateTime::from_timestamp_millis(start.ms())
        .unwrap_or_default()
        .format("%Y%m%dT%H%M%SZ")
        .to_string()
}
