//! The island's agenda at a moment: today's and tomorrow's events (all day
//! first, then by start) and the next event, as indices into the merged
//! list, and when that next changes; and every day's events, the view's
//! `days`.

use std::collections::BTreeMap;

use super::item::Item;
use super::time::zone::{MIN, Zone};

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Agenda {
    pub today: Vec<usize>,
    pub tomorrow: Vec<usize>,
    pub next: Option<usize>,
}

/// A day's events: those overlapping the local day of `date`, all day
/// first, then by start (stable: ties keep the merged order).
pub(super) fn on(items: &[Item], zone: &Zone, date: i64) -> Vec<usize> {
    let from = zone.day_start(date);
    let to = zone.add_days(from, 1);
    let mut day: Vec<usize> =
        (0..items.len()).filter(|&i| items[i].start < to && items[i].end > from).collect();
    day.sort_by_key(|&i| (!items[i].all_day, items[i].start));
    day
}

/// `on` for every local day some event overlaps, ascending by day start:
/// the view's `days`, so the island answers a day's events (a month cell,
/// a week column, the agenda list) without scanning every event. Each
/// event is tried, with `on`'s own range and test, on the local days from
/// the one before its start's until one starts at or after its end,
/// walked by day number: a day whose midnight falls in a DST gap starts
/// at 01:00, and `on` adds a day to that, so its range runs to 01:00 of
/// the next day. With a synced `window` [from, to) the walk stays inside
/// it (a day either side): an event ending decades out costs the days
/// the island has, not one entry per day to its end.
pub fn days(items: &[Item], zone: &Zone, window: Option<(i64, i64)>) -> Vec<(i64, Vec<usize>)> {
    let (first, last) =
        window.map_or((i64::MIN, i64::MAX), |(from, to)| (zone.day_of(from) - 1, zone.day_of(to) + 1));
    let mut by_day: BTreeMap<i64, Vec<usize>> = BTreeMap::new();
    for (i, e) in items.iter().enumerate() {
        let mut day = (zone.day_of(e.start) - 1).max(first);
        while day <= last {
            let from = zone.start_of_day(day);
            if from >= e.end {
                break;
            }
            if e.start < zone.add_days(from, 1) && e.end > from {
                by_day.entry(from).or_default().push(i);
            }
            day += 1;
        }
    }
    for day in by_day.values_mut() {
        day.sort_by_key(|&i| (!items[i].all_day, items[i].start));
    }
    by_day.into_iter().collect()
}

/// `queries.js` `next`: the earliest starting event not ended at `now`
/// that is timed, not long and not declined (the first of equals).
fn next(items: &[Item], now: i64) -> Option<usize> {
    let mut best: Option<usize> = None;
    for (i, e) in items.iter().enumerate() {
        if e.attends() && e.end > now && best.is_none_or(|b| e.start < items[b].start) {
            best = Some(i);
        }
    }
    best
}

/// IslandBridge's today and tomorrow: the day of Clock's minute.
pub fn at(items: &[Item], zone: &Zone, now: i64) -> Agenda {
    let day = zone.day_start(now - now.rem_euclid(MIN));
    Agenda {
        today: on(items, zone, day),
        tomorrow: on(items, zone, zone.add_days(day, 1)),
        next: next(items, now),
    }
}

/// The next moment the agenda can change: the day turning, or an event
/// that could be next ending.
pub fn boundary(items: &[Item], zone: &Zone, now: i64) -> i64 {
    let ends = items.iter().filter(|e| e.attends() && e.end > now).map(|e| e.end);
    ends.fold(zone.next_day_turn(now), i64::min)
}
