//! The call in progress: its ended note, the meeting it may switch to, and its end.

use super::{Meeting, eligible};
use crate::view::act::{Act, Ended};
use crate::view::item::Item;
use crate::view::time::zone::MIN;

pub(super) const ENDED_MS: i64 = 4000;

/// In a call: the next conference meeting starting within 10 min; one
/// that overlaps the call only through the "both" plan.
fn next_after<'a>(e: &Item, items: &'a [Item], act: &Act, now: i64) -> Option<&'a Item> {
    let planned = |x: &Item| act.plan.as_ref().is_some_and(|(_, to)| *to == x.id);
    items.iter().find(|x| {
        x.id != e.id
            && eligible(x, act)
            && x.start >= e.start
            && x.end > now
            && x.start - now <= 10 * MIN
            && (x.start >= e.end || planned(x))
    })
}

pub(super) fn meeting(event: &str, phase: &'static str, act: &Act) -> Meeting {
    Meeting {
        event: event.to_owned(),
        phase,
        options: None,
        joined_at: act.joined_at,
        ended_at: act.ended.as_ref().map_or(0, |e| e.at),
        switch_to: None,
    }
}

/// The call in progress, or its ended note, or None (both may end here).
/// A joined call whose event is missing ends only once the island's data
/// is `complete`: before that the event may still come (a helper start),
/// so the call is held, shown as nothing.
pub(super) fn call_state(items: &[Item], act: &mut Act, now: i64, complete: bool) -> Option<Meeting> {
    if !act.joined.is_empty() {
        let e = items.iter().find(|x| x.id == act.joined);
        if let Some(e) = e.filter(|e| now < e.end) {
            let mut m = meeting(&e.key, "call", act);
            m.switch_to = next_after(e, items, act, now).map(|x| (x.key.clone(), x.start));
            return Some(m);
        }
        if e.is_none() && !complete {
            return None;
        }
        act.ended = Some(Ended { event: e.map(|e| e.key.clone()), at: e.map_or(now, |e| now.min(e.end)) });
        act.joined.clear();
    }
    if let Some(Ended { event: Some(event), at }) = &act.ended
        && now >= *at
        && now - at < ENDED_MS
    {
        return Some(meeting(&event.clone(), "ended", act));
    }
    act.ended = None;
    act.joined_at = 0;
    None
}

/// The joined call's end, which `next_boundary` misses when the call is
/// no longer eligible (declined since): the old per-second tick caught it.
pub fn call_end(items: &[Item], act: &Act, now: i64) -> Option<i64> {
    let e = items.iter().find(|x| !act.joined.is_empty() && x.id == act.joined)?;
    (e.end > now).then_some(e.end)
}
