//! Tests for listing order: parity with the island's old JS sort, a total order, kept listings.

mod parity;

use super::kept::{self, Kept};
use super::*;
use parity::{Reason, flips, name};

/// Every flip against the old order in `locale`, as
/// (reason, set, earlier name, later name), deduplicated across cases.
fn parity_flips(locale: &str) -> Vec<(Reason, String, String, String)> {
    let fixture: Value = serde_json::from_str(include_str!("parity.json")).unwrap();
    let collation = Collation::of(locale);
    let cases = fixture[locale].as_array().unwrap();
    assert!(cases.len() >= 24);
    let mut out = Vec::new();
    for case in cases {
        let set = case["set"].as_str().unwrap();
        let entries = fixture["sets"][set].as_array().unwrap();
        let rows: Vec<Row> = entries.iter().map(Row::of).collect();
        let spec = Spec::parse(&case["sort"]).unwrap();
        let old: Vec<usize> = serde_json::from_value(case["order"].clone()).unwrap();
        for (why, a, b) in flips(&rows, spec, &old, &collation) {
            out.push((why, set.to_owned(), name(entries, a), name(entries, b)));
        }
    }
    out.sort();
    out.dedup();
    out
}

/// The corpus names whose old order the core changes beyond ties: text
/// starting with a non-ASCII digit, which the old sort ranked against
/// numbers by the digit's collation (a cycle), and the core ranks above
/// every number, as text.
const DIGITS_AS_TEXT: [&str; 2] = ["٣ arabic digit", "１２３ fullwidth"];

#[test]
fn matches_the_old_sort_in_english_but_for_ties_and_digits_as_text() {
    let all = parity_flips("en_US.UTF-8");
    let ties = all.iter().filter(|f| f.0 == Reason::Tie).count();
    assert!(ties > 0, "the corpus has old ties");
    for (why, set, a, b) in all.iter().filter(|f| f.0 != Reason::Tie) {
        let listed = DIGITS_AS_TEXT
            .iter()
            .any(|n| n.escape_debug().to_string() == *a || n.escape_debug().to_string() == *b);
        assert!(listed, "unlisted flip {why:?} in {set}: {a} / {b}");
    }
    assert!(all.iter().any(|f| f.0 == Reason::DigitsAgainstText));
}

/// In C, text compares by code units, which never put text among the
/// numbers: only ties move.
#[test]
fn matches_the_old_sort_in_the_c_locale_but_for_ties() {
    let all = parity_flips("C");
    assert!(!all.is_empty());
    assert!(all.iter().all(|f| f.0 == Reason::Tie), "{:?}", all.iter().find(|f| f.0 != Reason::Tie));
}

fn names_in_order(names: &[&str], spec: Value) -> Vec<String> {
    let rows = named(names);
    let at = order_by(&rows, Spec::parse(&spec).unwrap(), &Collation::of("en_US.UTF-8"));
    at.into_iter().map(|i| names[i].to_owned()).collect()
}

/// Numbers by value, text that collates before "0" below them, any other
/// text (non-ASCII digits included) above them: no cycle.
#[test]
fn numbers_and_text_take_fixed_sides() {
    let got = names_in_order(&["٣", "99", "_x", "100", "abc", "３"], json!({}));
    assert_eq!(got, ["_x", "99", "100", "٣", "３", "abc"]);
}

/// Equal values go to fewer leading zeros; names equal under collation
/// still get one order, by code units.
#[test]
fn ties_break_by_leading_zeros_then_code_units() {
    let got = names_in_order(&["file 001", "file 1", "file 01", "Cafe\u{301}", "café", "Café"], json!({}));
    assert_eq!(got, ["Cafe\u{301}", "Café", "café", "file 1", "file 01", "file 001"]);
    let got = names_in_order(&["a01b", "a1c"], json!({}));
    assert_eq!(got, ["a01b", "a1c"], "a number's zeros only decide between names otherwise equal");
}

fn named(names: &[&str]) -> Vec<Row> {
    names.iter().map(|n| Row::of(&json!({ "name": n, "dir": false, "mtime": 1 }))).collect()
}

/// The old sort parsed digit runs into doubles, so runs past 2^53 could
/// tie or flip; the core compares them exactly.
#[test]
fn long_numbers_compare_exactly() {
    let rows = named(&["id 9007199254740993", "id 9007199254740992", "id 0009007199254740991"]);
    let spec = Spec::parse(&json!({})).unwrap();
    assert_eq!(order_by(&rows, spec, &Collation::of("en_US.UTF-8")), vec![2, 1, 0]);
}

#[test]
fn folders_last_keeps_folders_after_files_in_both_directions() {
    let entries = [
        json!({ "name": "b", "dir": true, "mtime": 5 }),
        json!({ "name": "a", "dir": false, "mtime": 1 }),
        json!({ "name": "c", "dir": false, "mtime": 9 }),
    ];
    let rows: Vec<Row> = entries.iter().map(Row::of).collect();
    let en = Collation::of("en_US.UTF-8");
    for desc in [false, true] {
        let spec = Spec::parse(&json!({ "key": "modified", "desc": desc, "folders": "last" })).unwrap();
        let want = if desc { [2, 1, 0] } else { [1, 2, 0] };
        assert_eq!(order_by(&rows, spec, &en), want);
    }
}

fn three_entries() -> Map<String, Value> {
    let entries: Vec<Value> =
        ["b", "c", "a"].iter().map(|n| json!({ "name": n, "dir": false, "mtime": 1 })).collect();
    Map::from_iter([("entries".to_owned(), Value::from(entries))])
}

/// `sort` answers in indices of the listing as its `list` reply ordered it.
#[test]
fn resort_indexes_the_listing_reply() {
    let reply = listing(three_entries(), Spec::parse(&json!({})).unwrap(), true, None);
    let names: Vec<&str> =
        reply["entries"].as_array().unwrap().iter().map(|e| e["name"].as_str().unwrap()).collect();
    assert_eq!(names, ["a", "b", "c"]);
    let desc = Spec::parse(&json!({ "desc": true })).unwrap();
    let order = resort(reply["listing"].as_str().unwrap(), desc).unwrap();
    assert_eq!(order["order"], json!([2, 1, 0]));
}

/// A sorted `list` keeps nothing, and names no listing, unless asked.
#[test]
fn listing_is_kept_only_when_asked() {
    let reply = listing(three_entries(), Spec::parse(&json!({})).unwrap(), false, None);
    assert!(reply.get("listing").is_none());
    assert_eq!(reply["entries"][0]["name"], "a");
}

#[test]
fn resort_of_a_dropped_listing_fails() {
    assert!(resort("0-1", Spec::parse(&json!({})).unwrap()).is_err());
}

/// A listing id from a core that restarted names nothing in the new one,
/// though the count starts over.
#[test]
fn ids_differ_across_core_lifetimes() {
    let mut before: Kept<&str> = Kept::new(kept::epoch(), 4);
    std::thread::sleep(std::time::Duration::from_millis(1));
    let mut after: Kept<&str> = Kept::new(kept::epoch(), 4);
    let old = before.add("old folder", None);
    let new = after.add("new folder", None);
    assert_ne!(old, new);
    assert!(after.get(&old).is_none());
}

/// Full, the least recently used listing goes: a `sort` keeps its own.
#[test]
fn the_least_recently_used_listing_goes_first() {
    let mut kept: Kept<&str> = Kept::new("e".into(), 3);
    let a = kept.add("a", None);
    let b = kept.add("b", None);
    kept.add("c", None);
    assert_eq!(kept.get(&a).as_deref(), Some(&"a"));
    kept.add("d", None);
    assert!(kept.get(&b).is_none());
    assert_eq!(kept.get(&a).as_deref(), Some(&"a"));
}

/// A requester's new listing takes its previous one's place, so its own
/// reloads never push other listings out.
#[test]
fn a_new_listing_replaces_its_requesters_previous_one() {
    let mut kept: Kept<&str> = Kept::new("e".into(), 2);
    let desk = kept.add("desk", None);
    let other = kept.add("other", None);
    let reloaded = kept.add("desk again", Some(&desk));
    assert!(kept.get(&desk).is_none());
    assert_eq!(kept.get(&other).as_deref(), Some(&"other"));
    assert_eq!(kept.get(&reloaded).as_deref(), Some(&"desk again"));
}

#[test]
fn bad_sort_arguments_fail() {
    assert!(Spec::parse(&json!({ "key": "colour" })).is_err());
    assert!(Spec::parse(&json!({ "folders": "middle" })).is_err());
    assert!(Spec::parse(&json!("name")).is_err());
}
