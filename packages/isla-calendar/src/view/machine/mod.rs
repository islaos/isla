//! The live meeting's phases (calendar-final SPEC 6): which meeting, which
//! phase, the next boundary; the old `live/machine.js`, step for step.

mod call;

use super::act::{Act, Arrived};
use super::item::Item;
use super::time::zone::MIN;
use call::{ENDED_MS, call_state, meeting};

pub use call::call_end;

const ARRIVE_MS: i64 = 5000;

#[derive(Clone, Debug, PartialEq)]
pub struct Meeting {
    /// Item keys (account, calendar, id).
    pub event: String,
    pub phase: &'static str,
    pub options: Option<[String; 2]>,
    pub joined_at: i64,
    pub ended_at: i64,
    pub switch_to: Option<(String, i64)>,
}

/// far | t10 | t2 | t0 | late | lateLong | gone, from lead = start - now.
fn phase_of(e: &Item, now: i64) -> &'static str {
    let lead = e.start - now;
    match lead {
        _ if now >= e.end => "gone",
        l if l > 10 * MIN => "far",
        l if l > 2 * MIN => "t10",
        l if l > 0 => "t2",
        l if l > -3 * MIN => "t0",
        l if l > -10 * MIN => "late",
        _ => "lateLong",
    }
}

/// Phase order when several meetings are live (SPEC 6.1).
fn rank(phase: &str) -> Option<i64> {
    ["t0", "t2", "late", "t10", "lateLong"].iter().position(|p| *p == phase).map(|r| r as i64)
}

/// Timed, not long, with a conference link, not declined, and not a call
/// already left or a meeting dismissed.
pub(super) fn eligible(e: &Item, act: &Act) -> bool {
    !e.all_day
        && !e.long
        && e.meet
        && !e.declined
        && !act.declined.contains_key(&e.id)
        && !act.done.contains_key(&e.id)
}

/// The live meetings by phase rank, then start (stable: ties keep the
/// merged order).
pub fn candidates<'a>(items: &'a [Item], act: &Act, now: i64) -> Vec<&'a Item> {
    let mut out: Vec<(i64, &Item)> = items
        .iter()
        .filter(|e| eligible(e, act))
        .filter_map(|e| rank(phase_of(e, now)).map(|r| (r, e)))
        .collect();
    out.sort_by_key(|(r, e)| (*r, e.start));
    out.into_iter().map(|(_, e)| e).collect()
}

/// The other conference meeting overlapping `e`.
fn clash_of<'a>(e: &Item, items: &'a [Item], act: &Act) -> Option<&'a Item> {
    items.iter().find(|x| x.id != e.id && eligible(x, act) && !x.focus && x.start < e.end && x.end > e.start)
}

/// T-10: the arrival (5 s, only when first seen 9 min or more ahead), the
/// overlap choice, or the countdown.
fn arrive_state(e: &Item, act: &mut Act, now: i64, clash: bool, dnd: bool) -> &'static str {
    if act.arrived.as_ref().is_none_or(|a| a.id != e.id || now < a.at) {
        act.arrived = Some(Arrived { id: e.id.clone(), at: now, fresh: e.start - now >= 9 * MIN });
    }
    if clash {
        return if act.later.contains_key(&e.id) { "count" } else { "conflict" };
    }
    let arriving = act.arrived.as_ref().is_some_and(|a| a.fresh && now - a.at < ARRIVE_MS);
    if arriving && !dnd { "arrive" } else { "count" }
}

/// The phase of the meeting shown: folded (snoozed, late) and Do Not
/// Disturb keep it compact.
fn phase_now(e: &Item, act: &mut Act, now: i64, open: bool, dnd: bool) -> &'static str {
    let ph = phase_of(e, now);
    let folded = act.collapsed.as_ref().is_some_and(|(id, until)| *id == e.id && now < *until);
    match ph {
        "t10" => arrive_state(e, act, now, open, dnd),
        "t2" | "t0" if folded || dnd => "count",
        "t2" => "wait",
        "t0" => "start",
        "late" if !folded => "late",
        _ => "lateMin",
    }
}

/// What the island shows now. `dnd`: count only, no arrival and no
/// waiting room.
pub fn want(items: &[Item], act: &mut Act, now: i64, dnd: bool, complete: bool) -> Option<Meeting> {
    if let Some(call) = call_state(items, act, now, complete) {
        return Some(call);
    }
    let e = *candidates(items, act, now).first()?;
    let open = clash_of(e, items, act).filter(|c| e.start <= c.start && !act.resolved.contains_key(&e.id));
    let mut m = meeting(&e.key, phase_now(e, act, now, open.is_some(), dnd), act);
    m.options = open.map(|c| [e.key.clone(), c.key.clone()]);
    Some(m)
}

/// `nextBoundary`: the next time anything above can change, or None.
pub fn next_boundary(items: &[Item], act: &Act, now: i64) -> Option<i64> {
    let mut times: Vec<i64> = Vec::new();
    for e in items.iter().filter(|e| eligible(e, act) && now < e.end) {
        let s = e.start;
        times.extend([s - 10 * MIN, s - 2 * MIN, s, s + 3 * MIN, s + 10 * MIN, e.end]);
    }
    times.extend(act.arrived.as_ref().map(|a| a.at + ARRIVE_MS));
    times.extend(act.ended.as_ref().map(|e| e.at + ENDED_MS));
    times.extend(act.collapsed.as_ref().map(|(_, until)| *until));
    times.into_iter().filter(|&t| t > now).min()
}
