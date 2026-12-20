// Tests of folders last, resort and the kept listings.

use super::*;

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
