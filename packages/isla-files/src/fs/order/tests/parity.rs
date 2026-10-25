//! Parity with the island's former QML sort, recorded in `parity.json`, wherever that sort was well defined.
//!
//! `parity.json`: awkward names (digits, leading zeros, accents, case,
//! dots, emoji, pt-BR) in a folder, the trash (repeated names) and recent
//! files, with the order the old sort gave them on Qt 6.11's V4 engine (ICU
//! 78) for every key and direction, under `en_US.UTF-8` and `C`, and the
//! picker tray's order (`newest`). pt_BR gave the same order as en_US.
//!
//! The old sort was V4's unstable quicksort over a comparison that could
//! tie and could cycle, so a pair it left in some order is only a promise
//! when its own comparison ranks them. Every pair the core orders the other
//! way must be one of `Reason`; anything else fails.

use std::cmp::Ordering;

use super::super::natural::Chunk;
use super::*;

/// Why the core may order a pair differently from the old sort.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Reason {
    /// The old comparison found them equal (same value with other leading
    /// zeros, text equal under collation, or the same name in the trash):
    /// their old order was the quicksort's accident; the core breaks the
    /// tie by leading zeros, then code units, or keeps the listing's order.
    Tie,
    /// The old comparison ranked a number against text by collation, so
    /// `100` < `٣` < `99` < `100`; the core puts text that collates before
    /// "0" below every number and any other text above.
    DigitsAgainstText,
    /// The old output contradicts the old comparison itself: a cycle
    /// elsewhere misled the quicksort.
    OldOutputUnsorted,
}

/// The old `natural()`: digit runs by `parseInt` (doubles), anything else
/// by collation, which decided even on a tie. Also says whether a number
/// met text in the deciding run.
fn old_natural(a: &[Chunk], b: &[Chunk], collation: &Collation) -> (Ordering, bool) {
    for (x, y) in a.iter().zip(b) {
        if x == y {
            continue;
        }
        if let (Chunk::Digits(x), Chunk::Digits(y)) = (x, y) {
            let (dx, dy): (f64, f64) = (x.parse().unwrap(), y.parse().unwrap());
            match dx.partial_cmp(&dy).unwrap() {
                Ordering::Equal => continue,
                other => return (other, false),
            }
        }
        let mixed = matches!(x, Chunk::Digits(_)) != matches!(y, Chunk::Digits(_));
        fn text(c: &Chunk) -> &str {
            match c {
                Chunk::Digits(s) | Chunk::Text(s) => s,
            }
        }
        return (collation.compare(text(x), text(y)), mixed);
    }
    (a.len().cmp(&b.len()), false)
}

/// The old comparator of `FolderModel.resort()` and the tray's `arrange()`.
fn old_compare(spec: Spec, a: &Row, b: &Row, collation: &Collation) -> (Ordering, bool) {
    if a.dir != b.dir {
        let first = if a.dir == spec.folders_first { Ordering::Less } else { Ordering::Greater };
        return (first, false);
    }
    let by_key = match spec.key {
        Key::Newest => return (b.time.cmp(&a.time), false),
        Key::Name => Ordering::Equal,
        Key::Modified => a.time.cmp(&b.time),
        Key::Size => a.size.cmp(&b.size),
        Key::Kind => a.kind.cmp(&b.kind),
    };
    let (d, mixed) =
        if by_key.is_ne() { (by_key, false) } else { old_natural(&a.name.runs, &b.name.runs, collation) };
    (if spec.desc { d.reverse() } else { d }, mixed)
}

/// Why `a`, which the old sort put before `b`, may come after it now.
fn reason(spec: Spec, a: &Row, b: &Row, collation: &Collation) -> Option<Reason> {
    match old_compare(spec, a, b, collation) {
        (Ordering::Equal, _) => Some(Reason::Tie),
        (Ordering::Greater, _) => Some(Reason::OldOutputUnsorted),
        (Ordering::Less, true) => Some(Reason::DigitsAgainstText),
        (Ordering::Less, false) => None,
    }
}

/// One case's flipped pairs, by reason, as (earlier, later) in the old
/// order; panics on a flip with no reason.
pub fn flips(rows: &[Row], spec: Spec, old: &[usize], collation: &Collation) -> Vec<(Reason, usize, usize)> {
    let new = order_by(rows, spec, collation);
    let mut at = vec![0; rows.len()];
    for (pos, &i) in new.iter().enumerate() {
        at[i] = pos;
    }
    let mut out = Vec::new();
    for (k, &a) in old.iter().enumerate() {
        for &b in &old[k + 1..] {
            if at[b] < at[a] {
                let why = reason(spec, &rows[a], &rows[b], collation);
                let why = why.unwrap_or_else(|| panic!("{a} before {b} flipped with no reason"));
                out.push((why, a, b));
            }
        }
    }
    out
}

/// The name of Entry `i`, escaped for messages.
pub fn name(entries: &[Value], i: usize) -> String {
    entries[i]["name"].as_str().unwrap_or("").escape_debug().to_string()
}
