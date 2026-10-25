//! The island's agenda at a moment: today's and tomorrow's events (all day
//! first, then by start) and the next event, as indices into the merged
//! list, and when that next changes.

use super::item::Item;
use super::time::zone::{MIN, Zone};

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Agenda {
    pub today: Vec<usize>,
    pub tomorrow: Vec<usize>,
    pub next: Option<usize>,
}

/// `queries.js` `on`: the events overlapping the local day of `date`,
/// sorted like `sortDay` (stable: ties keep the merged order).
fn on(items: &[Item], zone: &Zone, date: i64) -> Vec<usize> {
    let from = zone.day_start(date);
    let to = zone.add_days(from, 1);
    let mut day: Vec<usize> =
        (0..items.len()).filter(|&i| items[i].start < to && items[i].end > from).collect();
    day.sort_by_key(|&i| (!items[i].all_day, items[i].start));
    day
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
